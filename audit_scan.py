# -*- coding: utf-8 -*-
"""Scan the tree for faint text/icon colours: alpha'd tokens, hardcoded greys,
and icon colours that differ from the text next to them."""
import os, re, json, collections

PROJ = '/tmp/work/proj'
LIB = os.path.join(PROJ, 'lib')

TOKENS = {
    'p.text': '000000', 'p.mut': '6B6B70',
    'Colors.black': '000000', 'Colors.white': 'FFFFFF',
}
GREYS = ['8E8E93', '999999', '9A9AA3', 'A1A1A6', 'B0B0B5', 'C7C7CC', '6B6B70',
         '3C3C43', '666666', '888888', 'AAAAAA', '99999']

ALPHA = re.compile(r'([A-Za-z0-9_\.\[\]]+?)\s*\.\s*with(?:Values\(\s*alpha:\s*([0-9.]+)|Opacity\(\s*([0-9.]+))')


def files():
    for root, dirs, names in os.walk(LIB):
        for n in names:
            if n.endswith('.dart'):
                yield os.path.join(root, n)


def ctx_icon(lines, i):
    for j in range(i, max(-1, i - 3), -1):
        if 'Icon(' in lines[j] or 'Icon (' in lines[j]:
            return True
        if 'Text(' in lines[j] or 'TextStyle' in lines[j]:
            return False
    return False


def main():
    alpha_hits = []
    grey_hits = []
    icon_colors = collections.Counter()
    for path in files():
        rel = os.path.relpath(path, PROJ)
        lines = open(path, encoding='utf-8').read().split('\n')
        for i, line in enumerate(lines):
            if line.strip().startswith('//'):
                continue
            for m in ALPHA.finditer(line):
                base = m.group(1).strip()
                a = m.group(2) or m.group(3)
                alpha_hits.append(dict(file=rel, line=i + 1, base=base, alpha=float(a),
                                       icon=ctx_icon(lines, i), text=line.strip()[:120]))
            for g in GREYS:
                if 'Color(0xFF%s)' % g in line or '0xFF%s' % g in line:
                    grey_hits.append(dict(file=rel, line=i + 1, hex=g,
                                          icon=ctx_icon(lines, i), text=line.strip()[:120]))
            for m in re.finditer(r'Icon\([^)]*?color:\s*([A-Za-z0-9_\.\[\]]+)', line):
                icon_colors[m.group(1)] += 1

    json.dump(dict(alpha=alpha_hits, grey=grey_hits, icons=icon_colors.most_common()),
              open('/tmp/scan.json', 'w'))

    print('alpha uses:', len(alpha_hits), ' icon-context:', sum(1 for h in alpha_hits if h['icon']))
    by_base = collections.Counter((h['base'], h['alpha'], h['icon']) for h in alpha_hits)
    for k, v in by_base.most_common(20):
        print('  %-22s alpha=%-5s icon=%-5s  %d' % (k[0], k[1], k[2], v))
    print('grey hits:', len(grey_hits))
    for k, v in collections.Counter(h['hex'] for h in grey_hits).most_common():
        print('  #%s  %d' % (k, v))
    print('icon colours:')
    for k, v in icon_colors.most_common(12):
        print('  %-24s %d' % (k, v))


if __name__ == '__main__':
    main()
