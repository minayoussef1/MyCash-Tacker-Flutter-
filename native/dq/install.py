#!/usr/bin/env python3
"""(439) إذن التنبيهات بالظبط وإعادة الجدولة بعد الريستارت.

بيشتغل بعد خطوة "Generate android folder" زي باقي سكربتات native/، وبيعمل
حاجتين بس:
- يضيف SCHEDULE_EXACT_ALARM و RECEIVE_BOOT_COMPLETED في AndroidManifest.xml
- يتأكد إنهم مش مكررين لو السكربت اتشغّل أكتر من مرة

مش بيستخدم USE_EXACT_ALARM: جوجل بتحصره على تطبيقات المنبه والمؤقت والتقويم،
وتطبيق مصاريف معلن عنه بيخاطر بالمراجعة.

SCHEDULE_EXACT_ALARM من أندرويد 13 مرفوض افتراضيًا: الكود بيسأل
canScheduleExactNotifications وقت الجدولة، ولو مرفوض بيستخدم
setAndAllowWhileIdle وبيعرض للمستخدم زرار يفتح صفحة الإذن.

RECEIVE_BOOT_COMPLETED بيدي الـreceiver اللي جوّه flutter_local_notifications
إنه يعيد جدولة الإشعارات بعد ما الجهاز يقوم.
"""
import os
import re
import sys

MANIFEST = 'android/app/src/main/AndroidManifest.xml'

PERMS = [
    'android.permission.SCHEDULE_EXACT_ALARM',
    'android.permission.RECEIVE_BOOT_COMPLETED',
]


def main():
    if not os.path.exists(MANIFEST):
        print('مفيش %s — شغّل "Generate android folder" الأول.' % MANIFEST)
        return 1
    src = open(MANIFEST, encoding='utf-8').read()
    added = []
    for p in PERMS:
        if re.search(r'android:name\s*=\s*"%s"' % re.escape(p), src):
            continue
        line = '    <uses-permission android:name="%s"/>' % p
        # بعد آخر uses-permission موجود، وإلا قبل <application
        ms = list(re.finditer(r'[ \t]*<uses-permission[^>]*/>\n', src))
        if ms:
            at = ms[-1].end()
            src = src[:at] + line + '\n' + src[at:]
        else:
            at = src.index('<application')
            src = src[:at] + line + '\n' + src[at:]
        added.append(p)
    if added:
        open(MANIFEST, 'w', encoding='utf-8').write(src)
        print('اتضاف: ' + ', '.join(added))
    else:
        print('الأذونات موجودة بالفعل.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
