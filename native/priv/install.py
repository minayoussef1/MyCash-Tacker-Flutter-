#!/usr/bin/env python3
"""مفتاح منع لقطات الشاشة (FLAG_SECURE) على مشروع أندرويد مولّد بـ flutter create.

(269) كان هنا: setFlags(FLAG_SECURE) ثابت جوه onCreate، فأي لقطة شاشة كانت
بتطلع سودا ومفيش طريقة تقفله من التطبيق.

(337) المفتاح بقى في إيد المستخدم: البلوك اللي بيتحط دلوقتي هو قناة
`mycash/priv` جوه configureFlutterEngine، والتطبيق بيقول شغّل أو اقفل:

    mycash/priv  "secure" (bool)  ->  setFlags / clearFlags

الافتراضي مقفول: لو التطبيق مبعتش حاجة، النافذة عادية والتصوير شغال. والمفتاح
في الإعدادات (منع لقطات الشاشة) هو اللي بيبعته.

السكربت كمان بيشيل البلوك القديم لو المشروع كان متظبّط بـ 269، عشان إعادة
تشغيله على مشروع قديم تفكّ القفل فعلًا بدل ما تسبه.
"""
import glob
import os
import re

CHANNEL = 'mycash/priv'

BLOCK = '''        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mycash/priv")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "secure" -> {
                        val on = call.arguments as? Boolean ?: false
                        if (on) {
                            window.setFlags(
                                android.view.WindowManager.LayoutParams.FLAG_SECURE,
                                android.view.WindowManager.LayoutParams.FLAG_SECURE
                            )
                        } else {
                            window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(on)
                    }
                    else -> result.notImplemented()
                }
            }
'''

ACTIVITY_IMPORTS = [
    'io.flutter.embedding.engine.FlutterEngine',
    'io.flutter.plugin.common.MethodChannel',
]

# (269) البلوك القديم: تعليق (269) وبعده setFlags على أكتر من سطر.
OLD_269 = re.compile(
    r'\n[ \t]*//[^\n]*\(269\)[^\n]*\n'
    r'[ \t]*window\.setFlags\(\s*\n'
    r'[ \t]*android\.view\.WindowManager\.LayoutParams\.FLAG_SECURE,\s*\n'
    r'[ \t]*android\.view\.WindowManager\.LayoutParams\.FLAG_SECURE\s*\n'
    r'[ \t]*\)'
)

# نفس البلوك لو اتكتب على سطر واحد. التعليق (269) شرط هنا كمان: البلوك الجديد
# فيه setFlags برضه، ولو شيلناه بالغلط القناة بتفضل بترد من غير ما تقفل حاجة.
OLD_269_ONE = re.compile(
    r'\n[ \t]*//[^\n]*\(269\)[^\n]*\n[ \t]*'
    r'window\.setFlags\(\s*android\.view\.WindowManager\.LayoutParams\.FLAG_SECURE\s*,'
    r'\s*android\.view\.WindowManager\.LayoutParams\.FLAG_SECURE\s*\)'
)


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


def strip_old_secure(t):
    """(337) بيشيل القفل الثابت بتاع 269 لو موجود."""
    before = t
    t = OLD_269.sub('', t)
    t = OLD_269_ONE.sub('', t)
    if t != before:
        print('activity: removed the fixed FLAG_SECURE block from 269')
    # onCreate فضلت فاضية (super بس)؟ بنشيلها كلها.
    for m in list(re.finditer(
            r'\n[ \t]*override\s+fun\s+onCreate\s*\([^)]*\)\s*\{([^{}]*)\}', t)):
        body = m.group(1).strip()
        if re.fullmatch(r'super\.onCreate\(\s*\w*\s*\)', body):
            t = t[:m.start()] + t[m.end():]
            print('activity: dropped the empty onCreate override')
            break
    return t


def find_activity():
    for pat in ('android/app/src/main/kotlin/**/MainActivity.kt',
                'android/app/src/main/java/**/MainActivity.kt'):
        hits = glob.glob(pat, recursive=True)
        if hits:
            return hits[0]
    return None


def patch_activity(path):
    t = open(path, encoding='utf-8').read()
    # (279) flutter create بيطلّع الكلاس من غير أقواس
    mm0 = re.search(r'class\s+MainActivity\s*(?::|extends)\s*[\w.]+\s*\(\s*\)', t)
    if mm0:
        rest = t[mm0.end():].lstrip()
        if not rest.startswith('{'):
            t = t[:mm0.end()] + ' {\n}\n' + t[mm0.end():]

    # (269) كانت بتحوّل الـActivity لـFragmentActivity، وباقي الجسور بتعمل كده
    # كمان؛ بنسيبها زي ما هي عشان ما نغيّرش سلوك المشروع اللي priv بس متظبّط عليه.
    if 'FlutterFragmentActivity' not in t:
        t = t.replace('FlutterActivity', 'FlutterFragmentActivity')

    t = strip_old_secure(t)

    if CHANNEL in t:
        print('activity: screenshot channel already registered')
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
        print('activity: screenshot channel attached to existing configureFlutterEngine')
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
                print('WARN: could not patch MainActivity, the screenshot switch is dead')
                return
            t = t[:i] + '\n' + body + t[i:]
            print('activity: configureFlutterEngine appended (fallback)')
    check_imports(t, ACTIVITY_IMPORTS)
    open(path, 'w', encoding='utf-8').write(t)


def main():
    act = find_activity()
    if not act:
        print('WARN: MainActivity not found, the screenshot switch will do nothing')
        return
    print('activity', act)
    patch_activity(act)


if __name__ == '__main__':
    main()
