#!/usr/bin/env python3
"""ويدجت الشاشة الرئيسية (270) على مشروع أندرويد مولّد بـ flutter create.

اللي بيعمله:
- بينسخ MyCashWidgetProvider.kt و WidgetBridge.kt جوه باكدج التطبيق
- بينسخ res (layout/drawable/values/values-night/xml) جوه res بتاع التطبيق
  بأسماء مبدوءة بـ mycash_w_ عشان ما تتعارضش مع أي مورد تاني
- بيوصّل WidgetBridge.attach في configureFlutterEngine
- بيضيف override لـ onNewIntent عشان الويدجت يفتح على الشاشة الصح والتطبيق شغال
- بيضيف الـ receiver في المانيفست مع meta-data الويدجت

كل خطوة مش لاقية مكانها بتطبع تحذير وبتكمّل، والبناء ما بيقفش.
"""
import glob
import os
import re
import shutil

HERE = os.path.dirname(os.path.abspath(__file__))

BODY_ENGINE = '''    override fun configureFlutterEngine(flutterEngine: io.flutter.embedding.engine.FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        WidgetBridge.attach(this, flutterEngine)
    }
'''

BODY_NEW_INTENT = '''    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        WidgetBridge.onNewIntent(intent)
    }
'''

RECEIVER = (
    '<receiver android:name=".MyCashWidgetProvider" android:exported="true">'
    '<intent-filter>'
    '<action android:name="android.appwidget.action.APPWIDGET_UPDATE"/>'
    '</intent-filter>'
    '<meta-data android:name="android.appwidget.provider" '
    'android:resource="@xml/mycash_w_info"/>'
    '</receiver>'
)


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


def copy_res():
    n = 0
    src_root = os.path.join(HERE, 'res')
    dst_root = 'android/app/src/main/res'
    for dirpath, _dirs, files in os.walk(src_root):
        for f in files:
            rel = os.path.relpath(os.path.join(dirpath, f), src_root)
            dst = os.path.join(dst_root, rel)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            shutil.copyfile(os.path.join(dirpath, f), dst)
            n += 1
    print('res: copied', n, 'files into', dst_root)


def patch_manifest():
    m = 'android/app/src/main/AndroidManifest.xml'
    if not os.path.exists(m):
        print('WARN: manifest not found, widget receiver not declared')
        return
    s = open(m, encoding='utf-8').read()
    if 'MyCashWidgetProvider' in s:
        print('manifest: receiver already there')
        return
    if '</application>' not in s:
        print('WARN: no </application> in manifest, widget receiver not declared')
        return
    s = s.replace('</application>', RECEIVER + '</application>', 1)
    open(m, 'w', encoding='utf-8').write(s)
    print('manifest: widget receiver added')


def main():
    act = find_activity()
    if not act:
        print('WARN: MainActivity not found, widget bridge disabled')
        return
    t = open(act, encoding='utf-8').read()
    pkg = package_of(t)

    for name in ('MyCashWidgetProvider.kt', 'WidgetBridge.kt'):
        src = os.path.join(HERE, name)
        if not os.path.exists(src):
            print('WARN:', name, 'missing')
            continue
        body = open(src, encoding='utf-8').read().replace('__PKG__', pkg)
        dst = os.path.join(os.path.dirname(act), name)
        open(dst, 'w', encoding='utf-8').write(body)
        print('wrote', dst, '| package', pkg)

    copy_res()

    if 'FlutterFragmentActivity' not in t:
        t = t.replace('FlutterActivity', 'FlutterFragmentActivity')

    if 'WidgetBridge' not in t:
        add = ''
        m = re.search(r'super\.configureFlutterEngine\(\s*(\w+)\s*\)', t)
        if m:
            t = t[:m.end()] + '\n        WidgetBridge.attach(this, ' + m.group(1) + ')' + t[m.end():]
            print('activity: attach added to existing configureFlutterEngine')
        else:
            add += BODY_ENGINE + '\n'
        if 'onNewIntent' not in t:
            add += BODY_NEW_INTENT + '\n'
        if add:
            idx = t.rstrip().rfind('}')
            if idx < 0:
                print('WARN: could not find class body, activity not patched')
            else:
                t = t[:idx] + add + t[idx:]
                print('activity: widget bridge added')
        open(act, 'w', encoding='utf-8').write(t)
    else:
        print('activity: widget bridge already wired')

    patch_manifest()


if __name__ == '__main__':
    main()
