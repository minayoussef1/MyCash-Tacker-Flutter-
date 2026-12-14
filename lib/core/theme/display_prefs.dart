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

/// Retained for opt-in glass surfaces.
bool liquidGlass = true;

/// (336) «الزجاج السائل» في الدوك: مفتاح في المظهر. شغّال = شريط زجاج
/// وكبسولة القطرة اللي بتتبع الصباع؛ مقفول = الدوك المصمت زي 335.
/// بيتضبط من main.dart من rest['glassDock'] وبيتطبق فوري.
bool glassDock = false;

/// Set during startup after the shared shader loads.
bool glassShaderOk = false;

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
