# -*- coding: utf-8 -*-
"""One source for the contrast mock: the colours below are written into the
Flutter source before rendering AND printed on the caption."""


def lum(c):
    def f(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(c[0]) + 0.7152 * f(c[1]) + 0.0722 * f(c[2])


def hexc(s):
    s = s.lstrip('#')
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


def ratio(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return round((hi + 0.05) / (lo + 0.05), 2)


WHITE = (255, 255, 255)
CARD = (255, 255, 255)
PAGE = (237, 237, 242)

# ---- what the mock shows
CHIP = {'before': '8E8E93', 'after': '4F7CFF'}   # icon chip background
TEXT = {'before': '4F7CFF', 'after': '466EE3'}   # accent used as text
AMBER = {'before': 'FBBF24', 'after': '947115'}  # the worst accent as text


def chip_line(state):
    c = CHIP[state]
    return dict(
        hex='#' + c.upper(),
        icon=ratio(WHITE, hexc(c)),          # white glyph on the chip
        card=ratio(hexc(c), CARD),           # chip against the white card
    )


def text_line(state):
    c = TEXT[state]
    return dict(hex='#' + c.upper(), oncard=ratio(hexc(c), CARD), onpage=ratio(hexc(c), PAGE))


def amber_line(state):
    c = AMBER[state]
    return dict(hex='#' + c.upper(), oncard=ratio(hexc(c), CARD), onpage=ratio(hexc(c), PAGE))


if __name__ == '__main__':
    for s in ('before', 'after'):
        print(s, 'chip', chip_line(s), 'text', text_line(s), 'amber', amber_line(s))
