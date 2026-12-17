# -*- coding: utf-8 -*-
"""Single source of truth for the sheet mock: the numbers below drive BOTH the
patched Flutter source that gets rendered AND the caption text printed on the
composite image. Nothing is typed twice."""

SPEC = {
    'b': {
        'key': 'b',
        'label': 'قبل',
        'radius': 28.0,   # GlassSheetSurface.radius
        'gap': 8.0,       # grabber top gap (Sp.x8)
        'w': 36.0,        # grabber width
        'h': 5.0,         # grabber height
        'gr': 3.0,        # grabber corner radius
        'op': 35,         # grabber opacity %
    },
    'a': {
        'key': 'a',
        'label': 'بعد',
        'radius': 10.0,
        'gap': 5.0,
        'w': 36.0,
        'h': 5.0,
        'gr': 2.5,
        'op': 26,
    },
}


def fmt(v):
    """12.0 -> '12', 2.5 -> '2.5'"""
    return ('%g' % v)


def caption(s):
    return (u'المقبض ' + fmt(s['w']) + u'×' + fmt(s['h']) +
            u' · من الحد ' + fmt(s['gap']) + u'pt' +
            u' · نصف قطر ' + fmt(s['gr']) +
            u' · ' + fmt(s['op']) + u'%')


def title(s):
    return u'%s — زاوية الشيت %s' % (s['label'], fmt(s['radius']))


def patch_py():
    """Return (old, new) list of exact string edits for the app source."""
    return None


def iso(t):
    """Wrap a number run so bidi cannot reorder it inside an Arabic line."""
    return u'<span class="n" dir="ltr">%s</span>' % t


def caption_html(s):
    return (u'المقبض ' + iso(fmt(s['w']) + u'×' + fmt(s['h'])) +
            u' · من الحد ' + iso(fmt(s['gap']) + u'pt') +
            u' · نصف قطر ' + iso(fmt(s['gr'])) +
            u' · ' + iso(fmt(s['op']) + u'%'))


def title_html(s):
    return u'%s — زاوية الشيت %s' % (s['label'], iso(fmt(s['radius'])))
