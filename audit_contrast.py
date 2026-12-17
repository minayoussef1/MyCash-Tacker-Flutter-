# -*- coding: utf-8 -*-
"""Contrast + colour audit for MyCash. Numbers only, no opinions."""
import os, re, json, collections

PROJ = '/tmp/work/proj'
UI = os.path.join(PROJ, 'lib/ui')

# ---- palettes, copied from lib/core/theme/palette.dart
PAL = {
    'light':      dict(text='000000', mut='6B6B70', page='EDEDF2', panel='FFFFFF',
                       inp='F2F2F7', nav='F0FFFFFF', line='E5E5EA'),
    'dark':       dict(text='F5F5F7', mut='9A9AA3', page='000000', panel='1C1C1E',
                       inp='26262B', nav='000000', line='38383A'),
    'glassLight': dict(text='000000', mut='6B6B70', page='EDEDF2', panel='EDFFFFFF',
                       inp='A6FFFFFF', nav='8CFFFFFF', line='CCFFFFFF'),
    'glassDark':  dict(text='F5F5F7', mut='9A9AA3', page='000000', panel='1C1C1E',
                       inp='0FFFFFFF', nav='000000', line='21FFFFFF'),
}
SEM = {'inc': '22C55E', 'exp': 'EF4444', 'loan': '8B5CF6', 'rep': '06B6D4',
       'expText_light': 'CC2A1E', 'incText_light': '0F7A34',
       'expText_dark': 'F87171', 'incText_dark': '4ADE80'}


def parse_hex(h):
    """'F0FFFFFF' (AARRGGBB) or 'FFFFFF' -> (r,g,b,a)"""
    h = h.upper()
    if len(h) == 8:
        a = int(h[:2], 16) / 255.0
        h = h[2:]
    else:
        a = 1.0
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def over(fg, bg):
    r, g, b, a = fg
    br, bg_, bb, _ = bg
    return (r * a + br * (1 - a), g * a + bg_ * (1 - a), b * a + bb * (1 - a), 1.0)


def lum(c):
    def f(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * f(c[0]) + 0.7152 * f(c[1]) + 0.0722 * f(c[2])


def ratio(fg, bg):
    a, b = lum(fg), lum(bg)
    hi, lo = max(a, b), min(a, b)
    return (hi + 0.05) / (lo + 0.05)


def acc():
    s = open(os.path.join(PROJ, 'lib/core/theme/palette.dart'), encoding='utf-8').read()
    blk = s[s.index('const Map<String, List<String>> kAccents'):]
    blk = blk[:blk.index('};')]
    out = {}
    for m in re.finditer(r"'([a-z0-9]+)': \['#([0-9A-Fa-f]{6})', '#([0-9A-Fa-f]{6})'\]", blk):
        out[m.group(1)] = (m.group(2), m.group(3))
    return out


def main():
    rows = []
    for pname, p in PAL.items():
        for tok in ('text', 'mut'):
            fg = parse_hex(p[tok])
            for bgname in ('page', 'panel', 'inp', 'nav'):
                bg = over(parse_hex(p[bgname]), (255, 255, 255, 1) if 'light' in pname.lower() else (0, 0, 0, 1))
                r = ratio(over(fg, bg), bg)
                rows.append((pname, tok, bgname, p[tok], p[bgname], round(r, 2)))

    # accents + semantic colours as text/icon colours on panel and page
    for name, pair in sorted(acc().items()):
        for i, h in enumerate(pair):
            for pname in ('light', 'dark'):
                p = PAL[pname]
                for bgname in ('panel', 'page'):
                    bg = over(parse_hex(p[bgname]), (255, 255, 255, 1))
                    r = ratio(parse_hex(h), bg)
                    rows.append((pname, 'acc:%s[%d]' % (name, i), bgname, h, p[bgname], round(r, 2)))
    for name, h in SEM.items():
        pname = 'light' if 'light' in name or name in ('inc', 'exp', 'loan', 'rep') else 'dark'
        for pn in (('light',) if pname == 'light' else ('dark',)):
            p = PAL[pn]
            for bgname in ('panel', 'page'):
                bg = over(parse_hex(p[bgname]), (255, 255, 255, 1))
                r = ratio(parse_hex(h), bg)
                rows.append((pn, 'sem:%s' % name, bgname, h, p[bgname], round(r, 2)))

    json.dump(rows, open('/tmp/contrast.json', 'w'))
    print('rows', len(rows))
    bad = [r for r in rows if r[1] in ('text', 'mut') and r[5] < 4.5]
    print('token pairs under 4.5:1:', bad)
    for r in rows:
        if r[1] in ('text', 'mut'):
            print(r)


if __name__ == '__main__':
    main()
