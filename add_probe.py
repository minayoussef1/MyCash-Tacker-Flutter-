# -*- coding: utf-8 -*-
p = 'lib/ui/stack_menu.dart'
s = open(p, encoding='utf-8').read()
old = u"      ).value;\n      // (336) "
assert old in s, 'anchor missing'
new = u"      ).value;\n      debugPrint('T ${t.toStringAsFixed(3)}');\n      // (336) "
s = s.replace(old, new, 1)
open(p, 'w', encoding='utf-8').write(s)
print('debugPrint inserted')
