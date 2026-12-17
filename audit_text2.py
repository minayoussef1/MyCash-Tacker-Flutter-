# -*- coding: utf-8 -*-
"""Strict classification: a colour counts as TEXT only when it sits inside a
TextStyle block. Reports each use with its fontSize when one is on the line."""
import os, re, collections
from audit_contrast import parse_hex, ratio

PROJ = '/tmp/work/proj'
LIB = os.path.join(PROJ, 'lib')
WHITE = (255, 255, 255, 1)
PAGE = (237, 237, 242, 1)

SEM = {'Sem.inc': '22C55E', 'Sem.exp': 'EF4444', 'Sem.loan': '8B5CF6', 'Sem.rep': '06B6D4'}
DEFAULT_ACC = ('4f7cff', '7c5cff')


def classify(lines, i):
    line = lines[i]
    if 'Icon(' in line or re.search(r'Icon\(\s*$', lines[i - 1] if i else ''):
        return 'icon'
    for j in range(i, max(-1, i - 5), -1):
        if 'Icon(' in lines[j]:
            return 'icon'
        if 'TextStyle(' in lines[j]:
            return 'text'
        if 'BoxDecoration(' in lines[j] or 'Container(' in lines[j]:
            return 'chip/bg'
    return 'other'


def fontsize(lines, i):
    for j in range(i, max(-1, i - 6), -1):
        m = re.search(r'fontSize:\s*([A-Za-z0-9_.]+)', lines[j])
        if m:
            return m.group(1)
    return ''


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
            h = SEM[tok] if tok.startswith('Sem.') else DEFAULT_ACC[int(tok[tok.index('[') + 1])]
            rows.append(dict(file=rel, line=i + 1, tok=tok, hex=h, kind=classify(lines, i),
                             fs=fontsize(lines, i),
                             onwhite=round(ratio(parse_hex(h), WHITE), 2),
                             onpage=round(ratio(parse_hex(h), PAGE), 2)))

c = collections.Counter(r['kind'] for r in rows)
print('uses:', len(rows), dict(c))
texts = [r for r in rows if r['kind'] == 'text']
print('text uses:', len(texts), ' under 4.5:', sum(1 for r in texts if r['onwhite'] < 4.5))
fs = collections.Counter(r['fs'] for r in texts)
print('font sizes on those text uses:', dict(fs))
by_file = collections.Counter(r['file'] for r in texts)
print('by file:')
for f, n in by_file.most_common(20):
    print('  %-42s %d' % (f, n))
icons = [r for r in rows if r['kind'] == 'icon']
print('icon uses:', len(icons), 'under 3:1 on white:', sum(1 for r in icons if r['onwhite'] < 3))
