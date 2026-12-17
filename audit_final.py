# -*- coding: utf-8 -*-
"""Final numbers for the contrast report."""
import json, re, os
from audit_contrast import PAL, parse_hex, over, ratio, acc, SEM

WHITE = (255, 255, 255, 1)
PAGE = (237, 237, 242, 1)
CARD_DARK = (28, 28, 30, 1)


def r(fg_hex, bg):
    return round(ratio(parse_hex(fg_hex), bg), 2)


print('white glyph on leftover grey #8E8E93 :', r('FFFFFF', parse_hex('8E8E93')))
print('grey #8E8E93 vs white card            :', r('8E8E93', WHITE))
print('grey #8E8E93 vs page #EDEDF2          :', r('8E8E93', PAGE))
print('grey #8E8E93 as text on white         :', r('8E8E93', WHITE))
for name, h in (('iOS blue', '007AFF'), ('green', '34C759'), ('orange', 'FF9500'),
                ('purple', 'AF52DE'), ('red', 'FF3B30'), ('teal', '5AC8FA')):
    print('white glyph on %-9s #%s        : %s' % (name, h, r('FFFFFF', parse_hex(h))))
print()
print('p.mut light on white/page             :', r('6B6B70', WHITE), r('6B6B70', PAGE))
print('p.mut dark on #1C1C1E                 :', r('9A9AA3', CARD_DARK))
print()

A = acc()
fail45 = [(n, i, h, r(h, WHITE)) for n, p in A.items() for i, h in enumerate(p) if r(h, WHITE) < 4.5]
fail3 = [(n, i, h, r(h, WHITE)) for n, p in A.items() for i, h in enumerate(p) if r(h, WHITE) < 3.0]
print('accents: %d colours, under 4.5:1 on white = %d, under 3:1 = %d'
      % (len(A) * 2, len(fail45), len(fail3)))
print('worst accents on white:', sorted(fail45, key=lambda x: x[3])[:6])
print()
for k, h in SEM.items():
    print('sem %-12s #%s  on white %s  on page %s' % (k, h, r(h, WHITE), r(h, PAGE)))
