# -*- coding: utf-8 -*-
p = 'make_report.py'
s = open(p, encoding='utf-8').read()
old = """out.append(u'**24 صف** في **10 شاشات** شيبهم #8E8E93 (رمادي باهت) والنص جنبه أسود `p.text`.')"""
new = """out.append(u'**25 صف** في **8 شاشات** شيبهم #8E8E93 (رمادي باهت) والنص جنبه أسود `p.text`:')
out.append(u'`settings_screen` ١٠ · `add_screen` ٧ · `appearance_screens` ٢ · `about_screen` ٢ · `backup_screen` ١ · `sms_screen` ١ · `onboarding_screen` ١ · `profile_screen` ١.')
out.append(u'والباقي من الـ28: `home_extras.dart:446` (القيمة الافتراضية للشيب) · `backup_hub_screen.dart:28` (const بيستخدم كـtileColor) · `attach.dart:126` (أيقونة مكان الصورة) · `log_screen.dart:2846` (خط الشبكة بشفافية ٠٫٢).')"""
assert old in s
s = s.replace(old, new)
open(p, 'w', encoding='utf-8').write(s)
print('counts fixed')
