#!/usr/bin/env python3
"""تركيب جسر الكلام (android.speech.tts) على مشروع أندرويد مولّد بـ flutter create.

- بينسخ TtsBridge.kt جوه باكدج التطبيق
- بيوصّل TtsBridge.attach في configureFlutterEngine بتاع MainActivity

لو configureFlutterEngine موجودة فعلًا (من جسر الرسائل أو الصوت) بيضيف سطر
واحد جواها بدل ما يعمل نسخة تانية. أي خطوة مش لاقية مكانها بتطبع تحذير
وتكمّل، والبناء ما بيقفش.
"""
import glob
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))

BODY_ENGINE = '''    override fun configureFlutterEngine(flutterEngine: io.flutter.embedding.engine.FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        TtsBridge.attach(this, flutterEngine)
    }
'''

LINE = '        TtsBridge.attach(this, flutterEngine)'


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
        print('WARN tts: MainActivity not found, spoken reply will not work')
        return
    src = open(act, encoding='utf-8').read()
    pkg = package_of(src)
    dst_dir = os.path.dirname(act)
    kt = open(os.path.join(HERE, 'TtsBridge.kt'), encoding='utf-8').read()
    open(os.path.join(dst_dir, 'TtsBridge.kt'), 'w', encoding='utf-8').write(
        kt.replace('__PKG__', pkg))
    print('tts: copied TtsBridge.kt into', dst_dir)

    if 'TtsBridge.attach' in src:
        print('tts: attach already wired')
        return
    if 'configureFlutterEngine' in src:
        # بنحط السطر جوه أول configureFlutterEngine موجودة
        i = src.index('configureFlutterEngine')
        j = src.index('{', i)
        src = src[:j + 1] + '\n' + LINE + src[j + 1:]
        open(act, 'w', encoding='utf-8').write(src)
        print('tts: attach added to the existing configureFlutterEngine')
        return
    if 'class MainActivity' in src:
        src = src.rstrip()
        idx = src.rfind('}')
        src = src[:idx] + '\n' + BODY_ENGINE + '}\n'
        open(act, 'w', encoding='utf-8').write(src)
        print('tts: configureFlutterEngine added to MainActivity')
        return
    print('WARN tts: no place for configureFlutterEngine')


if __name__ == '__main__':
    main()
