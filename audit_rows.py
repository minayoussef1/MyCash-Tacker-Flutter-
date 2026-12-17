# -*- coding: utf-8 -*-
"""How many row chips use the leftover grey vs an accent/semantic colour."""
import os, re, collections

PROJ = '/tmp/work/proj'
LIB = os.path.join(PROJ, 'lib')
ROWS = ('IosRow(', 'SettingsRow(', 'iconRow(', '_OptRow(', '_Row(', 'RowItem(')


def classify(arg):
    a = arg.strip()
    if '8E8E93' in a:
        return 'leftover grey #8E8E93'
    if a.startswith('Sem.'):
        return 'semantic (Sem.*)'
    if 'acc[' in a:
        return 'accent'
    if a.startswith('p.'):
        return 'palette token'
    if a.startswith('const Color(0x'):
        return 'other fixed hex'
    if a.startswith('Color(0x'):
        return 'other fixed hex'
    if a in ('Colors.white', 'Colors.black'):
        return 'black/white'
    return 'other/variable'


def main():
    counts = collections.Counter()
    per_file = collections.Counter()
    greys = []
    for root, dirs, names in os.walk(LIB):
        for n in names:
            if not n.endswith('.dart'):
                continue
            path = os.path.join(root, n)
            rel = os.path.relpath(path, PROJ)
            src = open(path, encoding='utf-8').read()
            for m in re.finditer(r'\b(IosRow|SettingsRow|iconRow|_OptRow)\s*\(', src):
                chunk = src[m.end():m.end() + 260]
                # colour: either `color: X` or the 2nd positional argument
                cm = re.search(r'color:\s*([^,\n]+)', chunk)
                if not cm:
                    continue
                kind = classify(cm.group(1))
                counts[kind] += 1
                if kind == 'leftover grey #8E8E93':
                    line = src[:m.start()].count('\n') + 1
                    per_file[rel] += 1
                    greys.append('%s:%d' % (rel, line))
    print('row chip colours:')
    for k, v in counts.most_common():
        print('  %-26s %d' % (k, v))
    print()
    print('leftover grey rows by file:')
    for f, c in per_file.most_common():
        print('  %-42s %d' % (f, c))
    print('total', sum(per_file.values()))


if __name__ == '__main__':
    main()
