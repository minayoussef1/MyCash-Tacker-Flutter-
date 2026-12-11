#!/usr/bin/env python3
"""قفل لقطات الشاشة (FLAG_SECURE) على مشروع أندرويد مولّد بـ flutter create.

المشكلة اللي بيحلها: أندرويد بياخد صورة للشاشة في الـ recent apps، وأي تطبيق
تاني بيسجل الشاشة. لتطبيق فلوس ده معناه إن الرصيد وآخر العمليات يبانوا لو حد
مسك الموبايل أو فتح الـ recents.

الحل: FLAG_SECURE على نافذة الـ Activity — النظام بعد كده بيرفض تصوير الشاشة
والصورة بتطلع سودا في الـ recents.

بيشتغل بعد خطوة "Generate android folder" وخطوة المانيفست:
- بيلاقي MainActivity.kt
- بيضيف override لـ onCreate فيه setFlags(FLAG_SECURE)
- لو onCreate موجودة أصلًا بيحط السطر بعد super.onCreate

أي خطوة مش لاقية مكانها بيطبع تحذير ويكمّل، والبناء ما بيقفش.
"""
import glob
import os
import re

BODY = '''    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        // (269) منع لقطات الشاشة وصورة الـ recents
        window.setFlags(
            android.view.WindowManager.LayoutParams.FLAG_SECURE,
            android.view.WindowManager.LayoutParams.FLAG_SECURE
        )
    }
'''


def find_activity():
    for pat in ('android/app/src/main/kotlin/**/MainActivity.kt',
                'android/app/src/main/java/**/MainActivity.kt'):
        hits = glob.glob(pat, recursive=True)
        if hits:
            return hits[0]
    return None


def main():
    act = find_activity()
    if not act:
        print('WARN: MainActivity not found, FLAG_SECURE not applied')
        return
    t = open(act, encoding='utf-8').read()
    if 'FLAG_SECURE' in t:
        print('activity: FLAG_SECURE already there')
        return
    if 'FlutterFragmentActivity' not in t:
        t = t.replace('FlutterActivity', 'FlutterFragmentActivity')

    m = re.search(r'override\s+fun\s+onCreate\s*\([^)]*\)\s*\{', t)
    if m:
        sup = re.search(r'super\.onCreate\([^)]*\)', t[m.end():])
        if sup:
            at = m.end() + sup.end()
            t = t[:at] + '\n        // (269) منع لقطات الشاشة وصورة الـ recents\n' \
                '        window.setFlags(\n' \
                '            android.view.WindowManager.LayoutParams.FLAG_SECURE,\n' \
                '            android.view.WindowManager.LayoutParams.FLAG_SECURE\n' \
                '        )' + t[at:]
            open(act, 'w', encoding='utf-8').write(t)
            print('activity: FLAG_SECURE added inside existing onCreate')
            return
    # كلاس من غير أقواس: class MainActivity : FlutterActivity()
    m = re.search(r'class\s+MainActivity\s*:\s*([A-Za-z0-9_.]+)\s*\(\s*\)\s*$', t, re.M)
    if m:
        base = m.group(1).replace('FlutterActivity', 'FlutterFragmentActivity')
        t = t[:m.start()] + 'class MainActivity : ' + base + '() {\n' + BODY + '}\n'
        open(act, 'w', encoding='utf-8').write(t)
        print('activity: class body created with FLAG_SECURE', act)
        return

    idx = t.rstrip().rfind('}')
    if idx < 0:
        print('WARN: could not find the class body, FLAG_SECURE not applied')
        return
    t = t[:idx] + BODY + t[idx:]
    open(act, 'w', encoding='utf-8').write(t)
    print('activity: onCreate with FLAG_SECURE added', act)


if __name__ == '__main__':
    main()
