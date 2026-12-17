# -*- coding: utf-8 -*-
"""Contrast mock: settings + add screens before/after, plus the amber panel.
Every number on the image comes from contrast_spec."""
import os, subprocess, sys
sys.path.insert(0, '/tmp/work/proj')
from contrast_spec import chip_line, text_line, amber_line, CHIP, TEXT, AMBER

OUT = '/downloads'
PROJ = '/tmp/work/proj'


def iso(t):
    return u'<span class="n">%s</span>' % t


def num(x):
    return iso('%.2f:1' % x)


def panel(state, shot, title, extra):
    c, t = chip_line(state), text_line(state)
    return u"""
    <div class="col">
      <div class="t">{title}</div>
      <div class="ph"><img src="file://{out}/{shot}"></div>
      <div class="cap">{chip}</div>
      <div class="cap2">{text}</div>
      <div class="note">{extra}</div>
    </div>""".format(
        title=title, out=OUT, shot=shot,
        chip=(u'الشيب %s · الأيقونة عليه %s · الشيب على الكارت %s'
              % (iso(c['hex']), num(c['icon']), num(c['card']))),
        text=((u'النص الملوّن %s · %s على الكارت (كان %s · %s)'
               % (iso(t['hex']), num(t['oncard']), iso('#' + TEXT['before']),
                  num(text_line('before')['oncard'])))
              if state == 'after' else
              (u'النص الملوّن %s · %s على الكارت'
               % (iso(t['hex']), num(t['oncard'])))),
        extra=extra)


def amber_block():
    b, a = amber_line('before'), amber_line('after')
    return u"""
  <div class="amber">
    <div class="at">أقوى دليل: التمييز «amber» كنص</div>
    <div class="arow">
      <div class="acell">
        <div class="achip" style="background:#{cb}"><span class="gl">أ</span></div>
        <div class="atext" style="color:#{cb}">تم الحفظ</div>
        <div class="acap">قبل · {hb} · {rb}</div>
      </div>
      <div class="acell">
        <div class="achip" style="background:#{ca}"><span class="gl">أ</span></div>
        <div class="atext" style="color:#{ca}">تم الحفظ</div>
        <div class="acap">بعد · {ha} · {ra}</div>
      </div>
    </div>
  </div>""".format(cb=AMBER['before'], ca=AMBER['after'],
                   hb=iso('#' + AMBER['before']), ha=iso('#' + AMBER['after']),
                   rb=num(b['oncard']), ra=num(a['oncard']))


def build():
    html = u"""<!DOCTYPE html>
<html lang="ar" dir="rtl"><head><meta charset="utf-8">
<style>
  @font-face {{ font-family: Cairo; src: url('file://{proj}/test/fonts/Cairo-400.ttf'); font-weight: 400; }}
  @font-face {{ font-family: Cairo; src: url('file://{proj}/test/fonts/Cairo-600.ttf'); font-weight: 600; }}
  @font-face {{ font-family: Cairo; src: url('file://{proj}/test/fonts/Cairo-700.ttf'); font-weight: 700; }}
  * {{ box-sizing: border-box; margin: 0; padding: 0; }}
  body {{ background: #DDDDE2; font-family: Cairo, sans-serif; padding: 18px; width: 852px; }}
  h1 {{ font-size: 20px; font-weight: 700; color: #111; text-align: center; height: 30px; line-height: 30px; }}
  .sub {{ font-size: 13px; color: #3C3C43; text-align: center; height: 22px; line-height: 22px; }}
  .sec {{ font-size: 16px; font-weight: 700; color: #111; margin: 16px 0 6px; height: 24px; line-height: 24px; }}
  .row {{ display: flex; gap: 20px; align-items: flex-start; }}
  .col {{ width: 393px; }}
  .t {{ font-size: 14px; font-weight: 700; color: #1B1B1F; height: 24px; line-height: 24px; }}
  .ph {{ width: 393px; height: 852px; border-radius: 10px; overflow: hidden;
         box-shadow: 0 1px 10px rgba(0,0,0,.20); }}
  .ph img {{ width: 393px; height: 852px; display: block; }}
  .cap {{ font-size: 13px; color: #1B1B1F; height: 22px; line-height: 22px; margin-top: 8px; white-space: nowrap; }}
  .cap2 {{ font-size: 13px; color: #1B1B1F; height: 22px; line-height: 22px; white-space: nowrap; }}
  .note {{ font-size: 12px; color: #6B6B70; height: 18px; line-height: 18px; white-space: nowrap; }}
  .n {{ direction: ltr; unicode-bidi: isolate; font-weight: 700; }}
  .amber {{ margin-top: 18px; background: #FFFFFF; border-radius: 12px; padding: 12px 16px;
            box-shadow: 0 1px 10px rgba(0,0,0,.14); }}
  .at {{ font-size: 15px; font-weight: 700; color: #111; height: 24px; line-height: 24px; }}
  .arow {{ display: flex; gap: 40px; margin-top: 6px; }}
  .acell {{ display: flex; align-items: center; gap: 12px; }}
  .achip {{ width: 40px; height: 40px; border-radius: 10px; display: flex; align-items: center;
            justify-content: center; }}
  .gl {{ color: #fff; font-size: 20px; font-weight: 700; }}
  .atext {{ font-size: 18px; font-weight: 600; }}
  .acap {{ font-size: 12.5px; color: #3C3C43; }}
</style></head><body>
  <h1>التباين — قبل / بعد</h1>
  <div class="sub">نفس المقياس ونفس الشاشة · الأرقام من نفس الثوابت اللي رسمت بيها</div>

  <div class="sec">الإعدادات</div>
  <div class="row">{s_before}{s_after}</div>

  <div class="sec">إضافة عملية</div>
  <div class="row">{a_before}{a_after}</div>

  {amber}
</body></html>""".format(
        proj=PROJ,
        s_before=panel('before', 'cm_set_b.png', 'قبل', u'شيب رمادي من بقايا الثيم القديم'),
        s_after=panel('after', 'cm_set_a2.png', 'بعد', u'نفس الشيب بلون التمييز'),
        a_before=panel('before', 'cm_add_b.png', 'قبل', u'شيب رمادي من بقايا الثيم القديم'),
        a_after=panel('after', 'cm_add_a2.png', 'بعد', u'نفس الشيب بلون التمييز'),
        amber=amber_block())

    p = os.path.join(PROJ, 'mock_contrast.html')
    open(p, 'w', encoding='utf-8').write(html)
    raw = OUT + '/mock_contrast_raw.png'
    subprocess.run(['google-chrome', '--headless', '--disable-gpu', '--hide-scrollbars',
                    '--force-device-scale-factor=1.5', '--window-size=852,2400',
                    '--screenshot=' + raw, 'file://' + p], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    from PIL import Image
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
    fp = OUT + '/mock_contrast.png'
    final.save(fp)
    print('wrote', fp, final.size)


if __name__ == '__main__':
    build()
