#!/usr/bin/env python3
"""تركيب جسر معدل التحديث على مشروع أندرويد مولّد بـ flutter create.

- بينسخ DisplayBridge.kt جوه باكدج التطبيق
- بيوصّل DisplayBridge.attach في configureFlutterEngine بتاع MainActivity

لو configureFlutterEngine موجودة فعلًا (من جسر الكلام أو الرسائل أو الصوت)
بيضيف سطر واحد جواها بدل ما يعمل نسخة تانية. أي خطوة مش لاقية مكانها
بتطبع تحذير وتكمّل، والبناء ما بيقفش: من غير الجسر التطبيق زي ما هو.
"""
import glob
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))

BODY_ENGINE = '''    override fun configureFlutterEngine(flutterEngine: io.flutter.embedding.engine.FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        DisplayBridge.attach(this, flutterEngine)
    }
'''

LINE = '        DisplayBridge.attach(this, flutterEngine)'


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
        print('WARN display: MainActivity not found, refresh rate stays as the system gives it')
        return
    src = open(act, encoding='utf-8').read()
    pkg = package_of(src)
    dst_dir = os.path.dirname(act)
    kt = open(os.path.join(HERE, 'DisplayBridge.kt'), encoding='utf-8').read()
    open(os.path.join(dst_dir, 'DisplayBridge.kt'), 'w', encoding='utf-8').write(
        kt.replace('__PKG__', pkg))
    print('display: copied DisplayBridge.kt into', dst_dir)

    if 'DisplayBridge.attach' in src:
        print('display: attach already wired')
        return
    if 'configureFlutterEngine' in src:
        i = src.index('configureFlutterEngine')
        j = src.index('{', i)
        src = src[:j + 1] + '\n' + LINE + src[j + 1:]
        open(act, 'w', encoding='utf-8').write(src)
        print('display: attach added to the existing configureFlutterEngine')
        return
    if 'class MainActivity' in src:
        src = src.rstrip()
        idx = src.rfind('}')
        src = src[:idx] + '\n' + BODY_ENGINE + '}\n'
        open(act, 'w', encoding='utf-8').write(src)
        print('display: configureFlutterEngine added to MainActivity')
        return
    print('WARN display: no place for configureFlutterEngine')


if __name__ == '__main__':
    main()
