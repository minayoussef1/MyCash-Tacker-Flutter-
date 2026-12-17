# -*- coding: utf-8 -*-
p = 'lib/ui/onboarding_screen.dart'
s = open(p, encoding='utf-8').read()
old = u"""    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }"""
assert s.count(old) == 1, s.count(old)
s = s.replace(old, u"""    } else if (!_c.isAnimating) {
      _c.value = 0.5; // mock: float removed
    }""")
open(p, 'w', encoding='utf-8').write(s)
print('float removed')
