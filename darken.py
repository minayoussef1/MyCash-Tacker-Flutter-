# -*- coding: utf-8 -*-
"""Darken a colour until it reaches the target contrast on a given background."""


def lum(c):
    def f(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(c[0]) + 0.7152 * f(c[1]) + 0.0722 * f(c[2])


def ratio(a, b=(255, 255, 255)):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def hexc(s):
    s = s.lstrip('#')
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


def darken_to(h, target=4.5, bg=(255, 255, 255)):
    c = hexc(h)
    best = None
    # scale towards black in 1% steps, keep hue
    for i in range(0, 101):
        k = 1 - i / 100.0
        d = tuple(int(round(v * k)) for v in c)
        if ratio(d, bg) >= target:
            best = d
            break
    return best


for name, h in (('blue accent', '4F7CFF'), ('amber accent', 'FBBF24'),
                ('grey chip', '8E8E93')):
    d = darken_to(h)
    print('%-14s #%s ratio %.2f  ->  #%02X%02X%02X ratio %.2f'
          % (name, h, ratio(hexc(h)), d[0], d[1], d[2], ratio(d)))
    print('   white on original: %.2f   white on darkened: %.2f'
          % (ratio((255, 255, 255), hexc(h)), ratio((255, 255, 255), d)))
