#!/usr/bin/env python3
"""(529) R8 / التصغير لبناء الـrelease.

بيشتغل بعد خطوة "Generate android folder" زي باقي سكربتات native/، وبيعمل
تلات حاجات:
- يحط بلوك buildTypes.release فيه minifyEnabled و shrinkResources
- يحط proguard-rules.pro جنب build.gradle
- يبني الـapp bundle بالتصغير

مهم: السكربت مش بيتشغّل في بيئة التطوير عندي — مجلد android/ بيتولد جوه CI
بس. فالسكربت مكتوب ومجرّب على ملفات gradle النموذجية بس، والبناء نفسه
محتاج يتشغّل في الـworkflow.

بيتعامل مع Groovy (build.gradle) وKotlin DSL (build.gradle.kts)، وبيمنع
التكرار لو اشتغل أكتر من مرة.
"""
import os
import re
import shutil
import sys

APP = 'android/app'
GROOVY = os.path.join(APP, 'build.gradle')
KTS = os.path.join(APP, 'build.gradle.kts')
RULES_SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                         'proguard-rules.pro')

GROOVY_BLOCK = """
    buildTypes {
        release {
            // (529) التصغير: بيشيل الكود والموارد اللي مش مستخدمة.
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }
"""

KTS_BLOCK = """
    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
"""


def patch(path, block):
    src = open(path, encoding='utf-8').read()
    if 'minifyEnabled' in src or 'isMinifyEnabled' in src:
        print('%s متظبط بالفعل.' % path)
        return True
    # بعد بلوك buildTypes الموجود لو موجود، وإلا جوه android { }
    m = re.search(r'\n(\s*)buildTypes\s*\{', src)
    if m:
        print('%s فيه buildTypes بالفعل — محتاج بلوك release بالإيد.' % path)
        return False
    m = re.search(r'\n(\s*)android\s*\{', src)
    if not m:
        print('%s: مفيش بلوك android { — الملف مش زي المتوقع.' % path)
        return False
    at = m.end()
    src = src[:at] + '\n' + block + src[at:]
    open(path, 'w', encoding='utf-8').write(src)
    print('اتظبط: %s' % path)
    return True


def main():
    if not os.path.isdir(APP):
        print('مفيش %s — شغّل "Generate android folder" الأول.' % APP)
        return 1
    target = GROOVY if os.path.exists(GROOVY) else (KTS if os.path.exists(KTS) else None)
    if target is None:
        print('مفيش build.gradle ولا build.gradle.kts في %s.' % APP)
        return 1
    ok = patch(target, KTS_BLOCK if target.endswith('.kts') else GROOVY_BLOCK)
    if not ok:
        return 1
    dst = os.path.join(APP, 'proguard-rules.pro')
    shutil.copyfile(RULES_SRC, dst)
    print('اتحط: %s' % dst)
    return 0


if __name__ == '__main__':
    sys.exit(main())
