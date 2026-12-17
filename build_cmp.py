# -*- coding: utf-8 -*-
"""Build the before/after sheet composite.

The numbers on the image are produced by sheet_spec.SPEC - the same SPEC that
apply_spec.py wrote into the Flutter source before these renders were taken.
Nothing on the caption is typed by hand.
"""
import os, subprocess, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sheet_spec import SPEC, caption_html, title_html, iso, fmt

PROJ = os.path.dirname(os.path.abspath(__file__))
OUT = '/downloads'
PAD_PT = 12      # backdrop kept around the sheet corner inside the panel
ZOOM_H = 110     # pt of screen height inside the zoom panel
SCALE = 2        # zoom factor


def top_edge(im):
    """First row where the sheet surface is white well inside the corner."""
    px = im.load()
    for y in range(im.height):
        if all(c >= 252 for c in px[30, y]) and all(c >= 252 for c in px[im.width - 30, y]):
            return y
    raise SystemExit('no sheet edge')


def build():
    meta = {}
    for key in ('b', 'a'):
        im = Image.open(os.path.join(OUT, 'sheet_%s.png' % key)).convert('RGB')
        top = top_edge(im)
        crop = im.crop((0, top, im.width, min(im.height, top + ZOOM_H)))
        zoom = crop.resize((crop.width * SCALE, crop.height * SCALE), Image.LANCZOS)
        zoom.save(os.path.join(OUT, 'sheet_%s_zoom.png' % key))
        ctx = im.crop((0, max(0, top - 20), im.width, im.height))
        ctx.resize((300, int(round(ctx.height * 300.0 / ctx.width))), Image.LANCZOS) \
            .save(os.path.join(OUT, 'sheet_%s_small.png' % key))
        print(key, 'small', (300, int(round(ctx.height * 300.0 / ctx.width))))
        scrim = im.getpixel((im.width // 2, top - 6))
        meta[key] = {'top': top, 'zoom': zoom.size, 'scrim': scrim}
        print(key, 'top=%d zoom=%dx%d scrim=%s' % (top, zoom.width, zoom.height, scrim))

    assert meta['b']['zoom'] == meta['a']['zoom'], meta
    zw, zh = meta['b']['zoom']
    pad = PAD_PT * SCALE
    panel_w, panel_h = zw + pad * 2, zh + pad
    scrim_hex = '#%02X%02X%02X' % meta['b']['scrim']

    def col(key):
        s = SPEC[key]
        return u"""
    <div class="col">
      <div class="t">{title}</div>
      <div class="panel"><img src="file://{out}/sheet_{k}_zoom.png"></div>
      <div class="cap">{cap}</div>
      <div class="ctx">الشيت كامل — {lab}</div>
      <div class="small"><img src="file://{out}/sheet_{k}_small.png"></div>
    </div>""".format(title=title_html(s), out=OUT, k=key, cap=caption_html(s), lab=s['label'])

    same = all(SPEC['b'][f] == SPEC['a'][f] for f in ('w', 'h'))
    foot = (u'المقبض %s زي ما هو في الحالتين — الحجم مش بيتغير.'
            % iso(fmt(SPEC['b']['w']) + u'×' + fmt(SPEC['b']['h']))) if same else ''

    bodyw = panel_w * 2 + 28 + 40
    html = u"""<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<style>
  @font-face {{ font-family: Cairo; src: url('file://{proj}/test/fonts/Cairo-400.ttf'); font-weight: 400; }}
  @font-face {{ font-family: Cairo; src: url('file://{proj}/test/fonts/Cairo-600.ttf'); font-weight: 600; }}
  @font-face {{ font-family: Cairo; src: url('file://{proj}/test/fonts/Cairo-700.ttf'); font-weight: 700; }}
  * {{ box-sizing: border-box; margin: 0; padding: 0; }}
  body {{ background: #DDDDE2; font-family: Cairo, sans-serif; padding: 20px; width: {bodyw}px; }}
  .wrap {{ display: flex; gap: 28px; align-items: flex-start; }}
  .col {{ width: {pw}px; display: flex; flex-direction: column; align-items: center; }}
  .t {{ font-size: 17px; font-weight: 700; color: #111; height: 28px; line-height: 28px;
        white-space: nowrap; }}
  .panel {{ width: {pw}px; height: {ph}px; background: {scrim}; border-radius: 12px 12px 0 0;
            overflow: hidden; padding: {pad}px {pad}px 0 {pad}px; margin-top: 8px;
            box-shadow: 0 1px 10px rgba(0,0,0,.20); }}
  .panel img {{ width: {zw}px; height: {zh}px; display: block; }}
  .cap {{ font-size: 15px; color: #1B1B1F; height: 26px; line-height: 26px; margin-top: 12px;
          white-space: nowrap; font-weight: 600; }}
  .cap .n {{ direction: ltr; unicode-bidi: isolate; font-weight: 700; }}
  .ctx {{ font-size: 13px; color: #3C3C43; height: 22px; line-height: 22px; margin-top: 12px;
          white-space: nowrap; }}
  .small {{ width: 300px; border-radius: 8px; overflow: hidden;
            box-shadow: 0 1px 10px rgba(0,0,0,.20); margin-top: 6px; }}
  .small img {{ width: 300px; display: block; }}
  .foot {{ margin: 18px auto 2px; font-size: 14px; color: #1B1B1F; text-align: center;
           height: 24px; line-height: 24px; white-space: nowrap; }}
</style>
</head>
<body>
  <div class="wrap">{b}{a}</div>
  <div class="foot">{foot}</div>
</body>
</html>
""".format(proj=PROJ, out=OUT, zw=zw, zh=zh, pw=panel_w, ph=panel_h, pad=pad,
           scrim=scrim_hex, b=col('b'), a=col('a'), foot=foot, bodyw=bodyw)

    p = os.path.join(PROJ, 'mock_sheet4.html')
    open(p, 'w', encoding='utf-8').write(html)
    print('wrote', p, 'body', bodyw)
    return p, bodyw


def shoot(p, bodyw):
    raw = os.path.join(OUT, 'sheet_cmp4_raw.png')
    subprocess.run(['google-chrome', '--headless', '--disable-gpu', '--hide-scrollbars',
                    '--force-device-scale-factor=1.5',
                    '--window-size=%d,%d' % (bodyw, 1000),
                    '--screenshot=' + raw, 'file://' + p], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    im = Image.open(raw).convert('RGB')
    px = im.load()
    w, h = im.size
    bg = px[2, 2]
    top = next(y for y in range(h) if any(px[x, y] != bg for x in range(0, w, 3)))
    bot = next(y for y in range(h - 1, -1, -1) if any(px[x, y] != bg for x in range(0, w, 3)))
    left = next(x for x in range(w) if any(px[x, y] != bg for y in range(top, bot, 3)))
    right = next(x for x in range(w - 1, -1, -1) if any(px[x, y] != bg for y in range(top, bot, 3)))
    pad = 14
    final = im.crop((max(0, left - pad), max(0, top - pad),
                     min(w, right + 1 + pad), min(h, bot + 1 + pad)))
    fp = os.path.join(OUT, 'sheet_cmp4.png')
    final.save(fp)
    print('final', fp, final.size, 'raw', (w, h))


if __name__ == '__main__':
    p, bodyw = build()
    shoot(p, bodyw)
