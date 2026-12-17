# -*- coding: utf-8 -*-
p = 'lib/core/i18n/strings.dart'
s = open(p, encoding='utf-8').read()

ar_old = u"      'voice_ask_save': 'تحب تحفظ دي؟',"
ar_new = ar_old + u"\n      'voice_cancelled': 'تمام، لغيت',"
assert s.count(ar_old) == 1
s = s.replace(ar_old, ar_new)

en_old = u"      'voice_ask_save': 'Save this one?',"
en_new = en_old + u"\n      'voice_cancelled': 'Okay, cancelled',"
assert s.count(en_old) == 1
s = s.replace(en_old, en_new)

open(p, 'w', encoding='utf-8').write(s)
print('strings patched')
