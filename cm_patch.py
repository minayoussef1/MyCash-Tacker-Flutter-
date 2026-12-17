# -*- coding: utf-8 -*-
"""Patch the two screens for the 'after' shot, using contrast_spec as the only
source of the colours."""
import shutil, sys
sys.path.insert(0, '/tmp/work/proj')
from contrast_spec import CHIP, TEXT

FILES = ('lib/ui/settings_screen.dart', 'lib/ui/add_screen.dart')
GREY = u'const Color(0xFF8E8E93)'
ACC = u'const Color(0xFF%s)' % CHIP['after'].upper()
DARK = u'const Color(0xFF%s)' % TEXT['after'].upper()
TEXT_LINES = {u'lib/ui/settings_screen.dart': [476],
              u'lib/ui/add_screen.dart': [998, 1357]}

for f in FILES:
    shutil.copy2(f, '/tmp/cm_bk_' + f.split('/')[-1])
    lines = open(f, encoding='utf-8').read().split('\n')
    chips = 0
    for i, l in enumerate(lines):
        if GREY in l:
            lines[i] = l.replace(GREY, ACC)
            chips += 1
    texts = 0
    for ln in TEXT_LINES[f]:
        i = ln - 1
        if u'a.acc[0]' in lines[i]:
            lines[i] = lines[i].replace(u'a.acc[0]', DARK)
            texts += 1
    open(f, 'w', encoding='utf-8').write('\n'.join(lines))
    print('%s: chips -> %s (%d), text -> %s (%d)' % (f, ACC, chips, DARK, texts))
