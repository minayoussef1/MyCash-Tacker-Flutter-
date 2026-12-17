# -*- coding: utf-8 -*-
"""354: the sheet no longer overshoots anywhere - the blur ramp follows the same
easeOut curve as the slide, and the stale comment goes."""
p = 'lib/ui/stack_menu.dart'
s = open(p, encoding='utf-8').read()

a = u"        curve: Curves.easeOutBack, // تخطّي بسيط فوق موضع الشيت ويرجع — زنبرك iOS"
assert s.count(a) == 1
s = s.replace(a, u"        curve: Curves.easeOut, // (354) بدون تخطّي: الشيت بيطلع ويكفّ زي iOS")

b = u"/// متزامنة زي iOS: الشيت بيطلع من تحت بمنحنى فيه تخطّي بسيط (easeOutBack)،"
assert s.count(b) == 1
s = s.replace(b, u"/// متزامنة زي iOS: الشيت بيطلع من تحت بمقدار ارتفاعه هو بمنحنى easeOut (354)،")

open(p, 'w', encoding='utf-8').write(s)
print('blur curve + comment updated')
