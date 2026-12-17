# -*- coding: utf-8 -*-
"""Where accent / semantic colours are used as TEXT (not as a chip background),
and whether they pass 4.5:1 on the card they sit on."""
import os, re, collections
from audit_contrast import parse_hex, ratio

PROJ = '/tmp/work/proj'
LIB = os.path.join(PROJ, 'lib')
WHITE = (255, 255, 255, 1)
PAGE = (237, 237, 242, 1)

ACC = {}
s = open(os.path.join(PROJ, 'lib/core/theme/palette.dart'), encoding='utf-8').read()
blk = s[s.index('kAccents'):]
blk = blk[:blk.index('};')]
for m in re.finditer(r"'([a-z0-9]+)': \['#([0-9A-Fa-f]{6})', '#([0-9A-Fa-f]{6})'\]", blk):
    ACC[m.group(1)] = (m.group(2), m.group(3))

SEM = {'Sem.inc': '22C55E', 'Sem.exp': 'EF4444', 'Sem.loan': '8B5CF6', 'Sem.rep': '06B6D4'}


def kind_of(lines, i):
    """text if the colour is inside a Text/TextStyle within a couple of lines."""
    window = '\n'.join(lines[max(0, i - 3):i + 3])
    if re.search(r'TextStyle\(|Text\(', window):
        return 'text'
    if 'Icon(' in window:
        return 'icon'
    if 'BoxDecoration' in window or 'Container(' in window:
        return 'chip/bg'
    return 'other'


rows = []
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
            if not m:
                continue
            tok = m.group(1)
            if tok.startswith('Sem.'):
                h = SEM[tok]
            else:
                idx = int(tok[tok.index('[') + 1])
                h = ACC.get('blue', ('4f7cff', '7c5cff'))[idx]  # default accent
            k = kind_of(lines, i)
            rows.append((rel, i + 1, tok, h, k, round(ratio(parse_hex(h), WHITE), 2),
                         round(ratio(parse_hex(h), PAGE), 2)))

c = collections.Counter(r[4] for r in rows)
print('accent/semantic colour uses by context:', dict(c))
print()
texts = [r for r in rows if r[4] == 'text']
print('as text: %d uses, under 4.5:1 on white: %d' % (len(texts), sum(1 for r in texts if r[5] < 4.5)))
by_file = collections.Counter(r[0] for r in texts if r[5] < 4.5)
for f, n in by_file.most_common(12):
    ex = [r for r in texts if r[0] == f and r[5] < 4.5][:2]
    print('  %-40s %2d  %s' % (f, n, ', '.join('%s:%d %s %.2f' % (x[0], x[1], x[2], x[5]) for x in ex)))
