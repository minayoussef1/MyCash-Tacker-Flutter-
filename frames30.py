# -*- coding: utf-8 -*-
"""Set the frame capture to exactly 30 frames covering the 340 ms animation."""
p = 'test/_anim_sheet_test.dart'
s = open(p, encoding='utf-8').read()
s = s.replace("""    for (var i = 1; i <= 34; i++) {
      await t.pump(const Duration(microseconds: 10000));
      await shot(i);
    }
    await t.pump(const Duration(milliseconds: 300));
    await shot(35);""",
              """    for (var i = 1; i <= 30; i++) {
      await t.pump(const Duration(microseconds: 11333));
      await shot(i);
    }""")
open(p, 'w', encoding='utf-8').write(s)
print('11333' in s)
