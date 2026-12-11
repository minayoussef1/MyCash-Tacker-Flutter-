#!/usr/bin/env python3
"""شيل قراءة الرسائل من المصدر قبل بناء حزمة جوجل بلاي.

APK بيقرا رسائل البنك مباشرة (READ_SMS/RECEIVE_SMS)، وحزمة Play بتقرا
الإشعارات بس. السكربت ده بيشيل اللي install.py ضافه بالحرف:
- صلاحيتين READ_SMS/RECEIVE_SMS
- <receiver> بتاع SmsReceiver
- قناة "mycash/bank_sms" من MainActivity

ومش بيلمس أي حاجة تانية: قنوات voice/widget/notif وعناصرها بتفضل زي ما هي.
بيطبع اللي شاله، وبيرجع بكود 1 لو أي أثر لسه موجود.
"""
import glob
import os
import re

MANIFEST = 'android/app/src/main/AndroidManifest.xml'
CHANNEL = 'mycash/bank_sms'

PERMS = (
    '<uses-permission android:name="android.permission.READ_SMS"/>',
    '<uses-permission android:name="android.permission.RECEIVE_SMS"/>',
)

RECEIVER_RE = re.compile(
    r'<receiver[^>]*SmsReceiver[^>]*>.*?</receiver>', re.S)
BLOCK_HEAD = 'MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mycash/bank_sms")'


def cut_block(t):
    """بيقص بلوك القناة بالكامل من غير ما يلمس اللي قبله أو بعده.

    البداية سطر MethodChannel(...) وبنمشي حرف حرف لحد ما الأقواس ترجع صفر،
    فمفيش اعتماد على المسافات ولا على شكل السطر اللي بعده.
    """
    i = t.find(BLOCK_HEAD)
    if i < 0:
        return t
    start = t.rfind('\n', 0, i) + 1
    depth = 0
    seen = False
    j = i
    while j < len(t):
        ch = t[j]
        if ch == '{':
            depth += 1
            seen = True
        elif ch == '}':
            depth -= 1
            if seen and depth == 0:
                j += 1
                while j < len(t) and t[j] in ' \t':
                    j += 1
                if j < len(t) and t[j] == '\n':
                    j += 1
                return t[:start] + t[j:]
        j += 1
    return t


def find_activity():
    for pat in ('android/app/src/main/kotlin/**/MainActivity.kt',
                'android/app/src/main/java/**/MainActivity.kt'):
        hits = glob.glob(pat, recursive=True)
        if hits:
            return hits[0]
    return None


def main():
    removed = []
    if os.path.exists(MANIFEST):
        s = open(MANIFEST, encoding='utf-8').read()
        for perm in PERMS:
            if perm in s:
                s = s.replace(perm, '')
                removed.append(perm.split('"')[1])
        s2 = RECEIVER_RE.sub('', s)
        if s2 != s:
            removed.append('SmsReceiver')
            s = s2
        open(MANIFEST, 'w', encoding='utf-8').write(s)
    else:
        print('WARN: manifest not found')

    act = find_activity()
    if act:
        t = open(act, encoding='utf-8').read()
        if CHANNEL in t:
            t2 = cut_block(t)
            if t2 != t and CHANNEL not in t2:
                removed.append(CHANNEL)
                t = t2
            else:
                print('WARN: bank_sms block not removed cleanly')
        # الاستيراد بقى من غير استخدام لو مفيش Manifest. تاني
        if 'Manifest.' not in t:
            t = t.replace('import android.Manifest\n', '')
        open(act, 'w', encoding='utf-8').write(t)
    else:
        print('WARN: MainActivity not found')

    print('sms uninstall: removed', ', '.join(removed) if removed else 'nothing (already clean)')

    bad = []
    if os.path.exists(MANIFEST):
        m = open(MANIFEST, encoding='utf-8').read()
        for key in ('READ_SMS', 'RECEIVE_SMS', 'SmsReceiver'):
            if key in m:
                bad.append(key)
    if act:
        a = open(act, encoding='utf-8').read()
        if CHANNEL in a:
            bad.append(CHANNEL)
    if bad:
        print('ERROR: still present after uninstall:', ', '.join(bad))
        raise SystemExit(1)
    print('sms uninstall: source is clean for the Play bundle')


if __name__ == '__main__':
    main()
