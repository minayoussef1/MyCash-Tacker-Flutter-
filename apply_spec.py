# -*- coding: utf-8 -*-
"""Apply SPEC[key] to a *pristine* copy of the two source files and write them
into the tree. Prints the values it actually wrote, read back out of the
patched text, so the caption and the drawing provably come from one place."""
import os, re, shutil, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sheet_spec import SPEC, fmt

PROJ = os.path.dirname(os.path.abspath(__file__))
PRISTINE = os.path.join(PROJ, '.sheet_src')
MENU = 'lib/ui/stack_menu.dart'
LIST = 'lib/ui/ios_list.dart'


def ensure_pristine():
    os.makedirs(PRISTINE, exist_ok=True)
    for rel in (MENU, LIST):
        dst = os.path.join(PRISTINE, rel.replace('/', '__'))
        if not os.path.exists(dst):
            shutil.copy2(os.path.join(PROJ, rel), dst)


def pristine(rel):
    return open(os.path.join(PRISTINE, rel.replace('/', '__')), encoding='utf-8').read()


def apply(key):
    s = SPEC[key]
    menu = pristine(MENU)
    lst = pristine(LIST)

    # 1) grabber top gap
    n = menu.count('fromLTRB(0, Sp.x8, 0, Sp.x14)')
    assert n == 2, 'gap sites: %d' % n
    menu = menu.replace('fromLTRB(0, Sp.x8, 0, Sp.x14)',
                        'fromLTRB(0, %s, 0, Sp.x14)' % fmt(s['gap']))

    # 2) grabber box: width / height / alpha / radius (two identical blocks)
    pat = re.compile(
        r'width: 36,(\s*)height: 5,(\s*)decoration: BoxDecoration\((\s*)'
        r'color: p\.mut\.withValues\(alpha: \.35\),(\s*)'
        r'borderRadius: BorderRadius\.circular\(3\),')
    menu, cnt = pat.subn(
        lambda m: ('width: %s,%sheight: %s,%sdecoration: BoxDecoration(%s'
                   'color: p.mut.withValues(alpha: .%s),%s'
                   'borderRadius: BorderRadius.circular(%s),'
                   % (fmt(s['w']), m.group(1), fmt(s['h']), m.group(2),
                      m.group(3), ('%g' % (s['op'] / 100.0)).replace('0.', ''),
                      m.group(4), fmt(s['gr']))),
        menu)
    assert cnt == 2, 'grabber sites: %d' % cnt

    # 3) sheet surface radius
    n = lst.count('this.radius = 28,')
    assert n == 1, 'radius sites: %d' % n
    lst = lst.replace('this.radius = 28,', 'this.radius = %s,' % fmt(s['radius']))

    open(os.path.join(PROJ, MENU), 'w', encoding='utf-8').write(menu)
    open(os.path.join(PROJ, LIST), 'w', encoding='utf-8').write(lst)

    # read back what is now in the tree
    got = read_back()
    ok = (got['radius'] == fmt(s['radius']) and got['gap'] == fmt(s['gap']) and
          got['w'] == fmt(s['w']) and got['h'] == fmt(s['h']) and
          got['gr'] == fmt(s['gr']) and got['op'] == str(s['op']))
    print('spec  ', {k: fmt(s[k]) for k in ('radius', 'gap', 'w', 'h', 'gr', 'op')})
    print('in tree', got)
    print('MATCH' if ok else 'MISMATCH')
    return ok


def read_back():
    menu = open(os.path.join(PROJ, MENU), encoding='utf-8').read()
    lst = open(os.path.join(PROJ, LIST), encoding='utf-8').read()
    gap = re.search(r'fromLTRB\(0, ([0-9.]+), 0, Sp\.x14\)', menu).group(1)
    m = re.search(r'width: ([0-9.]+),\s*height: ([0-9.]+),\s*decoration: BoxDecoration\('
                  r'\s*color: p\.mut\.withValues\(alpha: \.([0-9.]+)\),\s*'
                  r'borderRadius: BorderRadius\.circular\(([0-9.]+)\),', menu)
    radius = re.search(r'this\.radius = ([0-9.]+), this\.grouped', lst).group(1)
    return {'radius': radius, 'gap': gap, 'w': m.group(1), 'h': m.group(2),
            'gr': m.group(4), 'op': m.group(3)}


def restore():
    for rel in (MENU, LIST):
        shutil.copy2(os.path.join(PRISTINE, rel.replace('/', '__')), os.path.join(PROJ, rel))
    print('restored', read_back())


if __name__ == '__main__':
    if sys.argv[1] == 'restore':
        restore()
    else:
        ensure_pristine()
        apply(sys.argv[1])
