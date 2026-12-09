#!/usr/bin/env python3
"""تركيب جسر نافذة الصوت (ACTION_RECOGNIZE_SPEECH) على مشروع أندرويد مولّد بـ flutter create.

بيشتغل بعد خطوة "Generate android folder" وخطوة المانيفست:
- بينسخ VoiceBridge.kt جوه باكدج التطبيق
- بيوصّل VoiceBridge.attach في configureFlutterEngine بتاع MainActivity
- بيوصّل VoiceBridge.onResult في onActivityResult

مستقل عن جسر الرسائل: لو configureFlutterEngine موجودة فعلًا (من native/sms) بيضيف
سطر واحد فيها بدل ما يعمل نسخة تانية. لو جسر الرسائل اتشغّل بعد ده هيضيف نسخة تانية،
فلازم جسر الرسائل يتشغّل الأول.

أي خطوة مش لاقية مكانها بيطبع تحذير ويكمّل، والبناء ما بيقفش.
"""
import glob
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))

BODY_ENGINE = '''    override fun configureFlutterEngine(flutterEngine: io.flutter.embedding.engine.FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        VoiceBridge.attach(this, flutterEngine)
    }
'''

BODY_RESULT = '''    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        if (VoiceBridge.onResult(requestCode, resultCode, data)) return
        super.onActivityResult(requestCode, resultCode, data)
    }
'''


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


def main():
    act = find_activity()
    if not act:
        print('WARN: MainActivity not found, voice dialog bridge disabled')
        return
    t = open(act, encoding='utf-8').read()
    pkg = package_of(t)
    src = os.path.join(HERE, 'VoiceBridge.kt')
    if not os.path.exists(src):
        print('WARN: VoiceBridge.kt missing, voice dialog bridge disabled')
        return
    body = open(src, encoding='utf-8').read().replace('__PKG__', pkg)
    dst = os.path.join(os.path.dirname(act), 'VoiceBridge.kt')
    open(dst, 'w', encoding='utf-8').write(body)
    print('wrote', dst, '| package', pkg, '| activity', act)

    if 'VoiceBridge' in t:
        print('activity: voice bridge already wired')
        return
    if 'FlutterFragmentActivity' not in t:
        t = t.replace('FlutterActivity', 'FlutterFragmentActivity')

    add = ''
    m = re.search(r'super\.configureFlutterEngine\(\s*(\w+)\s*\)', t)
    if m:
        t = t[:m.end()] + '\n        VoiceBridge.attach(this, ' + m.group(1) + ')' + t[m.end():]
        print('activity: attach added to existing configureFlutterEngine')
    else:
        add += BODY_ENGINE + '\n'

    m = re.search(r'override\s+fun\s+onActivityResult\s*\(\s*(\w+)\s*:\s*Int\s*,\s*(\w+)\s*:\s*Int\s*,'
                  r'\s*(\w+)\s*:\s*(?:android\.content\.)?Intent\??\s*\)\s*\{', t)
    if m:
        t = (t[:m.end()] + '\n        if (VoiceBridge.onResult(%s, %s, %s)) return' %
             (m.group(1), m.group(2), m.group(3)) + t[m.end():])
        print('activity: onResult added to existing onActivityResult')
    else:
        add += BODY_RESULT

    if add:
        m = re.search(r'class\s+MainActivity\s*:\s*FlutterFragmentActivity\s*\(\s*\)([ \t]*\{)?', t)
        if not m:
            print('WARN: could not find the MainActivity class line, voice dialog bridge not wired')
            return
        if m.group(1):
            t = t[:m.end()] + '\n' + add + t[m.end():]
        else:
            t = t[:m.end()] + ' {\n' + add + '}\n' + t[m.end():]
        print('activity: voice methods added')
    open(act, 'w', encoding='utf-8').write(t)


if __name__ == '__main__':
    main()
