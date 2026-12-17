# -*- coding: utf-8 -*-
"""354: the sheet slides by its own height with easeOut (iOS), instead of
translating the whole page (852 pt) with an overshooting curve."""
p = 'lib/ui/stack_menu.dart'
s = open(p, encoding='utf-8').read()

a = u"pageBuilder: (ctx, _, __) => PopScope("
assert s.count(a) == 1
s = s.replace(a, u"pageBuilder: (ctx, anim, __) => PopScope(")

b = u"""                child: bare
                    ? child
                    : _HalfSheet(
                        compact: compact,
                        startFull: startFull,
                        grouped: grouped,
                        child: child),"""
assert s.count(b) == 1, s.count(b)
new_b = u"""                child: SlideTransition(
                  position: Tween<Offset>(
                          begin: const Offset(0, 1), end: Offset.zero)
                      .animate(CurvedAnimation(
                          parent: anim,
                          curve: Curves.easeOut,
                          reverseCurve: Curves.easeInCubic)),
                  child: bare
                      ? child
                      : _HalfSheet(
                          compact: compact,
                          startFull: startFull,
                          grouped: grouped,
                          child: child),
                ),"""
s = s.replace(b, new_b)

c = u"""          FractionalTranslation(
            translation: Offset(0, 1 - t),
            child: page,
          ),"""
assert s.count(c) == 1, s.count(c)
s = s.replace(c, u"          page,")

open(p, 'w', encoding='utf-8').write(s)
print('sheet slide patched')
