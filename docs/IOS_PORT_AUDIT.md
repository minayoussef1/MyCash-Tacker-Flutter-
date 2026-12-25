# MyCash: جرد النقل من Android إلى iOS

الجرد من شجرة التطبيق المصدر، مش من APK. الشجرة فيها قوالب Kotlin وسكربتات بتركبها في مشروع Android وقت البيلد، ومفيهاش مشروع Xcode أو Swift حالي. تصريح إن ميزة «بتشتغل على iOS» محتاج بيلد واختبار جهاز منفصلين.

## الجسور الأصلية: 8 قنوات، 9 ملفات Kotlin

| الجسر | ملفات Android | قرار iOS المقترح |
|---|---|---|
| `mycash/tts`، نطق الرد وتأكيد نهاية العبارة | `native/tts/TtsBridge.kt` + `native/tts/install.py` | `AVSpeechSynthesizer` مع `didFinish` و`didCancel`: حافظ على عقد `available / speak / speakWait / stop` ونتيجة الإلغاء. اختبر العربية، مقاطعة الصوت، وفتح المايك بعد نهاية العبارة على الجهاز. |
| `mycash/voice_intent`، نافذة تعرف النظام كبديل | `native/voice/VoiceBridge.kt` + `native/voice/install.py` | ما تنقلش `RecognizerIntent` حرفيًا. استخدم تدفق المايك الحالي بعد إعداد أذونات iOS، ولو لازم بديل اكتب واجهة للتعرف من Speech/AVAudioEngine مع نفس عقد النتيجة والإلغاء. |
| `mycash/widget`، صافي اليوم/آخر حركة وفتح إضافة، صوت، أو تكرار | `native/widget/WidgetBridge.kt`، `native/widget/MyCashWidgetProvider.kt`، `native/widget/install.py` وملفات XML في `native/widget/res/` | SwiftUI + WidgetKit، ملخص محدود في App Group مش ملف الحساب، وApp Intents أو رابط app route للأزرار. اتفق على نقل `summary / take / intent` قبل استبدال الجسر. |
| `mycash/device`، بيانات الأعطال والنسخة | `native/dev/DevBridge.kt` + `native/dev/install.py` | استخدم Package/Device info plugin أو جسر Swift صغير من `UIDevice` و`Bundle`. انقل صيغة عرض السجل إلى `os` و`osVersion` مع قراءة سجلات Android القديمة. |
| `mycash/bank_sms`، إذن SMS، قراءة صندوق الوارد وطابور الرسائل الجديدة | `native/sms/SmsBridge.kt`، `native/sms/SmsReceiver.kt`، `native/sms/install.py`، `native/sms/uninstall.py` | لا تنقل قارئ البريد الوارد أو الـBroadcastReceiver. IdentityLookup فلتر لمجموعة محدودة من الرسائل الواردة، مش واجهة تقرأ السجل. ابدأ بإدخال نص يختاره المستخدم؛ خلّي محلل البنك في Dart، واقفل الالتقاط التلقائي على iOS بدل زر إذن لا يعمل. |
| `mycash/bank_notif`، التقاط إشعارات تطبيقات أخرى وتطبيق قائمة المصادر | `native/notif/NotifBridge.kt`، `native/notif/NotifListener.kt`، `native/notif/install.py` | لا تستبدله بـ`UNNotificationServiceExtension`: امتداد تعديل إشعارات تطبيقنا مش `NotificationListenerService` لكل الجهاز. أخفِ الالتقاط وقائمة مصادره على iOS. تذكيرات MyCash ميزة مختلفة وتفضل مدعومة بواجهة iOS. |
| `mycash/priv`، مفتاح منع لقطة الشاشة | مفيش `.kt` مستقل؛ `native/priv/install.py` يحقن `FLAG_SECURE` في `MainActivity` | ما توعدش بمنع لقطات الشاشة على iOS. ممكن غطاء نافذة عند خلفية التطبيق، وسلوك منفصل أثناء التسجيل لو اتطلب. إشعار لقطة الشاشة العادية بيوصل بعدها، مش قبلها. |
| `mycash/display`، معدل تحديث الشاشة: قراءة أوضاع العرض وطلب معدل الوضع الحالي (554) | `native/display/DisplayBridge.kt` + `native/display/install.py` | ما تحاولش تفرض ١٢٠: iOS بياخد المعدل من النظام، و`UIScreen.maximumFramesPerSecond` هو السقف. لو احتجت تثبيت استخدم `CADisplayLink.preferredFrameRateRange` بنفس المعدل اللي النظام عليه، ولو مفيش قراءة سيبها زي ما هي. |

`native/check_kotlin.py` يتحقق من خطوات Kotlin بعد التركيب، و`native/proguard-rules.pro` إعداد تصغير Android. ما يتنقلوش لـSwift. خطوات Xcode للـentitlements وplist وتوقيع WidgetKit مستقلة عن سكربتات حقن Android.

## افتراضات Android في Dart

| المكان | الموجود حاليًا | التحضير المقترح |
|---|---|---|
| `lib/core/util/env_diag.dart`، `lib/ui/env_diag_card.dart` | قراءة `/proc/self/cmdline` و`/proc/self/maps`، فك توقيع `base.apk`، وتشغيل `cmd package` لبيانات Play Services؛ الشاشة بتطبع مسار APK. | افصل `AndroidEnvironmentDiagnostics` عن واجهة التشخيص؛ اعرض iOS Bundle ID والنسخة فقط أو اخفِ تفاصيل APK. |
| `lib/core/log/device_info.dart` | حتى في fallback، يحط نسخة النظام في المفتاح `android` ويضيف كلمة Android لسطر العرض. | أصلح صيغة العرض قبل إطلاق iOS وحافظ على قراءة السجلات القديمة. |
| `lib/core/notify/reminders.dart`، `lib/ui/reminders_screen.dart` | تهيئة `flutter_local_notifications` بـAndroid بس؛ طلب إذن Android، مسار اختبار Android، وقنوات/جدولة Android. مفيش إعداد Darwin في التنفيذ الحالي. | خلّي حساب التذكيرات في Dart، أضف Darwin permission وscheduling/settings، وافصل فحص Android عن فحص iOS. |
| `lib/ui/drive_backup_screen.dart` (`_batteryCard` وطلب الإذن)، `lib/core/storage/drive_auto.dart`، `lib/main.dart` | `ignoreBatteryOptimizations` ونص شركات Android في UI من غير gating، وإقلاع `Workmanager` وجدولة دورية بقيود شبيهة بـAndroid. `AndroidOptions` تخص جانب Android من secure storage، مش إعداد Keychain صريح لـiOS. | افصل سياسة الجدولة وتوفرها عن منطق رفع/تشفير النسخ. استعمل إعداد iOS المناسب وراجع الوصول لكلمة السر في الخلفية على جهاز. قدم تشغيل تلقائي عندما يسمح النظام، مع تشغيل في الواجهة؛ ما توعدش بنفس الإيقاع. |
| `lib/ui/settings_screen.dart`، `lib/ui/sms_screen.dart`، `lib/ui/notif_apps_screen.dart`، `lib/ui/sms_watcher.dart` | القراءة الفعلية خلف `SmsBridge` و`NotifBridge` وفيهم fallback، لكن وصف/صفوف الأذونات وشاشات مصادر الإشعارات، والـwatcher اللي بيركب وقت الإقلاع، مش متفصلين حسب توفر الميزة. | افصل «النظام يدعمها» عن «المستخدم وافق»، علشان زر Android مختفٍ على iOS والقراءة اليدوية تفضل منفصلة. |
| `lib/ui/voice_sheet.dart` و`lib/ui/sms_sheets.dart` | خيار `SpeechConfigOption('android', 'noBluetooth', true)` متكرر، وبعد فشل التعرف بيجربوا جسر نافذة Android. | خلي اختيار إعدادات Speech والبديل ورا واجهة واحدة. حافظ على تفسير الأوامر في Dart. |
| `lib/main.dart` وواجهة إعدادات قفل الشاشة و`lib/core/security/screen_secure.dart` | الاستدعاء وراء جسر، لكن صامت لو غايب؛ ده ممكن يخلي خيار خصوصية على iOS يوحي بحماية مش موجودة. | اعرض الخيار حسب الإمكانية المطلوبة بالاسم؛ ما تعرّفش كشف التسجيل كمنع للقطات. |
| `lib/core/storage/drive_sync.dart` | التشفير وDrive REST قابلين للنقل. تسجيل Google مستخدم عن طريق plugin، لكنه يحتاج إعداد عميل iOS والـURL scheme في مشروع iOS. | اختبر تسجيل الدخول الصامت والتفاعلي على الجهاز قبل النسخ في الخلفية. |

`path_provider` و`FilePicker` لا يستخدموا مسار Android ثابت للبيانات الشخصية في الملفات المراجعة. وشيت الفئة الجديد (Cupertino للمدمجة والإيموجي المحفوظ للمخصصة، بدون تغيير صيغة التخزين) ولقطة البلور (Flutter/Raster، مع DPR الجهاز) لا يضيفوا جسور أو شروط Android. لازم نجرب الرندر والأداء على Impeller iOS، ومفيش نتيجة من جهاز iOS حاليًا.

## ترتيب مقترح بعد Android

1. افتح هدف iOS واختبر الإقلاع، القفل، حفظ وقراءة نسخة، وشيتات وفئات RTL. عطّل الصفوف اللي قدرات النظام لا تغطيها.
2. انقل الصوت (مايك + نطق وانتظار نهايته) والتذكيرات والصلاحيات بواجهات منفصلة عن منطق المال.
3. أكمل إعداد Drive وKeychain والخلفية، ثم WidgetKit. اختبر كل مسار حقيقي على iPhone، خصوصًا فتح التطبيق من الويدجت والرجوع من الخلفية.

مراجع Apple: [فلتر SMS](https://developer.apple.com/documentation/identitylookup/sms-and-mms-message-filtering.md)، [قواعد العزل بين التطبيقات](https://support.apple.com/guide/security/security-of-runtime-process-sec15bfe098e/web)، [امتداد الإشعارات](https://developer.apple.com/documentation/usernotifications/unnotificationserviceextension)، [لقطة الشاشة بعد وقوعها](https://developer.apple.com/documentation/uikit/uiapplication/userdidtakescreenshotnotification.md)، [نهاية النطق](https://developer.apple.com/documentation/avfaudio/avspeechsynthesizerdelegate/speechsynthesizer(_:didfinish:))، [إذن Speech](https://developer.apple.com/documentation/speech/asking-permission-to-use-speech-recognition)، [WidgetKit وApp Intents](https://developer.apple.com/documentation/appintents/widgets-live-activities-and-controls)، [جدولة الخلفية](https://developer.apple.com/documentation/backgroundtasks/bgtaskscheduler).
