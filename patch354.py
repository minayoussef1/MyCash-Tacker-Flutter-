# -*- coding: utf-8 -*-
"""354: (1) checkmark scale: elasticOut/220ms -> easeOut/300ms.
(2) the perpetual _Float bob is removed; _Float becomes a static passthrough."""
p = 'lib/ui/onboarding_screen.dart'
s = open(p, encoding='utf-8').read()

# --- 1. checkmark
old = u"""            AnimatedScale(
              scale: widget.on ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.elasticOut,"""
new = u"""            AnimatedScale(
              scale: widget.on ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,"""
assert s.count(old) == 1, s.count(old)
s = s.replace(old, new)

# --- 2. remove the float
doc_start = s.index(u"/// حركة «طفو» هادية")
cls = u"class _Float extends StatefulWidget {"
i = s.index(cls, doc_start)
j = s.index(u"{", i)
depth = 0
end = None
k = j
while k < len(s):
    if s[k] == u'{':
        depth += 1
    elif s[k] == u'}':
        depth -= 1
        if depth == 0:
            end = k + 1
            break
    k += 1
assert end is not None
# _FloatState is a separate top-level class right after _Float
i2 = s.index(u"class _FloatState", end)
j2 = s.index(u"{", i2)
depth = 0
end2 = None
k = j2
while k < len(s):
    if s[k] == u'{':
        depth += 1
    elif s[k] == u'}':
        depth -= 1
        if depth == 0:
            end2 = k + 1
            break
    k += 1
assert end2 is not None
end = end2
block = s[doc_start:end]
assert u"class _FloatState" in block, 'float state not inside the removed block'
replacement = (u"/// (354) حركة الطفو الدايمة اتشالت: الرسمة ساكنة زي باقي العناصر.\n"
               u"class _Still extends StatelessWidget {\n"
               u"  final Widget child;\n"
               u"  const _Still({required this.child});\n\n"
               u"  @override\n"
               u"  Widget build(BuildContext context) => child;\n"
               u"}")
s = s[:doc_start] + replacement + s[end:]
n = s.count(u"_Float(")
s = s.replace(u"_Float(", u"_Still(")
open(p, 'w', encoding='utf-8').write(s)
print('checkmark patched, float removed, call sites updated:', n)
print('remaining _Float refs:', s.count(u'_Float'))
print('elasticOut refs:', s.count(u'elasticOut'))
