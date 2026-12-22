#!/usr/bin/env python3
"""تركيب جسر الرسائل الأصلية (SMS) على مشروع أندرويد مولّد بـ flutter create.

بيشتغل بعد خطوة "Generate android folder":
- بيضيف صلاحيات READ_SMS/RECEIVE_SMS والمستقبِل في AndroidManifest.xml
- بينسخ SmsBridge.kt و SmsReceiver.kt جوه باكدج التطبيق
- بيوصّل MethodChannel("mycash/bank_sms") في MainActivity

لو أي خطوة مش لاقية مكانها بيطبع تحذير ويكمّل، عشان البناء ما يقفش:
التطبيق بيشتغل عادي من غير قراءة الرسائل في الحالة دي.
"""
import glob
import os
import re
import shutil

HERE = os.path.dirname(os.path.abspath(__file__))
MANIFEST = 'android/app/src/main/AndroidManifest.xml'

SMS_BLOCK = '''        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mycash/bank_sms")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "available" -> result.success(SmsBridge.canRead(this))
                    "request" -> {
                        if (android.os.Build.VERSION.SDK_INT >= 23) {
                            requestPermissions(
                                arrayOf(android.Manifest.permission.READ_SMS, android.Manifest.permission.RECEIVE_SMS),
                                4711
                            )
                        }
                        result.success(true)
                    }
                    // (527) مسح أول تشغيل: بسقف، وبموافقة المستخدم.
                    "scan" -> {
                        val senders: List<String> = call.argument("senders") ?: emptyList()
                        val days: Int = call.argument("days") ?: 365
                        val max: Int = call.argument("max") ?: 1500
                        val per: Int = call.argument("perSender") ?: 200
                        result.success(SmsBridge.scan(this, senders, days, max, per))
                    }
                    "drain" -> {
                        val senders: List<String> = call.argument("senders") ?: emptyList()
                        result.success(SmsBridge.drain(this, senders))
                    }
                    else -> result.notImplemented()
                }
            }
'''

# (282) البلوك بيستخدم android.Manifest بالاسم الكامل، فمش محتاج import خالص —
# وده مقصود عشان نفس نوع الفشل ما يتكررش لو الـimports اتخطتت.
ACTIVITY_IMPORTS = [
    'io.flutter.embedding.engine.FlutterEngine',
    'io.flutter.plugin.common.MethodChannel',
]

SMS_PERMS = (
    '<uses-permission android:name="android.permission.READ_SMS"/>'
    '<uses-permission android:name="android.permission.RECEIVE_SMS"/>'
)

SMS_RECEIVER = (
    '<receiver android:exported="true" android:name=".SmsReceiver" '
    'android:permission="android.permission.BROADCAST_SMS">'
    '<intent-filter android:priority="999">'
    '<action android:name="android.provider.Telephony.SMS_RECEIVED"/>'
    '</intent-filter></receiver>'
)


def patch_manifest():
    if not os.path.exists(MANIFEST):
        print('WARN: manifest not found, sms permissions skipped')
        return
    s = open(MANIFEST, encoding='utf-8').read()
    if 'READ_SMS' not in s:
        s = s.replace('<application', SMS_PERMS + '<application', 1)
        print('manifest: sms permissions added')
    if 'SmsReceiver' not in s:
        s = re.sub(r'(<application\b[^>]*>)', lambda m: m.group(1) + SMS_RECEIVER, s, count=1)
        print('manifest: sms receiver added')
    open(MANIFEST, 'w', encoding='utf-8').write(s)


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


def copy_sources(pkg, out_dir):
    for name in ('SmsBridge.kt', 'SmsReceiver.kt'):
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
    t = t.replace('FlutterActivity', 'FlutterFragmentActivity')
    # (279) flutter create بيطلّع الكلاس من غير أقواس: class MainActivity : FlutterActivity()
    # لازم نضيف القوسين الأول، وإلا مفيش مكان نضيف فيه الكود.
    mm0 = re.search(r'class\s+MainActivity\s*(?::|extends)\s*[\w.]+\s*\(\s*\)', t)
    if mm0:
        rest = t[mm0.end():].lstrip()
        if not rest.startswith('{'):
            t = t[:mm0.end()] + ' {\n}\n' + t[mm0.end():]


    if 'mycash/bank_sms' in t:
        print('activity: channel already registered')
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
        t = t[:at] + '\n' + SMS_BLOCK + t[at:]
        print('activity: sms channel attached to existing configureFlutterEngine')
    else:
        body = ('    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {\n'
                '        super.configureFlutterEngine(flutterEngine)\n' + SMS_BLOCK + '    }\n')
        mm = re.search(r'class\s+MainActivity\s*(?::|extends)\s*\w+\s*\(\s*\)\s*\{', t)
        if mm:
            t = t[:mm.end()] + '\n' + body + t[mm.end():]
            print('activity: configureFlutterEngine added')
        else:
            i = t.rstrip().rfind('}')
            if i < 0:
                print('WARN: could not patch MainActivity, native sms disabled')
                return
            t = t[:i] + '\n' + body + t[i:]
            print('activity: configureFlutterEngine appended (fallback)')
    check_imports(t, ACTIVITY_IMPORTS)
    open(path, 'w', encoding='utf-8').write(t)


def light_splash():
    """(197) خلفية شاشة الفتح فاتحة بنفس خلفية الأيقونة بدل الأزرق.

    بيشتغل بعد خطوة Brand assets في الـ workflow، فبيعدّل نتيجتها:
    - splash_bg و ic_launcher_background بقوا #EDEEF3 (أندرويد 12 وأحدث)
    - launch_background.xml تدرّج فاتح #FAFAFD إلى #D4D6DF مع اللوجو في النص (أقدم من 12)
    أي مشكلة بيطبع تحذير ويكمّل، والبناء ما بيقفش.
    """
    if os.environ.get('MYCASH_LIGHT_SPLASH', '0') != '1':
        print('light splash: skipped (MYCASH_LIGHT_SPLASH != 1)')
        return
    try:
        R = 'android/app/src/main/res'
        cp = R + '/values/colors.xml'
        if os.path.exists(cp):
            t = open(cp, encoding='utf-8').read()
            for name in ('splash_bg', 'ic_launcher_background'):
                t = re.sub(r'(<color name="%s">)[^<]*(</color>)' % name, r'\g<1>#EDEEF3\g<2>', t)
            open(cp, 'w', encoding='utf-8').write(t)
            print('light splash: colors set')
        launch = (
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <item>\n'
            '        <shape android:shape="rectangle">\n'
            '            <gradient android:startColor="#FAFAFD" android:endColor="#D4D6DF" android:angle="270"/>\n'
            '        </shape>\n'
            '    </item>\n'
            '    <item>\n'
            '        <bitmap android:gravity="center" android:src="@drawable/splash_logo"/>\n'
            '    </item>\n'
            '</layer-list>\n')
        if os.path.exists(R + '/drawable-xxhdpi/splash_logo.png'):
            for q in (R + '/drawable/launch_background.xml', R + '/drawable-v21/launch_background.xml'):
                os.makedirs(os.path.dirname(q), exist_ok=True)
                open(q, 'w', encoding='utf-8').write(launch)
            print('light splash: launch background written')
        else:
            print('WARN: splash_logo missing, light splash skipped')
    except Exception as e:
        print('WARN: light splash failed:', e)



def main():
    light_splash()
    patch_manifest()
    act = find_activity()
    if not act:
        print('WARN: MainActivity not found, native sms disabled')
        return
    t = open(act, encoding='utf-8').read()
    pkg = package_of(t)
    print('package', pkg, '| activity', act)
    copy_sources(pkg, os.path.dirname(act))
    patch_activity(act)


if __name__ == '__main__':
    main()
