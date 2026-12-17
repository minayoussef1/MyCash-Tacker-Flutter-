# -*- coding: utf-8 -*-
"""Detail for the faint spots: what each #8E8E93 colours, and the alpha'd text."""
import os, re, json

PROJ = '/tmp/work/proj'
GREY = '0xFF8E8E93'


def ctx(lines, i, back=2, fwd=1):
    a = max(0, i - back)
    b = min(len(lines), i + fwd + 1)
    return [l.strip() for l in lines[a:b] if l.strip()]


def classify(lines, i):
    window = ' '.join(lines[max(0, i - 3):i + 2])
    if 'Icon(' in window:
        return 'icon'
    if 'Text(' in window or 'TextStyle' in window:
        return 'text'
    return 'other'


rows = []
for root, dirs, names in os.walk(os.path.join(PROJ, 'lib')):
    for n in names:
        if not n.endswith('.dart'):
            continue
        path = os.path.join(root, n)
        rel = os.path.relpath(path, PROJ)
        lines = open(path, encoding='utf-8').read().split('\n')
        for i, line in enumerate(lines):
            if line.strip().startswith('//'):
                continue
            if GREY in line:
                rows.append(dict(file=rel, line=i + 1, kind=classify(lines, i), ctx=ctx(lines, i)))

print('#8E8E93 uses:', len(rows))
for r in rows:
    print('%-42s %5d  %-6s  %s' % (r['file'], r['line'], r['kind'], ' | '.join(r['ctx'])[:150]))

print()
print('=== p.mut with alpha on text/icon')
for root, dirs, names in os.walk(os.path.join(PROJ, 'lib')):
    for n in names:
        if not n.endswith('.dart'):
            continue
        path = os.path.join(root, n)
        rel = os.path.relpath(path, PROJ)
        lines = open(path, encoding='utf-8').read().split('\n')
        for i, line in enumerate(lines):
            if line.strip().startswith('//'):
                continue
            if re.search(r'p\.mut\s*\.\s*withValues\(alpha:', line):
                print('%-42s %5d  %-6s  %s' % (rel, i + 1, classify(lines, i), line.strip()[:120]))
