# -*- coding: utf-8 -*-
p = 'lib/ui/ios_feedback.dart'
s = open(p, encoding='utf-8').read()
old = u"parent: _c, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);"
assert s.count(old) == 1, s.count(old)
s = s.replace(old, u"parent: _c, curve: Curves.easeOut, reverseCurve: Curves.easeIn);")
open(p, 'w', encoding='utf-8').write(s)
print('toast fade -> easeOut')
