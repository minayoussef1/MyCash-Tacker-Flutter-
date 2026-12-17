# -*- coding: utf-8 -*-
"""Every hardcoded near-grey colour used for text or icons, with counts."""
import os, re, collections

PROJ = '/tmp/work/proj'
LIB = os.path.join(PROJ, 'lib')
HEX = re.compile(r'0x([0-9A-Fa-f]{8})')
NAMED = ['Colors.grey', 'Colors.black54', 'Colors.black45', 'Colors.black38',
         'Colors.black26', 'Colors.white70', 'Colors.white60', 'Colors.white54',
         'Colors.white38', 'Colors.white30', 'Colors.black87']


def grey_of(h):
    a = h[:2]
    r, g, b = int(h[2:4], 16), int(h[4:6], 16), int(h[6:8], 16)
    if max(r, g, b) - min(r, g, b) <= 6:
        return True
    return False


def lum(r, g, b):
    def f(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)


def ratio_hex(h, bg=(255, 255, 255)):
    r, g, b = int(h[2:4], 16), int(h[4:6], 16), int(h[6:8], 16)
    a = int(h[:2], 16) / 255.0
    r = r * a + bg[0] * (1 - a)
    g = g * a + bg[1] * (1 - a)
    b = b * a + bg[2] * (1 - a)
    L1, L2 = lum(r, g, b), lum(*bg)
    hi, lo = max(L1, L2), min(L1, L2)
    return round((hi + 0.05) / (lo + 0.05), 2)


per_hex = collections.Counter()
per_file = collections.Counter()
samples = collections.defaultdict(list)

for root, dirs, names in os.walk(LIB):
    for n in names:
        if not n.endswith('.dart'):
            continue
        path = os.path.join(root, n)
        rel = os.path.relpath(path, PROJ)
        if rel.startswith('lib/core/theme/'):
            continue
        lines = open(path, encoding='utf-8').read().split('\n')
        for i, line in enumerate(lines):
            if line.strip().startswith('//'):
                continue
            for m in HEX.finditer(line):
                h = m.group(1).upper()
                if not grey_of(h):
                    continue
                # only colours that are used as a foreground: colour: / .color = / Color param
                if not re.search(r'color\s*[:=]|Color\(', line):
                    continue
                per_hex[h] += 1
                per_file[rel] += 1
                if len(samples[h]) < 3:
                    samples[h].append('%s:%d' % (rel, i + 1))
            for nm in NAMED:
                if nm in line and 'color' in line:
                    per_hex[nm] += 1
                    per_file[rel] += 1

print('=== hardcoded greys (fg colours), by value')
for h, c in per_hex.most_common():
    if True:
        print('  %-18s %3d   on-white=%s  on-page=%s   %s'
              % (h, c, ratio_hex(h) if not h.startswith('Colors') else '-',
                 ratio_hex(h, (237, 237, 242)) if not h.startswith('Colors') else '-',
                 ', '.join(samples.get(h, []))))
print()
print('=== by file')
for f, c in per_file.most_common():
    print('  %-42s %d' % (f, c))
