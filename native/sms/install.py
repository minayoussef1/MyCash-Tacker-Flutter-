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

ACTIVITY_BODY = '''    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mycash/bank_sms")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "available" -> result.success(SmsBridge.canRead(this))
                    "request" -> {
                        if (android.os.Build.VERSION.SDK_INT >= 23) {
                            requestPermissions(
                                arrayOf(Manifest.permission.READ_SMS, Manifest.permission.RECEIVE_SMS),
                                4711
                            )
                        }
                        result.success(true)
                    }
                    "drain" -> {
                        val senders: List<String> = call.argument("senders") ?: emptyList()
                        result.success(SmsBridge.drain(this, senders))
                    }
                    else -> result.notImplemented()
                }
            }
    }
'''

ACTIVITY_IMPORTS = (
    'import io.flutter.embedding.engine.FlutterEngine\n'
    'import io.flutter.plugin.common.MethodChannel\n'
    'import android.Manifest\n'
)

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
    if 'mycash/bank_sms' in t:
        print('activity: channel already registered')
        open(path, 'w', encoding='utf-8').write(t)
        return
    if 'import io.flutter.embedding.engine.FlutterEngine' not in t:
        anchor = 'import io.flutter.embedding.android.FlutterFragmentActivity'
        if anchor in t:
            t = t.replace(anchor, anchor + '\n' + ACTIVITY_IMPORTS.rstrip('\n'), 1)
        else:
            t = re.sub(r'(^package[^\n]*\n)', r'\1\n' + ACTIVITY_IMPORTS,
                       t, count=1, flags=re.M)
    m = re.search(r'class\s+MainActivity\s*(?::|extends)\s*FlutterFragmentActivity\s*\(\s*\)\s*\{', t)
    if m:
        t = t[:m.end()] + '\n' + ACTIVITY_BODY + t[m.end():]
        print('activity: channel registered')
    else:
        i = t.rstrip().rfind('}')
        if i < 0:
            print('WARN: could not patch MainActivity, native sms disabled')
            return
        t = t[:i] + '\n' + ACTIVITY_BODY + t[i:]
        print('activity: channel appended (fallback)')
    open(path, 'w', encoding='utf-8').write(t)


def light_splash():
    """(197) خلفية شاشة الفتح فاتحة بنفس خلفية الأيقونة بدل الأزرق.

    بيشتغل بعد خطوة Brand assets في الـ workflow، فبيعدّل نتيجتها:
    - splash_bg و ic_launcher_background بقوا #EDEEF3 (أندرويد 12 وأحدث)
    - launch_background.xml تدرّج فاتح #FAFAFD إلى #D4D6DF مع اللوجو في النص (أقدم من 12)
    أي مشكلة بيطبع تحذير ويكمّل، والبناء ما بيقفش.
    """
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
