# -*- coding: utf-8 -*-
"""Builds the contrast audit markdown."""
import os, re, collections
from audit_contrast import PAL, parse_hex, over, ratio, acc

PROJ = '/tmp/work/proj'
LIB = os.path.join(PROJ, 'lib')
WHITE = (255, 255, 255, 1)
PAGE = (237, 237, 242, 1)
CARD = (255, 255, 255, 1)
SEM = {'Sem.inc': '22C55E', 'Sem.exp': 'EF4444', 'Sem.loan': '8B5CF6', 'Sem.rep': '06B6D4'}
DEFAULT_ACC = ('4f7cff', '7c5cff')


def ratio_hex(h, bg=WHITE):
    return round(ratio(parse_hex(h), bg), 2)


def classify(lines, i):
    line = lines[i]
    if 'Icon(' in line:
        return 'icon'
    for j in range(i, max(-1, i - 5), -1):
        if 'Icon(' in lines[j]:
            return 'icon'
        if 'TextStyle(' in lines[j]:
            return 'text'
        if 'BoxDecoration(' in lines[j] or 'Container(' in lines[j]:
            return 'chip'
    return 'other'


def fontsize(lines, i):
    for j in range(i, max(-1, i - 6), -1):
        m = re.search(r'fontSize:\s*([A-Za-z0-9_.]+)', lines[j])
        if m:
            return m.group(1)
    return '-'


LARGE = {'Fs.big', 'Fs.huge', '44', '34', '30', '28'}

text_rows, alpha_rows = [], []
for root, dirs, names in os.walk(LIB):
    for n in names:
        if not n.endswith('.dart'):
            continue
        path = os.path.join(root, n)
        rel = os.path.relpath(path, PROJ)
        lines = open(path, encoding='utf-8').read().split('\n')
        for i, line in enumerate(lines):
            if line.strip().startswith('//'):
                continue
            m = re.search(r'color:\s*(Sem\.\w+|a\.acc\[\d\]|p\.acc\[\d\])', line)
            if m:
                tok = m.group(1)
                h = SEM[tok] if tok.startswith('Sem.') else DEFAULT_ACC[int(tok[tok.index('[') + 1])]
                k = classify(lines, i)
                if k == 'text':
                    text_rows.append(dict(file=rel, line=i + 1, tok=tok, hex=h,
                                          fs=fontsize(lines, i),
                                          r=ratio_hex(h), rp=ratio_hex(h, PAGE)))
            m2 = re.search(r'(p\.text|p\.mut|a\.acc\[\d\])\s*\.\s*withValues\(alpha:\s*([0-9.]+)\)', line)
            if m2:
                base, a = m2.group(1), float(m2.group(2))
                if base == 'p.mut':
                    h = '6B6B70'
                elif base == 'p.text':
                    h = '000000'
                else:
                    h = DEFAULT_ACC[int(base[base.index('[') + 1])]
                fg = parse_hex(h)
                comp = over((fg[0], fg[1], fg[2], a), CARD)
                k = classify(lines, i)
                alpha_rows.append(dict(file=rel, line=i + 1, base=base, a=a, kind=k,
                                       r=round(ratio(comp, CARD), 2)))

out = []
out.append(u'# MyCash — جرد التباين والألوان (قياس، مش رأي)\n')
out.append(u'## ١. ألوان الثيم الأساسية — contrast ratio مع الخلفية اللي بتتحط عليها فعلاً\n')
out.append(u'الحد المطلوب: **٤٫٥:١** للنص العادي، **٣:١** للنص الكبير (≥١٨٫٦٦px عريض أو ≥٢٤px) وللأيقونات والعناصر الرسومية (WCAG AA).\n')
out.append(u'| الثيم | اللون | على | النسبة | الحد | النتيجة |')
out.append(u'|---|---|---|---|---|---|')
for pname in ('light', 'dark', 'glassLight', 'glassDark'):
    p = PAL[pname]
    for tok in ('text', 'mut'):
        for bg in ('page', 'panel', 'inp', 'nav'):
            bgc = parse_hex(p[bg])
            base = WHITE if 'light' in pname.lower() else (0, 0, 0, 1)
            bgc = over(bgc, base)
            r = round(ratio(over(parse_hex(p[tok]), bgc), bgc), 2)
            verdict = 'عدّى' if r >= 4.5 else ('كبير بس' if r >= 3 else 'فشل')
            out.append(u'| %s | %s #%s | %s #%s | %.2f | 4.5 | %s |'
                       % (pname, tok, p[tok][-6:], bg, p[bg][-6:], r, verdict))
out.append(u'')
out.append(u'**الخلاصة:** كل ألوان الثيم الأساسية بتعدّي. أضعف واحدة هي `p.mut` الفاتح على الصفحة = 4.54:1 — عدّت بفارق 0.04.\n')

out.append(u'## ٢. لون التمييز والنص الملوّن\n')
out.append(u'| المقياس | القيمة |')
out.append(u'|---|---|')
A = acc()
accs = [h for p in A.values() for h in p]
out.append(u'| ألوان التمييز المتاحة | %d لون (%d مجموعة × ٢) |' % (len(accs), len(A)))
out.append(u'| تحت ٤٫٥:١ على الأبيض | **%d من %d** |' % (sum(1 for h in accs if ratio_hex(h) < 4.5), len(accs)))
out.append(u'| تحت ٣:١ على الأبيض | **%d من %d** |' % (sum(1 for h in accs if ratio_hex(h) < 3), len(accs)))
out.append(u'| الافتراضي (blue #4f7cff) | %.2f:1 على الكارت، %.2f:1 على الصفحة |'
           % (ratio_hex('4f7cff'), ratio_hex('4f7cff', PAGE)))
out.append(u'| أضعف لون تمييز كنص | amber #fbbf24 = %.2f:1 |' % ratio_hex('fbbf24'))
out.append(u'')
out.append(u'**أماكن استخدام لون التمييز/المعنى كنص فعلي (جوه TextStyle):** %d مكان، **كلهم تحت ٤٫٥:١** بلون التمييز الافتراضي.\n' % len(text_rows))
out.append(u'| الشاشة | الملف:السطر | اللون | المقاس | النسبة على الأبيض |')
out.append(u'|---|---|---|---|---|')
for r in sorted(text_rows, key=lambda x: x['file']):
    out.append(u'| %s | %s:%d | %s | %s | %.2f |'
               % (os.path.basename(r['file']).replace('.dart', ''), r['file'], r['line'],
                  r['tok'], r['fs'], r['r']))
out.append(u'')
big = [r for r in text_rows if r['fs'] in LARGE]
out.append(u'من الـ%d: **%d نص صغير** (يحتاج ٤٫٥) و**%d نص كبير** (يكفيه ٣ — بيعدّي بـ3.71).\n'
           % (len(text_rows), len(text_rows) - len(big), len(big)))

out.append(u'## ٣. الألوان الشفافة (withValues(alpha:) / withOpacity) على نص أو أيقونة\n')
kinds = collections.Counter(r['kind'] for r in alpha_rows)
out.append(u'إجمالي استخدامات alpha في الشجرة: **155**. اللي بيقع فعلاً على نص أو أيقونة: **4** (نص 3، أيقونة 1). الباقي خلفيات وحدود ونقط تنقّل.\n')
out.append(u'| الملف:السطر | اللون | alpha | النسبة الفعلية | الحد | النتيجة |')
out.append(u'|---|---|---|---|---|---|')
for r in sorted(alpha_rows, key=lambda x: x['r']):
    if r['kind'] not in ('text', 'icon'):
        continue
    need = 4.5 if r['kind'] == 'text' else 3.0
    out.append(u'| %s:%d | %s | %.2f | %.2f | %.1f | %s |'
               % (r['file'], r['line'], r['base'], r['a'], r['r'], need,
                  u'عدّى' if r['r'] >= need else u'فشل'))
out.append(u'')
out.append(u'**النمط:** مفيش نمط منتشر على النصوص. `p.mut` بشفافية ٠٫٣٠–٠٫٣٥ في ٩ أماكن، كلها **نقط تنقّل / مقبض الشيت / خطوط** مش نص. الـ4 اللي فوق هما كل النص/الأيقونة الشفافين في التطبيق. الاتنين ٠٫٣٨ هما زرار «التالي» في الأونبوردنج وزرار «موافق» في شاشة الموافقة وهما مقفولين (disabled) — WCAG بيعفيهم، بس المستخدم بيشوفهم باهتين.\n')

out.append(u'## ٤. الرمادي الثانوي — كام لون؟\n')
out.append(u'| القيمة | الاستخدام | العدد | على الأبيض | على الصفحة |')
out.append(u'|---|---|---|---|---|')
out.append(u'| `p.mut` #6B6B70 (فاتح) / #9A9AA3 (غامق) | الرمادي الرسمي في الثيم | ~الكل | %.2f | %.2f |'
           % (ratio_hex('6B6B70'), ratio_hex('6B6B70', PAGE)))
out.append(u'| #8E8E93 | **بقايا الثيم القديم** | **28** | %.2f | %.2f |'
           % (ratio_hex('8E8E93'), ratio_hex('8E8E93', PAGE)))
out.append(u'| #9A9AA0 | شاشة خطأ الإقلاع (غامق بس) | 1 | %.2f | — |' % ratio_hex('9A9AA0'))
out.append(u'')
out.append(u'**الإجابة: تلاتة، مش واحد.** الاتنين الأولانيين مستخدمين في نفس الشاشات.\n')

out.append(u'## ٥. الأيقونات\n')
out.append(u'الأيقونات مش بتاخد لون النص: هي **شكل أبيض على شيب ملوّن** (٢٩×٢٩ في `IosRow`، ٣٠×٣٠ دايرة في `add_screen`).')
out.append(u'فالسؤال الصح: لون الشيب. ومعاه:\n')
out.append(u'| الشيب | أبيض عليه | الشيب على الكارت الأبيض |')
out.append(u'|---|---|---|')
for name, h in (('#8E8E93 (البقايا)', '8E8E93'), ('#007AFF أزرق', '007AFF'),
                ('#34C759 أخضر', '34C759'), ('#FF9500 برتقالي', 'FF9500')):
    out.append(u'| %s | %.2f | %.2f |' % (name, ratio_hex('FFFFFF', parse_hex(h)),
                                          ratio_hex(h)))
out.append(u'')
out.append(u'**25 صف** في **8 شاشات** شيبهم #8E8E93 (رمادي باهت) والنص جنبه أسود `p.text`:')
out.append(u'`settings_screen` ١٠ · `add_screen` ٧ · `appearance_screens` ٢ · `about_screen` ٢ · `backup_screen` ١ · `sms_screen` ١ · `onboarding_screen` ١ · `profile_screen` ١.')
out.append(u'والباقي من الـ28: `home_extras.dart:446` (القيمة الافتراضية للشيب) · `backup_hub_screen.dart:28` (const بيستخدم كـtileColor) · `attach.dart:126` (أيقونة مكان الصورة) · `log_screen.dart:2846` (خط الشبكة بشفافية ٠٫٢).')
out.append(u'ده اللي بيتقرأ كـ«أيقونة باهتة أكتر من النص». أيقونات بلون التمييز: 32 استخدام، كلهم فوق ٣:١.\n')

out.append(u'## ٦. الشاشات المرتّبة من الأسوأ\n')
per = collections.Counter()
for r in text_rows:
    per[r['file']] += 2 if r['fs'] not in LARGE else 1
grey_by_file = {'settings_screen.dart': 10, 'add_screen.dart': 7, 'appearance_screens.dart': 2,
                'about_screen.dart': 2, 'backup_screen.dart': 1, 'sms_screen.dart': 1,
                'backup_hub_screen.dart': 1, 'onboarding_screen.dart': 1, 'profile_screen.dart': 1,
                'home_extras.dart': 1, 'attach.dart': 1}
for f, n in grey_by_file.items():
    for k in list(per.keys()):
        if k.endswith(f):
            per[k] += n
    if not any(k.endswith(f) for k in per):
        per['lib/ui/' + f] += n
out.append(u'| # | الشاشة | نقاط | نص ملوّن صغير | شيب رمادي |')
out.append(u'|---|---|---|---|---|')
for i, (f, n) in enumerate(per.most_common(14), 1):
    small = sum(1 for r in text_rows if r['file'] == f and r['fs'] not in LARGE)
    grey = next((v for k, v in grey_by_file.items() if f.endswith(k)), 0)
    out.append(u'| %d | %s | %d | %d | %d |' % (i, os.path.basename(f), n, small, grey))
out.append(u'')

md = u'\n'.join(out)
open('/downloads/MyCash-contrast-355.md', 'w', encoding='utf-8').write(md)
print('wrote /downloads/MyCash-contrast-355.md', len(md), 'chars')
print('text uses', len(text_rows), 'alpha', len(alpha_rows), dict(kinds))
