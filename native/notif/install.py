#!/usr/bin/env python3
"""تركيب خدمة الاستماع للإشعارات (NotificationListenerService).

بيشتغل بعد خطوة "Generate android folder" وبيعمل تلات حاجات:
- بينسخ NotifListener.kt و NotifBridge.kt جوه باكدج التطبيق
- بيضيف الـservice في AndroidManifest.xml
- بيوصّل قناة "mycash/bank_notif" في MainActivity، جوه configureFlutterEngine
  اللي موجودة بالفعل لو موجودة (مش بيمسح قناة تانية اتركبت قبله)

مفيش أي صلاحية في الـmanifest: الوصول للإشعارات بيتمنح من شاشة النظام
(ACTION_NOTIFICATION_LISTENER_SETTINGS) وخلاص. ولا QUERY_ALL_PACKAGES.
"""
import glob
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
MANIFEST = 'android/app/src/main/AndroidManifest.xml'
CHANNEL = 'mycash/bank_notif'

SERVICE_XML = (
    '<service android:name=".NotifListener" android:exported="true" '
    'android:label="MyCash" '
    'android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE">'
    '<intent-filter>'
    '<action android:name="android.service.notification.NotificationListenerService"/>'
    '</intent-filter></service>'
)

BLOCK = '''        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mycash/bank_notif")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "available" -> result.success(NotifBridge.enabled(this))
                    "request" -> {
                        NotifBridge.openSettings(this)
                        result.success(true)
                    }
                    // اختيار المستخدم بيتنقل للخدمة نفسها: هي اللي بتقرر
                    // تكتب نص ولا لأ، حتى والتطبيق مقفول.
                    "configure" -> {
                        val on = call.argument<Boolean>("on") ?: false
                        val picked = call.argument<List<String>>("picked")
                        NotifBridge.configure(this, on, picked)
                        result.success(true)
                    }
                    "clear" -> {
                        NotifBridge.clear(this)
                        result.success(true)
                    }
                    "seen" -> result.success(NotifBridge.seen(this))
                    "drain" -> result.success(NotifBridge.drain(this))
                    else -> result.notImplemented()
                }
            }
'''

# (282) كل اسم بيستخدمه البلوك جوه MainActivity، والأسماء الكاملة اللي محتاجة import
ACTIVITY_IMPORTS = [
    'io.flutter.embedding.engine.FlutterEngine',
    'io.flutter.plugin.common.MethodChannel',
]


def patch_manifest():
    if not os.path.exists(MANIFEST):
        print('WARN: manifest not found, notif service skipped')
        return
    s = open(MANIFEST, encoding='utf-8').read()
    if 'NotifListener' in s:
        print('manifest: notif service already there')
        return
    if '<application' not in s:
        print('WARN: no <application> tag, notif service skipped')
        return
    s = re.sub(r'(<application\b[^>]*>)', lambda m: m.group(1) + SERVICE_XML, s, count=1)
    open(MANIFEST, 'w', encoding='utf-8').write(s)
    print('manifest: notif service added')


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


def copy_sources(out_dir, pkg):
    for name in ('NotifListener.kt', 'NotifBridge.kt'):
        src = os.path.join(HERE, name)
        if not os.path.exists(src):
            print('WARN: missing source', name)
            continue
        body = open(src, encoding='utf-8').read().replace('__PKG__', pkg)
        dst = os.path.join(out_dir, name)
        open(dst, 'w', encoding='utf-8').write(body)
        print('wrote', dst)


def patch_activity(path):
    t = open(path, encoding='utf-8').read()
    # (279) flutter create بيطلّع الكلاس من غير أقواس: class MainActivity : FlutterActivity()
    # لازم نضيف القوسين الأول، وإلا مفيش مكان نضيف فيه الكود.
    mm0 = re.search(r'class\s+MainActivity\s*(?::|extends)\s*[\w.]+\s*\(\s*\)', t)
    if mm0:
        rest = t[mm0.end():].lstrip()
        if not rest.startswith('{'):
            t = t[:mm0.end()] + ' {\n}\n' + t[mm0.end():]

    if CHANNEL in t:
        print('activity: notif channel already registered')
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
        print('activity: notif channel attached to existing configureFlutterEngine')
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
                print('WARN: could not patch MainActivity, native notif disabled')
                return
            t = t[:i] + '\n' + body + t[i:]
            print('activity: configureFlutterEngine appended (fallback)')
    check_imports(t, ACTIVITY_IMPORTS)
    open(path, 'w', encoding='utf-8').write(t)


def main():
    patch_manifest()
    act = find_activity()
    if not act:
        print('WARN: MainActivity not found, native notif disabled')
        return
    pkg = package_of(open(act, encoding='utf-8').read())
    print('activity', act, '| package', pkg)
    copy_sources(os.path.dirname(act), pkg)
    patch_activity(act)


if __name__ == '__main__':
    main()
