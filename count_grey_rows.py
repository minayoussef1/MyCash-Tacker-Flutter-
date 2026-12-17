# -*- coding: utf-8 -*-
"""Exact count: #8E8E93 used as a row-chip argument, per screen."""
import os, re, collections

PROJ = '/tmp/work/proj'
LIB = os.path.join(PROJ, 'lib')
CALLS = ('IosRow(', 'SettingsRow(', 'iconRow(', '_OptRow(', '_Insight(')

per = collections.Counter()
other = []
for root, dirs, names in os.walk(LIB):
    for n in names:
        if not n.endswith('.dart'):
            continue
        path = os.path.join(root, n)
        rel = os.path.relpath(path, PROJ)
        src = open(path, encoding='utf-8').read()
        lines = src.split('\n')
        for i, line in enumerate(lines):
            if '8E8E93' not in line or line.strip().startswith('//'):
                continue
            window = '\n'.join(lines[max(0, i - 6):i + 3])
            if any(c in window for c in CALLS):
                per[rel] += 1
            else:
                other.append('%s:%d  %s' % (rel, i + 1, line.strip()[:90]))

print('row-chip uses:', sum(per.values()), 'in', len(per), 'files')
for f, c in per.most_common():
    print('  %-42s %d' % (f, c))
print()
print('other uses:', len(other))
for o in other:
    print('  ', o)
