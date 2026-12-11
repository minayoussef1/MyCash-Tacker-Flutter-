#!/usr/bin/env python3
"""تركيب قناة معلومات الجهاز (mycash/device).

بتستخدمها شاشة "الأخطاء الأخيرة": موديل الجهاز، نسخة أندرويد، ونسخة التطبيق
ورقم البيلد. مفيش أي صلاحية جديدة ومفيش أي شبكة.
"""
import glob
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
CHANNEL = 'mycash/device'

BLOCK = '''        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mycash/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "info" -> result.success(DevBridge.info(this))
                    else -> result.notImplemented()
                }
            }
'''

# (282) كل اسم بيستخدمه البلوك جوه MainActivity، والأسماء الكاملة اللي محتاجة import
ACTIVITY_IMPORTS = [
    'io.flutter.embedding.engine.FlutterEngine',
    'io.flutter.plugin.common.MethodChannel',
]


def ensure_imports(t, names):
    """كل اسم في القايمة لازم يبقى متعمله import قبل الكلاس، من غير تكرار.

    (282) الفشل اللي حصل: الأ installer بتاع الرسائل كان بيضيف الـimports بتاعته
    كلها جوه شرط "لو FlutterEngine مش موجود". جسر الإشعارات بيشتغل قبله وبيضيف
    FlutterEngine، فالشرط بيبقى غلط والـimports كلها بتتخطى — بما فيها
    android.Manifest — والبلوك بيفضل بيستخدم Manifest من غير import.
    دلوقتي كل import بيتحقق لوحده، وكل بلوك بيضمن احتياجاته.
    """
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
    """بيتأكد إن اللي اتكتب فعلًا فيه الـimports اللي البلوك محتاجها."""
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


def copy_source(out_dir, pkg):
    src = os.path.join(HERE, 'DevBridge.kt')
    if not os.path.exists(src):
        print('WARN: missing DevBridge.kt')
        return
    body = open(src, encoding='utf-8').read().replace('__PKG__', pkg)
    dst = os.path.join(out_dir, 'DevBridge.kt')
    open(dst, 'w', encoding='utf-8').write(body)
    print('wrote', dst)


def patch_activity(path):
    t = open(path, encoding='utf-8').read()
    # (279) flutter create بيطلّع الكلاس من غير أقواس
    mm0 = re.search(r'class\s+MainActivity\s*(?::|extends)\s*[\w.]+\s*\(\s*\)', t)
    if mm0:
        rest = t[mm0.end():].lstrip()
        if not rest.startswith('{'):
            t = t[:mm0.end()] + ' {\n}\n' + t[mm0.end():]
    if CHANNEL in t:
        print('activity: device channel already registered')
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
        print('activity: device channel attached to existing configureFlutterEngine')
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
                print('WARN: could not patch MainActivity, device info disabled')
                return
            t = t[:i] + '\n' + body + t[i:]
            print('activity: configureFlutterEngine appended (fallback)')
    check_imports(t, ACTIVITY_IMPORTS)
    open(path, 'w', encoding='utf-8').write(t)


def main():
    act = find_activity()
    if not act:
        print('WARN: MainActivity not found, device info disabled')
        return
    pkg = package_of(open(act, encoding='utf-8').read())
    print('activity', act, '| package', pkg)
    copy_source(os.path.dirname(act), pkg)
    patch_activity(act)


if __name__ == '__main__':
    main()
