# -*- coding: utf-8 -*-
"""Measure the sheet entry for three variants and build the clip.

b = shipped: easeOutBack, slides the full screen height
a = approved curve change only: easeOut, still the full screen height
c = easeOut + slides its own height (proposal)
"""
import os, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = '/downloads'
FR = '/downloads/anim'
N = 31
STEP_MS = 340.0 / 30.0
FINAL_Y = 690
KEYS = ('c', 'a', 'b')          # left to right on the canvas
LABELS = {
    'b': u'قبل — easeOutBack · مسافة كاملة',
    'a': u'بعد — easeOut · مسافة كاملة',
    'c': u'بعد — easeOut · مسافة بارتفاع الشيت',
}
PANEL_W, GAP = 393, 20


def edge(k, i):
    a = np.asarray(Image.open(os.path.join(FR, '%s_%03d.png' % (k, i))).convert('L'),
                   dtype=np.float32)
    col = a[:, 40:353].mean(axis=1)
    step = col[4:] - col[:-4]
    lo, hi = 600, 848
    j = int(np.argmax(step[lo:hi]))
    return lo + j + 2, float(step[lo + j])


def measure():
    rows = {}
    for k in ('b', 'a', 'c'):
        rows[k] = [(i, i * STEP_MS) + edge(k, i) for i in range(N)]
    print('frame   t(ms)   before   after  after+dist')
    for i in range(N):
        print('%5d %7.0f %8d %7d %10d' % (i, rows['b'][i][1], rows['b'][i][2],
                                          rows['a'][i][2], rows['c'][i][2]))
    for k in ('b', 'a', 'c'):
        vis = next((r for r in rows[k] if r[3] > 60 and r[2] < 840), None)
        ys = [r[2] for r in rows[k]]
        print('%s: first visible %s ms | min y %d (%.0f pt above final) | last move %s ms'
              % (k, ('%.0f' % vis[1]) if vis else '-', min(ys), FINAL_Y - min(ys),
                 ('%.0f' % max(r[1] for r in rows[k] if abs(r[2] - FINAL_Y) > 1))
                 if any(abs(r[2] - FINAL_Y) > 1 for r in rows[k]) else '-'))


def find_font():
    for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
              '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'):
        if os.path.exists(p):
            return p
    return None


def header(W):
    cells = u''.join(
        u'<div class="c" style="width:%dpx">%s</div>' % (PANEL_W, LABELS[k])
        + (u'<div class="gap"></div>' if k != KEYS[-1] else u'')
        for k in KEYS)
    html = u"""<!DOCTYPE html><html lang="ar" dir="rtl"><head><meta charset="utf-8">
<style>
@font-face { font-family: C7; src: url('file:///tmp/work/proj/test/fonts/Cairo-700.ttf'); }
@font-face { font-family: C4; src: url('file:///tmp/work/proj/test/fonts/Cairo-400.ttf'); }
body { margin:0; background:#DDDDE2; font-family: C4; width:%dpx; }
.t { font-family: C7; font-size: 19px; text-align:center; padding-top: 8px; height: 27px; }
.s { font-family: C4; font-size: 12.5px; text-align:center; color:#3C3C43; height: 19px; }
.row { display:flex; margin-top: 5px; }
.c { text-align:center; font-size: 14px; font-family: C7; }
.gap { width: %dpx; }
</style></head><body>
<div class="t">فتح الشيت — نفس المدة 340ms · 30 إطار · الفيديو بيعرضهم في ثانية</div>
<div class="s">الخط الرمادي = الموضع النهائي · الرقم فوق كل لوحة = الزمن الحقيقي</div>
<div class="row">%s</div>
</body></html>""" % (W, GAP, cells)
    p = '/tmp/work/proj/anim_head.html'
    open(p, 'w', encoding='utf-8').write(html)
    subprocess.run(['google-chrome', '--headless', '--disable-gpu', '--hide-scrollbars',
                    '--force-device-scale-factor=1', '--window-size=%d,128' % W,
                    '--screenshot=%s/anim_head.png' % OUT, 'file://' + p], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return Image.open('%s/anim_head.png' % OUT).convert('RGB')


def build_video():
    W = PANEL_W * len(KEYS) + GAP * (len(KEYS) - 1)
    head = header(W)
    H = head.height + 852 + 8
    f = ImageFont.truetype(find_font(), 18) if find_font() else None
    os.makedirs('/tmp/animframes', exist_ok=True)
    for old in os.listdir('/tmp/animframes'):
        os.remove('/tmp/animframes/' + old)
    for i in range(N):
        c = Image.new('RGB', (W, H), (221, 221, 226))
        c.paste(head, (0, 0))
        for n, k in enumerate(KEYS):
            im = Image.open(os.path.join(FR, '%s_%03d.png' % (k, i))).convert('RGB')
            c.paste(im, (n * (PANEL_W + GAP), head.height))
        d = ImageDraw.Draw(c, 'RGBA')
        for n in range(len(KEYS)):
            x0 = n * (PANEL_W + GAP)
            d.line([(x0, head.height + FINAL_Y), (x0 + PANEL_W - 1, head.height + FINAL_Y)],
                   fill=(48, 107, 96, 120), width=1)
        if f:
            t = '%.0f ms' % (i * STEP_MS)
            d.rectangle([6, head.height + 6, 86, head.height + 32], fill=(0, 0, 0, 210))
            d.text((11, head.height + 8), t, fill=(255, 255, 255), font=f)
        c.save('/tmp/animframes/f_%03d.png' % i)
    for j in range(12):
        Image.open('/tmp/animframes/f_%03d.png' % (N - 1)).save(
            '/tmp/animframes/f_%03d.png' % (N + j))
    out = '%s/anim_1_sheet.mp4' % OUT
    subprocess.run(['ffmpeg', '-y', '-framerate', '30', '-i', '/tmp/animframes/f_%03d.png',
                    '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '20',
                    '-vf', 'scale=trunc(iw/2)*2:trunc(ih/2)*2', out], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print('wrote', out, os.path.getsize(out), 'bytes', (W, H))


if __name__ == '__main__':
    measure()
    build_video()
