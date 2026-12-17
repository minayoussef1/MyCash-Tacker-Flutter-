# -*- coding: utf-8 -*-
import os, re
from audit_contrast import parse_hex, over, ratio

PROJ = '/tmp/work/proj'
LIB = os.path.join(PROJ, 'lib')
CARD = (255, 255, 255, 1)
DEFAULT_ACC = ('4f7cff', '7c5cff')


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
            m = re.search(r'(p\.text|p\.mut|a\.acc\[\d\])\s*\.\s*withValues\(alpha:\s*([0-9.]+)\)', line)
            if not m:
                continue
            k = classify(lines, i)
            if k in ('text', 'icon'):
                base, a = m.group(1), float(m.group(2))
                h = '6B6B70' if base == 'p.mut' else ('000000' if base == 'p.text' else DEFAULT_ACC[0])
                fg = parse_hex(h)
                comp = over((fg[0], fg[1], fg[2], a), CARD)
                print('%-40s %5d  %-4s %-6s alpha=%.2f  ratio=%.2f  | %s'
                      % (rel, i + 1, k, base, a, ratio(comp, CARD), line.strip()[:90]))
