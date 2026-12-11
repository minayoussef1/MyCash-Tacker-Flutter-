#!/usr/bin/env python3
"""فحص ساكن لملفات الكوتلن قبل البيلد: كل اسم نوع مستخدم لازم يكون متعمله import.

السبب: (282) البيلد فشل على `Unresolved reference 'Manifest'` بعد 6 دقايق،
والسبب كان import ناقص في MainActivity. الفحص ده بيلقط نفس الغلطة في ثانية،
قبل Gradle، وبيطبع اسم الملف والسطر والاسم الناقص.

بيت ignore: الكومنتات، النصوص، الأسماء المؤهلة بالكامل (android.Manifest)،
الأنواع المعلنة في نفس الباكدج، وأنواع kotlin/java.lang اللي بتتستورد تلقائيًا.
"""
import glob
import os
import re
import sys

DEFAULTS = {
    # kotlin.* / java.lang.* اللي بتتستورد لوحدها
    'Any', 'Array', 'ArrayList', 'Boolean', 'BooleanArray', 'Byte', 'ByteArray',
    'Char', 'CharArray', 'CharSequence', 'Cloneable', 'Comparable', 'Double',
    'DoubleArray', 'Enum', 'Exception', 'Float', 'FloatArray', 'Int', 'IntArray',
    'Iterable', 'Long', 'LongArray', 'Map', 'MutableList', 'MutableMap', 'MutableSet',
    'Nothing', 'Number', 'Pair', 'Regex', 'Sequence', 'Set', 'Short', 'ShortArray',
    'String', 'StringBuilder', 'Throwable', 'Triple', 'Unit', 'Void', 'System',
    'Math', 'Thread', 'Class', 'Object', 'Runnable', 'Character', 'Process',
    'Runtime', 'SecurityException', 'StrictMath', 'Package', 'Appendable',
    'AutoCloseable', 'Readable', 'Result', 'Error', 'RuntimeException',
    'IllegalArgumentException', 'IllegalStateException', 'IndexOutOfBoundsException',
    'NullPointerException', 'UnsupportedOperationException', 'ArithmeticException',
    'ClassCastException', 'NumberFormatException', 'AssertionError',
    'InterruptedException', 'NoSuchElementException', 'ConcurrentModificationException',
    'CloneNotSupportedException', 'Lazy', 'Suppress', 'Deprecated', 'Override',
    'JvmStatic', 'JvmField', 'JvmOverloads', 'Throws', 'Volatile', 'Synchronized',
    # مولّدة في نفس الباكدج
    'R', 'BuildConfig',
    # kotlin.collections / kotlin.text اللي بتتستورد لوحدها كمان
    'HashMap', 'HashSet', 'LinkedHashMap', 'LinkedHashSet', 'List', 'Set', 'Map',
    'MutableSet', 'ArrayList', 'ArrayDeque', 'Collection', 'Iterator',
    'StringBuilder', 'StringBuffer', 'CharSequence', 'Regex',
}

# أسماء ثوابت (UPPER_SNAKE) مش أنواع — بتتخطى
CONST = re.compile(r'^[A-Z][A-Z0-9_]*$')

DECL = re.compile(r'^\s*(?:@\w+\s+)*(?:public\s+|internal\s+|private\s+|abstract\s+|open\s+|final\s+|data\s+|sealed\s+|annotation\s+)*'
                  r'(class|interface|object|typealias|enum\s+class)\s+([A-Z]\w*)', re.M)
IMPORT = re.compile(r'^\s*import\s+([\w.]+)(?:\s+as\s+(\w+))?\s*;?\s*$', re.M)
REF = re.compile(r'(?<![\w.])([A-Z][A-Za-z0-9_]*)')


def strip_noise(src):
    """بيشيل الكومنتات والنصوص عشان ما يتلخبطش في أسماء جواها."""
    out = []
    i = 0
    n = len(src)
    while i < n:
        if src.startswith('"""', i):
            j = src.find('"""', i + 3)
            i = n if j < 0 else j + 3
            out.append(' ')
        elif src.startswith('//', i):
            j = src.find('\n', i)
            i = n if j < 0 else j
        elif src.startswith('/*', i):
            j = src.find('*/', i + 2)
            i = n if j < 0 else j + 2
            out.append(' ')
        elif src[i] == '"':
            i += 1
            while i < n and src[i] != '"':
                i += 2 if src[i] == '\\' else 1
            i += 1
            out.append(' ')
        elif src[i] == "'":
            i += 1
            while i < n and src[i] != "'":
                i += 2 if src[i] == '\\' else 1
            i += 1
            out.append(' ')
        else:
            out.append(src[i])
            i += 1
    return ''.join(out)


RREF = re.compile(r'(?<![\w.])R\.([a-z]+)\.([A-Za-z0-9_]+)')
RES_FILE = re.compile(r'<(?:[\w.]+:)?([a-z]+)\s+[^>]*name="([A-Za-z0-9_]+)"')
ID = re.compile(r'@\+?id/([A-Za-z0-9_]+)')


def res_index(root):
    """كل مورد موجود في res، عشان أي R.x.y مكتوب في الكوتلن يبقى موجود فعلًا."""
    idx = {}
    res = os.path.join(root, 'app/src/main/res')
    if not os.path.isdir(res):
        return idx
    for dirpath, _dirs, files in os.walk(res):
        kind_dir = os.path.basename(os.path.dirname(dirpath)) + '/' + os.path.basename(dirpath)
        folder = os.path.basename(dirpath)
        for f in files:
            path = os.path.join(dirpath, f)
            try:
                text = open(path, encoding='utf-8').read()
            except Exception:
                continue
            if f.endswith('.xml') and folder.startswith(('layout', 'drawable', 'xml', 'menu')):
                for m in ID.finditer(text):
                    idx.setdefault('id', set()).add(m.group(1))
            base = f.split('.')[0]
            if folder.startswith('layout'):
                idx.setdefault('layout', set()).add(base)
            elif folder.startswith('drawable'):
                idx.setdefault('drawable', set()).add(base)
            elif folder.startswith('xml'):
                idx.setdefault('xml', set()).add(base)
            elif folder.startswith('menu'):
                idx.setdefault('menu', set()).add(base)
            elif folder.startswith('values'):
                for m in RES_FILE.finditer(text):
                    kind, name = m.group(1), m.group(2)
                    if kind in ('style', 'string-array', 'integer-array', 'array', 'plurals', 'attr'):
                        kind = {'style': 'style', 'string-array': 'array',
                                'integer-array': 'array', 'array': 'array',
                                'plurals': 'plurals', 'attr': 'attr'}[kind]
                    idx.setdefault(kind, set()).add(name)
                for m in ID.finditer(text):
                    idx.setdefault('id', set()).add(m.group(1))
    return idx


def main(root='android'):
    files = []
    for pat in ('app/src/main/kotlin/**/*.kt', 'app/src/main/java/**/*.kt'):
        files += glob.glob(os.path.join(root, pat), recursive=True)
    if not files:
        print('kotlin-check: no .kt files found under', root)
        return 0
    clean = {}
    package_names = set()
    for f in files:
        src = open(f, encoding='utf-8').read()
        c = strip_noise(src)
        clean[f] = c
        package_names |= {m.group(2) for m in DECL.finditer(c)}
    known = DEFAULTS | package_names
    problems = 0
    for f in sorted(files):
        c = clean[f]
        imported = set()
        for m in IMPORT.finditer(c):
            imported.add(m.group(1).split('.')[-1])
            if m.group(2):
                imported.add(m.group(2))
        imported.add('*')
        seen = set()
        for m in REF.finditer(c):
            name = m.group(1)
            if name in known or name in imported or name in seen:
                continue
            if CONST.match(name):
                continue
            seen.add(name)
            line = c.count('\n', 0, m.start()) + 1
            print('MISSING IMPORT: %s:%d uses %s' % (f, line, name))
            problems += 1
    # R.x.y: كل مرجع لازم يبقى موجود في res (نفس نوع الفشل: اسم مش موجود)
    idx = res_index(root)
    for f in sorted(files):
        for m in RREF.finditer(clean[f]):
            kind, name = m.group(1), m.group(2)
            pool = idx.get(kind)
            if pool is None:
                print('MISSING RESOURCE TYPE: %s:%d uses R.%s.%s' %
                      (f, clean[f].count('\n', 0, m.start()) + 1, kind, name))
                problems += 1
            elif name not in pool:
                print('MISSING RESOURCE: %s:%d uses R.%s.%s' %
                      (f, clean[f].count('\n', 0, m.start()) + 1, kind, name))
                problems += 1

    if problems:
        print('kotlin-check: %d problem(s) — the build would fail on these' % problems)
        return 1
    print('kotlin-check: ok — every referenced type is imported or declared, and every R '
          'reference exists in res (%d files)' % len(files))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else 'android'))
