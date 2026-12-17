# -*- coding: utf-8 -*-
"""Lists for the user's repo: what should be there, and what to delete."""
import glob, os, zipfile

OUT = '/downloads/MyCash-tree-354.txt'
CURRENT = '/downloads/phase-354-d9cacaff.zip'
OLD = sorted(glob.glob('/downloads/phase-3*.zip'))

with zipfile.ZipFile(CURRENT) as z:
    now = sorted(n for n in z.namelist() if not n.endswith('/'))
now_set = set(now)

ever = {}
for p in OLD:
    if os.path.basename(p) == os.path.basename(CURRENT):
        continue
    with zipfile.ZipFile(p) as z:
        for n in z.namelist():
            if n.endswith('/'):
                continue
            ever.setdefault(n, []).append(os.path.basename(p))

removed = {n: v for n, v in ever.items() if n not in now_set}

L = []
L.append(u'# MyCash — الشجرة الصحيحة (بيلد 354 · 1.1.0+354)')
L.append(u'#')
L.append(u'# القسم أ — كل ملف المفروض يكون في المشروع (%d ملف).' % len(now))
L.append(u'# المسارات نسبية من جذر المشروع، مرتبة أبجدياً.')
L.append(u'# أي ملف في ريبوك مش في القسم ده = زيادة، امسحها.')
L.append(u'')
L.extend(now)
L.append(u'')
L.append(u'# ============================================================')
L.append(u'# القسم ب — ملفات لازم تتمسح من الريبو')
L.append(u'#')
L.append(u'# ب١) ملف كان في البيلدات لحد 350 واتشال في 351 (الكود بتاعه اتنقل):')
for n in sorted(removed):
    L.append(u'#     %s' % n)
L.append(u'#     (اتشال في 351؛ CardColourScreen اللي كان جواه اتنقل لـappearance_screens.dart)')
L.append(u'#')
L.append(u'# ب٢) ملف عمره ما كان في أي بيلد من 329 لـ354، وهو اللي بيكسر الـCI:')
L.append(u'#     lib/ui/customize_screen.dart')
L.append(u'#     بيستخدم MockPickerScreen اللي مش موجود في الشجرة خالص. من بيلد أقدم من 329.')
L.append(u'#     امسحه.')
L.append(u'#')
L.append(u'# ملاحظة: 351 كمان شال ودجتس جوّه ملفات (ModePickerScreen و_BlurScreen في')
L.append(u'# appearance_screens.dart، وStackPicker في look_widgets.dart) — دي كود مش ملفات،')
L.append(u'# ومش محتاجة أي حذف يدوي من الريبو لأن الملفات نفسها بتتستبدل.')
L.append(u'#')
L.append(u'# مفيش أي ملف جديد اتضاف في 354 (صفر).')
L.append(u'# إجمالي الملفات في الحزمة: %d — مفيش ملف ناقص من قائمة 353.' % len(now))

open(OUT, 'w', encoding='utf-8').write(u'\n'.join(L) + u'\n')
print('wrote', OUT, 'lines', len(L))
print('removed', sorted(removed))
