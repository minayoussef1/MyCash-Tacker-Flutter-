# -*- coding: utf-8 -*-
"""Track the toast by its green checkmark icon (only strongly green element on
screen), then build a 2x zoom clip of the toast band."""
import os, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = '/downloads'
FR = '/downloads/anim'
N = 31
STEP_MS = 360.0 / 30.0
KEYS = ('a', 'b')
LABELS = {'b': u'قبل — easeOutBack · 360ms', 'a': u'بعد — easeOut · 360ms'}
PW, GAP, ZOOM = 393, 6, 2
BAND = (640, 852)


def icon_cy(k, i):
    a = np.asarray(Image.open(os.path.join(FR, 't%s_%03d.png' % (k, i))).convert('RGB'),
                   dtype=np.int16)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    m = (g > 120) & (g - r > 45) & (g - b > 45)
    ys, xs = np.nonzero(m)
    if len(ys) < 12:
        return None
    return float(ys.mean())


def font(sz):
    for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
              '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'):
        if os.path.exists(p):
            return ImageFont.truetype(p, sz)
    return None


def header():
    cells = u''.join(
        u'<div class="c" style="width:%dpx">%s</div>' % (PW * ZOOM, LABELS[k])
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
.c { text-align:center; font-size: 14px; font-family: C7; }
.gap { width: %dpx; }
</style></head><body>
<div class="t">ظهور التوست — نفس المدة 360ms · 30 إطار · الفيديو في ثانية</div>
<div class="s">مكبّر ٢× على شريط التوست · الخط الأحمر = مركز أيقونة التوست في نفس اللحظة</div>
<div class="row">%s</div>
</body></html>""" % (PW * ZOOM * 2 + GAP + 2, GAP, cells)
    p = '/tmp/work/proj/anim_head_toast.html'
    open(p, 'w', encoding='utf-8').write(html)
    subprocess.run(['google-chrome', '--headless', '--disable-gpu', '--hide-scrollbars',
                    '--force-device-scale-factor=1',
                    '--window-size=%d,120' % (PW * ZOOM * 2 + GAP + 2),
                    '--screenshot=%s/anim_head_toast.png' % OUT, 'file://' + p], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return Image.open('%s/anim_head_toast.png' % OUT).convert('RGB')


def build():
    cy = {k: [icon_cy(k, i) for i in range(N)] for k in ('b', 'a')}
    for k in ('b', 'a'):
        fin = cy[k][-1]
        print(k, ['%.0f' % (fin - v) if v is not None else '-' for v in cy[k]])
    head = header()
    bh = (BAND[1] - BAND[0]) * ZOOM
    W = PW * ZOOM * 2 + GAP + 2
    H = head.height + bh
    H += H % 2
    f = font(20)
    os.makedirs('/tmp/toastframes', exist_ok=True)
    for old in os.listdir('/tmp/toastframes'):
        os.remove('/tmp/toastframes/' + old)
    for i in range(N):
        c = Image.new('RGB', (W, H), (221, 221, 226))
        c.paste(head, (0, 0))
        for n, k in enumerate(KEYS):
            im = Image.open(os.path.join(FR, 't%s_%03d.png' % (k, i))).convert('RGB')
            crop = im.crop((0, BAND[0], PW, BAND[1])).resize((PW * ZOOM, bh), Image.LANCZOS)
            c.paste(crop, (n * (PW * ZOOM + GAP), head.height))
        d = ImageDraw.Draw(c, 'RGBA')
        for n, k in enumerate(KEYS):
            y = cy[k][i]
            if y is not None:
                yy = head.height + int((y - BAND[0]) * ZOOM)
                d.line([(n * (PW * ZOOM + GAP), yy), (n * (PW * ZOOM + GAP) + PW * ZOOM - 1, yy)],
                       fill=(255, 59, 48, 220), width=2)
        if f:
            t = '%.0f ms' % (i * STEP_MS)
            d.rectangle([4, 4, 104, 34], fill=(0, 0, 0, 225))
            d.text((10, 7), t, fill=(255, 255, 255), font=f)
        c.save('/tmp/toastframes/f_%03d.png' % i)
    for j in range(10):
        Image.open('/tmp/toastframes/f_%03d.png' % (N - 1)).save(
            '/tmp/toastframes/f_%03d.png' % (N + j))
    mp4 = '%s/anim_5_toast.mp4' % OUT
    subprocess.run(['ffmpeg', '-y', '-framerate', '30', '-i', '/tmp/toastframes/f_%03d.png',
                    '-c:v', 'libx264', '-profile:v', 'high', '-pix_fmt', 'yuv420p',
                    '-crf', '20', '-movflags', '+faststart', mp4], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    gif = '%s/anim_5_toast.gif' % OUT
    subprocess.run(['ffmpeg', '-y', '-framerate', '20', '-i', '/tmp/toastframes/f_%03d.png',
                    '-vf', 'scale=760:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];'
                           '[b][p]paletteuse=dither=bayer', gif], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print('wrote', mp4, os.path.getsize(mp4), gif, os.path.getsize(gif), (W, H))


if __name__ == '__main__':
    build()
