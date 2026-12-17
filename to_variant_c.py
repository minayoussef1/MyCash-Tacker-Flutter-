# -*- coding: utf-8 -*-
"""Throwaway patch for the third clip: keep easeOut but slide the sheet by its
own height (162 pt of the 852 pt screen) instead of the full screen height."""
p = 'lib/ui/stack_menu.dart'
s = open(p, encoding='utf-8').read()

a = u"curve: Curves.easeOutBack,"
assert s.count(a) == 1
s = s.replace(a, u"curve: Curves.easeOut,")

b = u"translation: Offset(0, 1 - t),"
assert s.count(b) == 1, s.count(b)
s = s.replace(b, u"translation: Offset(0, (1 - t) * 0.19),")

open(p, 'w', encoding='utf-8').write(s)
print('patched: easeOut + own-height slide')
