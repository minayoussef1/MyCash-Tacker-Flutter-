// نصوص سياسة الخصوصية وشروط الاستخدام.
// عربي وإنجليزي بس — باقي اللغات بترجع للإنجليزي تلقائيًا (نفس أسلوب strings.dart).
// أي تعديل مؤثر في النص = ارفع رقم الإصدار في legal.dart عشان التطبيق يطلب
// الموافقة تاني، وحدّث سطر "آخر تحديث" هنا.
// ممنوع يظهر اسم شخصي هنا — الإشارة تكون لـ«مطوّر التطبيق» أو اسم التطبيق.

class LegalSection {
  final Map<String, String> t;
  final Map<String, List<String>> p;
  const LegalSection({required this.t, required this.p});

  /// عنوان القسم بلغة المستخدم، وبعدها إنجليزي، وبعدها عربي.
  String title(String lang) => t[lang] ?? t['en'] ?? t['ar'] ?? '';

  /// فقرات القسم بنفس الترتيب.
  List<String> paras(String lang) => p[lang] ?? p['en'] ?? p['ar'] ?? const [];
}

const List<LegalSection> privacySections = [
  LegalSection(
    t: {'ar': 'التطبيق ده إيه', 'en': 'About this app'},
    p: {
      'ar': [
        '«My Cash: Tracker» تطبيق شخصي لتسجيل مصاريفك بيشتغل على جهازك. مابيطلبش حساب، ومفيش سيرفرات خاصة بمطوّر التطبيق بتستقبل أي حاجة منك.',
        'آخر تحديث: 11 ديسمبر 2026 · إصدار السياسة: 3.',
      ],
      'en': [
        'My Cash: Tracker is a personal expense app that runs on your own device. It asks for no account, and the app developer runs no servers that receive anything from you.',
        'Last updated: 11 December 2026. Policy version: 3.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'بياناتك بتفضل على جهازك', 'en': 'Your data stays on your device'},
    p: {
      'ar': [
        'كل اللي بتسجله — العمليات، المحافظ، الديون، صور الإيصالات، التسجيلات الصوتية، الإعدادات — بيتخزن محليًا في مساحة التطبيق الخاصة على جهازك. مطوّر التطبيق مابيشوفش أي حاجة منها ومابيجمعهاش في أي مكان.',
      ],
      'en': [
        'Everything you record — transactions, wallets, debts, receipt photos, voice notes, settings — is stored locally in the app\'s private storage on your device. The app developer cannot see any of it and collects none of it anywhere.',
      ],
    },
  ),
  LegalSection(
    t: {
      'ar': 'النسخ الاحتياطي على جوجل درايف (اختياري)',
      'en': 'Google Drive backup (optional)'
    },
    p: {
      'ar': [
        'لو فعّلت النسخة الاحتياطية وسجّلت دخول بحساب جوجل، التطبيق بيرفع نسخة في مساحة مخفية خاصة بالتطبيق (appDataFolder) جوه درايف بتاعك. الصلاحية الوحيدة اللي بيطلبها هي drive.appdata، يعني مابيقدرش يشوف أو يقرأ أي ملف تاني في درايف.',
        'النسخة متشفّرة AES-256 بكلمة سر إنت اللي بتختارها. كلمة السر مابتسيبش جهازك أبدًا — بتتحفظ في التخزين الآمن بتاع الجهاز بس عشان النسخ التلقائي، ولو نسيتها مفيش أي طريقة لاسترجاع النسخة. ملف النسخة نفسه محفوظ عند جوجل وبيخضع لسياسة خصوصية جوجل.',
      ],
      'en': [
        'If you turn on Drive backup and sign in with a Google account, the app uploads a backup into a hidden area that belongs to the app (appDataFolder) inside your own Drive. The only permission it requests is drive.appdata, so it cannot see or read any other file in your Drive.',
        'The backup is encrypted with AES-256 using a password you choose. The password never leaves your device — it is kept in the device\'s secure storage only so automatic backups can run, and if you forget it there is no way to recover the backup. The backup file itself is stored by Google under Google\'s own privacy policy.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'الملف اللي بتصدّره بنفسك', 'en': 'The backup file you export yourself'},
    p: {
      'ar': [
        'شاشة النسخ الاحتياطي فيها زرار بيحفظ ملف JSON فيه كل بياناتك. الملف ده مش متشفّر: بياناتك جواه نص عادي، وإنت اللي بتختار تحفظه فين من نافذة الجهاز. لو حفظته في درايف أو في مكان متزامن أو بعتّه لحد، النسخة دي بتسيب جهازك زي ما هي.',
        'ولو عايز نسخة متشفّرة، استخدم النسخة الاحتياطية على درايف، اللي التطبيق بيشفّرها بكلمة سر إنت اللي بتختارها.',
      ],
      'en': [
        'The backup screen has a button that saves a JSON file holding all your data. That file is not encrypted: your data sits inside it as plain text, and you choose where it goes in the system save dialog. If you save it to Drive, to a synced folder, or send it to someone, that copy leaves your device as it is.',
        'For an encrypted copy, use the Drive backup, which the app encrypts with a password you choose.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'الرسائل النصية SMS (اختياري)', 'en': 'SMS messages (optional)'},
    p: {
      'ar': [
        'لو فعّلت قراءة الرسائل، التطبيق بيقرأ رسائل البنوك والمحافظ على جهازك عشان يستخرج منها العمليات. كل عملية بيتم اكتشافها بتستنا موافقتك قبل ما تتسجل، ومفيش أي رسالة أو جزء منها بيتبعت خارج جهازك. تقدر توقف الخاصية في أي وقت من الضبط.',
      ],
      'en': [
        'If you enable SMS reading, the app reads bank and wallet messages on your device to extract transactions. Every detected item waits for your approval before it is recorded, and no message or part of one ever leaves your device. You can turn the feature off at any time in Settings.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'الميكروفون والصوت', 'en': 'Microphone and audio'},
    p: {
      'ar': [
        'الميكروفون بيشتغل لحاجتين بس: الإدخال الصوتي للعمليات، والتسجيلات الصوتية اللي بتضيفها لعملياتك. التسجيلات بتتخزن على جهازك بس.',
        'تحويل الكلام لنص بيتم عن طريق خدمة التعرف على الصوت الموجودة في نظام جهازك (زي خدمة التعرف على الصوت من جوجل)، ودي ممكن تعالج الصوت عندها حسب سياستها. التطبيق نفسه مابيحفظش ومابيبعتش صوتك لأي سيرفر تابع لمطوّر التطبيق.',
      ],
      'en': [
        'The microphone is used for two things only: voice entry of transactions, and voice notes you attach to them. Voice notes are stored on your device only.',
        'Speech-to-text runs through the speech recognition service built into your device\'s system (such as Google\'s speech service), which may process audio under its own policy. The app itself never stores your voice anywhere else and never sends it to any server run by the app developer.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'الكاميرا والصور', 'en': 'Camera and photos'},
    p: {
      'ar': [
        'الكاميرا أو مكتبة الصور بتتفتح بس لما تختار تصوّر أو ترفق صورة إيصال. الصور بتتخزن على جهازك بس ومابتتبعتش لأي حد.',
      ],
      'en': [
        'The camera or photo library opens only when you choose to take or attach a receipt photo. Photos are stored on your device only and are never sent anywhere.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'الإشعارات والبطارية', 'en': 'Notifications and battery'},
    p: {
      'ar': [
        'التطبيق بيستخدم إشعارات محلية على جهازك عشان التذكيرات والتقارير الشهرية — مفيش إشعارات بتيجي من سيرفر. وممكن يطلب إذن استثناء توفير البطارية بس عشان النسخ التلقائي والتذكيرات تشتغل في معادها.',
      ],
      'en': [
        'The app uses local on-device notifications for reminders and monthly reports — no notifications come from any server. It may also ask for a battery-optimisation exemption only so automatic backups and reminders can run on time.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'اللي التطبيق مابيعملهوش', 'en': 'What the app does not do'},
    p: {
      'ar': [
        'مفيش إعلانات، مفيش تحليلات أو تتبّع، مفيش مشاركة أو بيع لأي بيانات مع أي طرف تالت. الاتصالات بالإنترنت تلاتة بس: جوجل درايف لو فعّلت النسخة الاحتياطية، وخدمة التعرف على الصوت بتاعة نظام جهازك لو استخدمت الإدخال الصوتي (زي ما فوق)، وأي لينك خارجي إنت بتفتحه بنفسك (زي تيليجرام أو يوتيوب من شاشة «عن التطبيق»).',
      ],
      'en': [
        'No ads, no analytics, no tracking, and no sharing or selling of any data with anyone. There are only three internet paths: Google Drive if you enable backup, your device\'s own speech recognition service if you use voice entry (as described above), and any external link you choose to open yourself (like Telegram or YouTube from the About screen).',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'مسح بياناتك', 'en': 'Deleting your data'},
    p: {
      'ar': [
        'مسح التطبيق أو مسح بياناته من إعدادات الجهاز بيمسح كل حاجة محلية نهائيًا. نسخة درايف تمسحها من شاشة النسخ الاحتياطي جوه التطبيق أو من إعدادات جوجل درايف (إدارة التطبيقات).',
      ],
      'en': [
        'Uninstalling the app or clearing its data in your device settings permanently deletes everything stored locally. The Drive backup can be deleted from the backup screen inside the app or from Google Drive settings (Manage apps).',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'تغييرات السياسة والتواصل', 'en': 'Changes and contact'},
    p: {
      'ar': [
        'لو السياسة دي اتغيّرت بشكل مؤثر، رقم الإصدار هيترفع والتطبيق هيطلب موافقتك على النص الجديد أول ما تفتحه. وتقدر تتواصل مع مطوّر التطبيق من صفحة «عن التطبيق» جوه التطبيق.',
      ],
      'en': [
        'If this policy changes in a meaningful way, the version number will go up and the app will ask for your consent to the new text on next launch. You can reach the app developer from the About screen inside the app.',
      ],
    },
  ),
];

const List<LegalSection> termsSections = [
  LegalSection(
    t: {'ar': 'الموافقة على الشروط', 'en': 'Accepting these terms'},
    p: {
      'ar': [
        'باستخدامك «My Cash: Tracker» إنت موافق على الشروط دي. لو مش موافق، متستخدمش التطبيق.',
        'آخر تحديث: 2 ديسمبر 2026 · إصدار الشروط: 2.',
      ],
      'en': [
        'By using My Cash: Tracker you agree to these terms. If you do not agree, do not use the app.',
        'Last updated: 2 December 2026. Terms version: 2.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'رخصة الاستخدام', 'en': 'License'},
    p: {
      'ar': [
        'التطبيق مرخص ليك للاستخدام الشخصي غير التجاري. ممنوع إعادة توزيعه أو بيعه أو إزالة حقوق مطوّر التطبيق منه.',
      ],
      'en': [
        'The app is licensed to you for personal, non-commercial use. You may not redistribute it, sell it, or remove the app developer\'s rights from it.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'بياناتك مسؤوليتك', 'en': 'Your data is your responsibility'},
    p: {
      'ar': [
        'النسخ الاحتياطي اختياري، وكلمة سر النسخة إنت اللي بتحفظها — التشفير بيها ومفيش أي طريقة لاسترجاع النسخة من غيرها. مطوّر التطبيق مش مسؤول عن فقد بيانات ناتج عن عدم أخد نسخة أو فقدان كلمة السر.',
      ],
      'en': [
        'Backup is optional, and the backup password is yours to keep — the encryption depends on it and there is no way to recover a backup without it. The app developer is not responsible for data loss caused by not backing up or by losing the password.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'الاستخدام المقبول', 'en': 'Acceptable use'},
    p: {
      'ar': [
        'تستخدم التطبيق بشكل قانوني بس. ممنوع تحاول تعطّله أو تعمل هندسة عكسية له بغرض إعادة التوزيع أو إزالة حقوق مطوّر التطبيق.',
      ],
      'en': [
        'Use the app lawfully only. Do not try to disable it or reverse-engineer it in order to redistribute it or strip the app developer\'s rights.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'التطبيق بيتقدّم «كما هو»', 'en': 'Provided as is'},
    p: {
      'ar': [
        'التطبيق بيتقدّم «كما هو» من غير أي ضمان من أي نوع. الأرقام والتقارير والتحليلات اللي بيعرضها للمعلومة الشخصية بس، ومش نصيحة مالية أو محاسبية.',
      ],
      'en': [
        'The app is provided as is, with no warranty of any kind. The figures, reports and insights it shows are for personal information only and are not financial or accounting advice.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'حدود المسؤولية', 'en': 'Limitation of liability'},
    p: {
      'ar': [
        'بالحد اللي بيسمح بيه القانون، مطوّر التطبيق مش مسؤول عن أي خسارة مباشرة أو غير مباشرة — منها فقد بيانات أو أرباح — ناتجة عن استخدام التطبيق أو عدم القدرة على استخدامه.',
      ],
      'en': [
        'To the extent the law allows, the app developer is not liable for any direct or indirect loss — including loss of data or profits — resulting from using the app or being unable to use it.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'تغييرات على الشروط', 'en': 'Changes to these terms'},
    p: {
      'ar': [
        'ممكن الشروط دي تتعدّل. لو حصل تغيير مؤثر، رقم الإصدار هيترفع والتطبيق هيطلب موافقتك على النص الجديد أول ما تفتحه.',
      ],
      'en': [
        'These terms may change. If a meaningful change happens, the version number will go up and the app will ask for your consent to the new text on next launch.',
      ],
    },
  ),
  LegalSection(
    t: {'ar': 'التواصل', 'en': 'Contact'},
    p: {
      'ar': [
        'لأي سؤال عن الشروط دي، تواصل مع مطوّر التطبيق من صفحة «عن التطبيق» جوه التطبيق.',
      ],
      'en': [
        'For any question about these terms, contact the app developer from the About screen inside the app.',
      ],
    },
  ),
];
