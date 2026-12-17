# -*- coding: utf-8 -*-
for f in ('lib/ui/settings_screen.dart', 'lib/ui/add_screen.dart'):
    lines = open(f, encoding='utf-8').read().split('\n')
    for i, l in enumerate(lines):
        if 'color: a.acc[' not in l:
            continue
        ctx = '\n'.join(lines[max(0, i - 4):i + 1])
        if 'TextStyle' in ctx and 'Icon(' not in ctx:
            print('%s:%d  %s' % (f, i + 1, l.strip()[:110]))
