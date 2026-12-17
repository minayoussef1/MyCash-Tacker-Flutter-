# -*- coding: utf-8 -*-
"""Clip: the onboarding badge float. before = perpetual 3.6 s float, after = static."""
import os, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = '/downloads'
FR = '/downloads/anim'
N = 30
STEP_MS = 120.0
KEYS = ('a', 'b')
LABELS = {'b': u'قبل — طفو دائم 3.6s', 'a': u'بعد — ثابت'}
PW, GAP, ZOOM = 393, 6, 2


def badge_cy(k, i):
    a = np.asarray(Image.open(os.path.join(FR, 'ob%s_%03d.png' % (k, i))).convert('RGB'),
                   dtype=np.int16)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    sat = mx - mn
    m = (sat > 60) & (np.arange(a.shape[0])[:, None] < int(a.shape[0] * 0.55))
    ys, xs = np.nonzero(m)
    if len(ys) < 50:
        return None
    cy0 = float(np.median(ys))
    cx0 = float(np.median(xs))
    keep = (np.abs(ys - cy0) < 70) & (np.abs(xs - cx0) < 70)
    ys, xs = ys[keep], xs[keep]
    if len(ys) < 50:
        return None
    return float(ys.mean())


def font(sz):
    for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
              '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'):
        if os.path.exists(p):
            return ImageFont.truetype(p, sz)
    return None


def header(W, band):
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
<div class="t">الطفو الدائم على رسمة الأونبوردنج — 3.6 ثانية · 30 إطار (كل إطار 120ms)</div>
<div class="s">مكبّر ٢× · الخط الأحمر = مركز الرسمة في نفس اللحظة</div>
<div class="row">%s</div>
</body></html>""" % (W, GAP, cells)
    p = '/tmp/work/proj/anim_head_float.html'
    open(p, 'w', encoding='utf-8').write(html)
    subprocess.run(['google-chrome', '--headless', '--disable-gpu', '--hide-scrollbars',
                    '--force-device-scale-factor=1', '--window-size=%d,120' % W,
                    '--screenshot=%s/anim_head_float.png' % OUT, 'file://' + p], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return Image.open('%s/anim_head_float.png' % OUT).convert('RGB')


def build():
    cy = {k: [badge_cy(k, i) for i in range(N)] for k in ('b', 'a')}
    vals = [v for v in cy['b'] if v is not None]
    print('badge cy before: min %.1f max %.1f range %.1f pt' % (min(vals), max(vals), max(vals) - min(vals)))
    vals2 = [v for v in cy['a'] if v is not None]
    print('badge cy after : min %.1f max %.1f range %.1f pt' % (min(vals2), max(vals2), max(vals2) - min(vals2)))
    mid = sum(vals) / len(vals)
    band = (int(mid) - 70, int(mid) + 70)
    bh = (band[1] - band[0]) * ZOOM
    W = PW * ZOOM * 2 + GAP + 2
    head = header(W, band)
    H = head.height + bh
    H += H % 2
    f = font(20)
    os.makedirs('/tmp/floatframes', exist_ok=True)
    for old in os.listdir('/tmp/floatframes'):
        os.remove('/tmp/floatframes/' + old)
    for i in range(N):
        c = Image.new('RGB', (W, H), (221, 221, 226))
        c.paste(head, (0, 0))
        for n, k in enumerate(KEYS):
            im = Image.open(os.path.join(FR, 'ob%s_%03d.png' % (k, i))).convert('RGB')
            crop = im.crop((0, band[0], PW, band[1])).resize((PW * ZOOM, bh), Image.LANCZOS)
            c.paste(crop, (n * (PW * ZOOM + GAP), head.height))
        d = ImageDraw.Draw(c, 'RGBA')
        for n, k in enumerate(KEYS):
            y = cy[k][i]
            if y is not None:
                yy = head.height + int((y - band[0]) * ZOOM)
                d.line([(n * (PW * ZOOM + GAP), yy), (n * (PW * ZOOM + GAP) + PW * ZOOM - 1, yy)],
                       fill=(255, 59, 48, 210), width=2)
        if f:
            t = '%.1f s' % (i * STEP_MS / 1000.0)
            d.rectangle([4, 4, 104, 34], fill=(0, 0, 0, 225))
            d.text((10, 7), t, fill=(255, 255, 255), font=f)
        c.save('/tmp/floatframes/f_%03d.png' % i)
    for j in range(8):
        Image.open('/tmp/floatframes/f_%03d.png' % (N - 1)).save(
            '/tmp/floatframes/f_%03d.png' % (N + j))
    mp4 = '%s/anim_3_float.mp4' % OUT
    subprocess.run(['ffmpeg', '-y', '-framerate', '15', '-i', '/tmp/floatframes/f_%03d.png',
                    '-c:v', 'libx264', '-profile:v', 'high', '-pix_fmt', 'yuv420p',
                    '-crf', '20', '-movflags', '+faststart', mp4], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    gif = '%s/anim_3_float.gif' % OUT
    subprocess.run(['ffmpeg', '-y', '-framerate', '10', '-i', '/tmp/floatframes/f_%03d.png',
                    '-vf', 'scale=760:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];'
                           '[b][p]paletteuse=dither=bayer', gif], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print('wrote', mp4, os.path.getsize(mp4), gif, os.path.getsize(gif), (W, H))


if __name__ == '__main__':
    build()
