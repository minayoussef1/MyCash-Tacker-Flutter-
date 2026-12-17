# قياس بلور الشيت على الموبايل

شغّل الاختبار على نفس الموبايل، بنفس وضع الشاشة ومعدل التحديث، في نسخة Android اختبار منفصلة عن MyCash الأساسي (معرّف تثبيت مختلف، أو جهاز اختبار مخصص). `flutter drive` بيبني ويثبّت تطبيق اختبار، ما تشغّلوش بنفس معرّف النسخة الشخصية. لو معاك ملفات المصدر بس من غير مجلد `android/`، شغّل الأوامر من نسخة مشروع Android اللي بيستخدمها البيلد المعتاد. الاختبار نفسه بيحمّل بيانات تجريبية في الذاكرة، مش معاملات الحساب.

```sh
flutter devices
flutter pub get
flutter drive --profile -d DEVICE_ID --driver=test_driver/sheet_perf_driver.dart --target=integration_test/sheet_perf_test.dart
flutter drive --profile -d DEVICE_ID --driver=test_driver/sheet_perf_driver.dart --target=integration_test/sheet_perf_test.dart --dart-define=MYCASH_SHEET_BLUR=live
```

بدّل `DEVICE_ID` بمعرّف الموبايل من أول أمر. تشغيل من غير الفلاج = ج (اللقطة). الفلاج = ب (بلور مباشر ثابت + تعتيم متحرك). أ القديمة مش موجودة.

المسار واحد في الوضعين: واجهة رئيسية ببيانات ثابتة، فتح شيت الفئة الحقيقي، سحب المقبض لأعلى، ثم إغلاق الشيت. 3 دورات إحماء و15 دورة قياس. المخرجات `build/mycash_sheet_perf_snapshot.json` و`build/mycash_sheet_perf_live.json` لو `FLUTTER_TEST_OUTPUTS_DIR` مش متضبط.

للمقارنة، شوف p90 وp99 للـbuild والـraster، ووقت اللمسة لحد ما الاختبار يشوف الطبقة جاهزة. ده تقريب لوقت الاستجابة من الاختبار، مش قياس اللمسة لظهور البكسل على الشاشة. الميزانية لكل فريم `1000 ÷ Hz`؛ عدادات Flutter الجاهزة داخل الملخص لها ميزانيتها الخاصة. استخدم أوقات الفريمات الخام في JSON لو عايز تحسب عدد الفريمات اللي تعدّت ميزانية معدل تحديث الموبايل.
