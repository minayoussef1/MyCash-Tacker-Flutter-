#!/usr/bin/env python3
"""تركيب حفظ الإيصال في الجاليري (MediaStore).

زي باقي سكربتات native/: بيتشغّل بعد خطوة "Generate android folder" وبيعمل
حاجتين:
- بينسخ GalleryBridge.kt جوه باكدج التطبيق
- بيوصّل قناة "mycash/gallery" في MainActivity جوه configureFlutterEngine

مفيش أي صلاحية في الـmanifest: أندرويد ١٠+ بيكتب في MediaStore من غير
WRITE_EXTERNAL_STORAGE، والإصدارات الأقل بتكتب على المسار القديم.

مهم: السكربت مش بيتشغّل في بيئة التطوير هنا — مجلد android/ بيتولد في CI بس.
"""
import glob
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
CHANNEL = 'mycash/gallery'

BLOCK = '''        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mycash/gallery")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "save" -> {
                        val path = call.argument<String>("path") ?: ""
                        result.success(GalleryBridge.save(this, path))
                    }
                    else -> result.notImplemented()
                }
            }
'''

ACTIVITY_IMPORTS = [
    'io.flutter.embedding.engine.FlutterEngine',
    'io.flutter.plugin.common.MethodChannel',
]


def ensure_imports(t, names):
    for n in names:
        if re.search(r'^\s*import\s+' + re.escape(n) + r'\s*$', t, re.M):
            continue
        line = 'import ' + n + '\n'
        m = re.search(r'^import [^\n]*\n', t, re.M)
        if m:
            t = t[:m.start()] + line + t[m.start():]
        else:
            t = re.sub(r'(^package[^\n]*\n)', lambda mm: mm.group(1) + '\n' + line,
                       t, count=1, flags=re.M)
        print('activity: import added ->', n)
    return t


def check_imports(t, names):
    bad = [n for n in names
           if not re.search(r'^\s*import\s+' + re.escape(n) + r'\s*$', t, re.M)]
    for n in bad:
        print('ERROR: MainActivity is missing import', n)
    if not bad:
        print('activity: imports ok ->', ', '.join(names))
    return not bad


def find_activity():
    for pat in ('android/app/src/main/kotlin/**/MainActivity.kt',
                'android/app/src/main/java/**/MainActivity.kt'):
        hits = glob.glob(pat, recursive=True)
        if hits:
            return hits[0]
    return None


def package_of(text):
    m = re.search(r'^\s*package\s+([\w.]+)', text, re.M)
    return m.group(1) if m else 'com.mycash.app'


def copy_sources(out_dir, pkg):
    src = os.path.join(HERE, 'GalleryBridge.kt')
    if not os.path.exists(src):
        print('WARN: missing GalleryBridge.kt')
        return
    body = open(src, encoding='utf-8').read().replace('__PKG__', pkg)
    dst = os.path.join(out_dir, 'GalleryBridge.kt')
    open(dst, 'w', encoding='utf-8').write(body)
    print('wrote', dst)


def patch_activity(path):
    t = open(path, encoding='utf-8').read()
    mm0 = re.search(r'class\s+MainActivity\s*(?::|extends)\s*[\w.]+\s*\(\s*\)', t)
    if mm0:
        rest = t[mm0.end():].lstrip()
        if not rest.startswith('{'):
            t = t[:mm0.end()] + ' {\n}\n' + t[mm0.end():]

    if CHANNEL in t:
        print('activity: gallery channel already registered')
        t = ensure_imports(t, ACTIVITY_IMPORTS)
        check_imports(t, ACTIVITY_IMPORTS)
        open(path, 'w', encoding='utf-8').write(t)
        return

    t = ensure_imports(t, ACTIVITY_IMPORTS)
    m = re.search(
        r'configureFlutterEngine\s*\(\s*flutterEngine\s*:\s*[\w.]*FlutterEngine\s*\)[^{]*\{', t)
    if m:
        sup = re.search(r'super\.configureFlutterEngine\([^)]*\)', t[m.end():])
        at = m.end() + (sup.end() if sup else 0)
        t = t[:at] + '\n' + BLOCK + t[at:]
        print('activity: gallery channel attached to existing configureFlutterEngine')
    else:
        body = ('    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {\n'
                '        super.configureFlutterEngine(flutterEngine)\n' + BLOCK + '    }\n')
        mm = re.search(r'class\s+MainActivity\s*(?::|extends)\s*\w+\s*\(\s*\)\s*\{', t)
        if mm:
            t = t[:mm.end()] + '\n' + body + t[mm.end():]
            print('activity: configureFlutterEngine added')
        else:
            i = t.rstrip().rfind('}')
            if i < 0:
                print('WARN: could not patch MainActivity, gallery save disabled')
                return
            t = t[:i] + '\n' + body + t[i:]
            print('activity: configureFlutterEngine appended (fallback)')
    check_imports(t, ACTIVITY_IMPORTS)
    open(path, 'w', encoding='utf-8').write(t)


def main():
    act = find_activity()
    if not act:
        print('WARN: MainActivity not found, gallery save disabled')
        return
    pkg = package_of(open(act, encoding='utf-8').read())
    print('activity', act, '| package', pkg)
    copy_sources(os.path.dirname(act), pkg)
    patch_activity(act)


if __name__ == '__main__':
    main()
