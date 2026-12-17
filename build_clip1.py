# -*- coding: utf-8 -*-
"""Clip 1 rebuilt to the approved layout: three panels, same scale, same start,
one shared ms counter on top, and a thin line on each panel at the sheet's
actual top edge so the difference is measurable, not felt."""
import os, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = '/downloads'
FR = '/downloads/anim'
N = 31
STEP_MS = 340.0 / 30.0
FINAL_Y = 690
KEYS = ('c', 'a', 'b')          # left -> right
LABELS = {
    'b': u'قبل — easeOutBack · مسافة ٨٥٢pt',
    'a': u'بعد — easeOut · مسافة ٨٥٢pt',
    'c': u'بعد — easeOut · مسافة ١٦٢pt',
}
PW, GAP = 393, 6
W = PW * 3 + GAP * 2 + 1  # even canvas width for yuv420p


def edge(k, i):
    a = np.asarray(Image.open(os.path.join(FR, '%s_%03d.png' % (k, i))).convert('L'),
                   dtype=np.float32)
    col = a[:, 40:353].mean(axis=1)
    step = col[4:] - col[:-4]
    lo, hi = 600, 848
    j = int(np.argmax(step[lo:hi]))
    return lo + j + 2


def font(sz):
    for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
              '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'):
        if os.path.exists(p):
            return ImageFont.truetype(p, sz)
    return None


def header():
    cells = u''.join(
        u'<div class="c" style="width:%dpx">%s</div>' % (PW, LABELS[k])
        + (u'<div class="gap"></div>' if k != KEYS[-1] else u'')
        for k in KEYS)
    html = u"""<!DOCTYPE html><html lang="ar" dir="rtl"><head><meta charset="utf-8">
<style>
@font-face { font-family: C7; src: url('file:///tmp/work/proj/test/fonts/Cairo-700.ttf'); }
@font-face { font-family: C4; src: url('file:///tmp/work/proj/test/fonts/Cairo-400.ttf'); }
body { margin:0; background:#DDDDE2; font-family: C4; width:%dpx; }
.t { font-family: C7; font-size: 18px; text-align:center; padding-top: 6px; height: 25px; }
.s { font-family: C4; font-size: 12px; text-align:center; color:#3C3C43; height: 17px; }
.row { display:flex; margin-top: 3px; }
.c { text-align:center; font-size: 13.5px; font-family: C7; }
.gap { width: %dpx; }
</style></head><body>
<div class="t">فتح الشيت — نفس المدة 340ms · 30 إطار · الفيديو في ثانية</div>
<div class="s">الخط الرفيع على كل لوحة = حد الشيت العلوي في نفس اللحظة · الخط الرمادي = الموضع النهائي</div>
<div class="row">%s</div>
</body></html>""" % (W, GAP, cells)
    p = '/tmp/work/proj/anim_head.html'
    open(p, 'w', encoding='utf-8').write(html)
    subprocess.run(['google-chrome', '--headless', '--disable-gpu', '--hide-scrollbars',
                    '--force-device-scale-factor=1', '--window-size=%d,120' % W,
                    '--screenshot=%s/anim_head.png' % OUT, 'file://' + p], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return Image.open('%s/anim_head.png' % OUT).convert('RGB')


def build():
    head = header()
    H = head.height + 852 + 4
    H += H % 2
    f = font(20)
    os.makedirs('/tmp/animframes', exist_ok=True)
    for old in os.listdir('/tmp/animframes'):
        os.remove('/tmp/animframes/' + old)
    for i in range(N):
        c = Image.new('RGB', (W, H), (221, 221, 226))
        c.paste(head, (0, 0))
        for n, k in enumerate(KEYS):
            im = Image.open(os.path.join(FR, '%s_%03d.png' % (k, i))).convert('RGB')
            c.paste(im, (n * (PW + GAP), head.height))
        d = ImageDraw.Draw(c, 'RGBA')
        for n, k in enumerate(KEYS):
            x0 = n * (PW + GAP)
            y = head.height + edge(k, i)
            d.line([(x0, y), (x0 + PW - 1, y)], fill=(255, 59, 48, 235), width=2)
            d.line([(x0, head.height + FINAL_Y), (x0 + PW - 1, head.height + FINAL_Y)],
                   fill=(48, 107, 96, 130), width=1)
        if f:
            t = '%.0f ms' % (i * STEP_MS)
            d.rectangle([4, 4, 104, 34], fill=(0, 0, 0, 225))
            d.text((10, 7), t, fill=(255, 255, 255), font=f)
        c.save('/tmp/animframes/f_%03d.png' % i)
    for j in range(10):
        Image.open('/tmp/animframes/f_%03d.png' % (N - 1)).save(
            '/tmp/animframes/f_%03d.png' % (N + j))
    mp4 = '%s/anim_1_sheet.mp4' % OUT
    subprocess.run(['ffmpeg', '-y', '-framerate', '30', '-i', '/tmp/animframes/f_%03d.png',
                    '-c:v', 'libx264', '-profile:v', 'high', '-pix_fmt', 'yuv420p',
                    '-crf', '20', '-movflags', '+faststart', mp4], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    gif = '%s/anim_1_sheet.gif' % OUT
    subprocess.run(['ffmpeg', '-y', '-framerate', '20', '-i', '/tmp/animframes/f_%03d.png',
                    '-vf', 'scale=960:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];'
                           '[b][p]paletteuse=dither=bayer', gif], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print('wrote', mp4, os.path.getsize(mp4), 'and', gif, os.path.getsize(gif), (W, H))


if __name__ == '__main__':
    build()
