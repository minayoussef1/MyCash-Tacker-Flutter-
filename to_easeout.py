# -*- coding: utf-8 -*-
p = 'lib/ui/stack_menu.dart'
s = open(p, encoding='utf-8').read()
old = u"curve: Curves.easeOutBack,"
assert s.count(old) == 1, s.count(old)
s = s.replace(old, u"curve: Curves.easeOut,")
open(p, 'w', encoding='utf-8').write(s)
print('curve -> easeOut')
