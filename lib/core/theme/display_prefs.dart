/// (349) قوتين التمويه اللي بيختار بينهم المستخدم من شاشة المظهر.
/// الأرقام هنا مش في شاشة، عشان حارس الأرقام ما يشتكيش.
const double kBlurSoft = .55;
const double kBlurStrong = 1.0;

/// مفاتيح العرض العالمية اللي بتتقري في الـ primitives. بتتضبط من main.dart
/// من rest (زي digitStyle في format.dart بالظبط) وبتتطبق فوري بدون إعادة تشغيل.
/// noAnim: وقف الحركة — الانتقالات فورية، العدادات تظهر النهائي مباشرة،
/// والأنيميشنز الديكورية بتستقر فورًا. للأجهزة الضعيفة.
bool noAnim = false;

/// stackOpen (203): الكومات (StackGroup) تبقى مفتوحة دايمًا كقايمة عادية.
/// الافتراضي false (مكوّمة). بتتضبط من main.dart من rest['stackOpen'].
bool stackOpen = false;

/// blurScale (184): قوة التمويه من سلايدر في الإعدادات — 0 يعني مفيش بلور
/// خالص، 1 الافتراضي (sigma 8)، لحد 2 (sigma 16). بيتحكم في بلور الشيتات.
/// بتتضبط من main.dart من rest['blurScale'] وتتطبق فوري بدون إعادة تشغيل.
double blurScale = 1.0;

/// (544) سويتشات عزل للقياس بس، كلها مقفولة افتراضيًا = الشكل زي 543
/// بالحرف. بتتشال بعد ما نعرف السبب.
/// noShadows: كل ظل على الرئيسية بيتشال.
/// noGradients: كل تدرّج على الرئيسية بيتحول للون مصمت.
/// noHomeContent: قايمة الرئيسية بتتشال خالص (الخلفية والكومبوزر والدوك بس).
bool noShadows = false;
bool noGradients = false;
bool noHomeContent = false;

/// (542) مفتاح واحد لكل بلور في التطبيق. مقفول = مفيش ولا BackdropFilter
/// في الشجرة: الشيت، الإشعارات، الدوك، شريط الحالة، شريط التنقّل، وسكروج
/// السجل. مينا: «المفتاح كأنه زينة — بيقفل حاجات ويسيب حاجات».
bool get blurOn => blurScale > 0;

/// Retained for opt-in glass surfaces.
bool liquidGlass = true;

/// (541) تلات حالات للزجاج بدل مفتاحين: كامل (زي 540 بالظبط)، أخف (نفس
/// الأسطح بنصف قطر أقل)، وبدون (مفيش فلتر خالص — المسار المصمت).
/// glassLevel = 0 كامل / 1 أخف / 2 بدون. بيتضبط من main.dart من
/// rest['glassLevel']، والافتراضي 0 يعني مفيش أي تغيير شكل.
int glassLevel = 0;

/// معامل نصف قطر البلور: 1 للكامل، 8/14 للأخف (14 → 8 في شريط الحالة
/// و3.5 → 2 في الدوك، نفس النسبة في الاتنين)، وصفر لـ«بدون».
/// تكلفة البلور بتزيد مع مربع نصف القطر تقريبًا، فـ8/14 ≈ نص التكلفة.
double get glassSigma => switch (glassLevel) {
      1 => 8 / 14,
      2 => 0.0,
      _ => 1.0,
    };

/// (336) «الزجاج السائل» في الدوك: مفتاح في المظهر. شغّال = شريط زجاج
/// وكبسولة القطرة اللي بتتبع الصباع؛ مقفول = الدوك المصمت زي 335.
// (351) glassDock اتشال: مفيش حاجة كانت بتكتبه، والدوك بيقرا kGlassDock
// وliquidGlass على طول.

/// Set during startup after the shared shader loads.
bool glassShaderOk = false;

/// (341) ليه الشادر مش محمّل؟ فاضي = مفيش مشكلة. بيتعرض في كارت التشخيص،
/// عشان «الزجاج مش شغال» تبقى ليها سبب مكتوب بدل تخمين.
String glassFailReason = '';

/// kGlassMenus    = قوايم الضغط المطوّل / قائمة صف المعاملة / قايمة طول الـPIN.
/// kGlassSheets   = الشيتات النصفية + شيت الأكشنز.
/// kGlassSwitches = مفتاح iOS (البديل: المفتاح المطلي الأخضر/الرمادي).
/// kGlassAlerts   = أليرت الزجاج (البديل: CupertinoAlertDialog بتاع النظام).
/// (338) الدوك الزجاجي بتاع 331 رجع: الشريط بينكسر اللي وراه، والقطرة
/// بتكسر الأيقونات اللي جواه. المفتاح ده بيفتح/يقفل سطح الدوك لوحده، زي 233.
const bool kGlassDock = true;

/// (230) تشخيص السحب: عدّادات بتزيد جوه دوك التطبيق من كولباكات السحب نفسها.
int dragStartCount = 0;
int dragUpdateCount = 0;
int dragEndCount = 0;
bool dragActive = false;
DateTime? lastDragAt;

const bool kGlassMenus = false;
const bool kGlassSheets = false;
const bool kGlassSwitches = false;
const bool kGlassAlerts = false;

/// (230) القيمة المحفوظة من سلايدر التمويه زي ما هي، قبل ما مفتاح «التمويه»
/// (noBlur) يصفّر القيمة الفعّالة blurScale. للتشخيص بس.
double blurSaved = 1.0;

/// (230) مفتاح «التمويه» مقفول؟ (rest['noBlur']) — بيتضبط من main.dart زي
/// blurScale بالظبط، وبيتقرا في كارت التشخيص.
bool noBlur = false;
