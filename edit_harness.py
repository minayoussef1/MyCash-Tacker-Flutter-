# -*- coding: utf-8 -*-
p = 'test/_sheet_mock_test.dart'
s = open(p, encoding='utf-8').read()
s = s.replace(u"Text('حفظ التغييرات',", u"Text('حفظ الإعدادات',")
s = s.replace(u"Text('التذكيرات: مفتوح', style: TextStyle(fontSize: 13)),",
              u"Text('التنبيهات: مفتوح', style: TextStyle(fontSize: 13)),")
s = s.replace(u"Text('النسخ الاحتياطي: تلقائي',", u"Text('المساحة المستخدمة: 42 م.ب',")
open(p, 'w', encoding='utf-8').write(s)
print(u'الإعدادات' in s, u'التنبيهات' in s, u'المساحة' in s)
