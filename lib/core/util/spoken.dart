/// (372) نص النطق للمبالغ.
///
/// قارئ الشاشة ما بيقراش «١٬٢٥٠٫٠٠ ج.م» كرقم: بيقرا الرموز واحدة واحدة. الحل
/// مش تحويل الرقم لكلام (ده بيحتاج ترجمة في سبع لغات وبيغلط)، الحل إن الـ
/// semantics تستقبل أرقام لاتينية من غير فواصل + اسم العملة منطوق، ونظام
/// التشغيل هو اللي بينطقها بالكلام الصح في أي لغة.
///
/// الشكل المرئي ما بيتغيّرش: ده للـsemantics بس.
library;

/// أسماء العملات المنطوقة. المفتاح زي ما هو مخزّن في الإعدادات.
const Map<String, (String ar, String en)> kSpokenCur = {
  'ج.م': ('جنيه مصري', 'Egyptian pounds'),
  'EGP': ('جنيه مصري', 'Egyptian pounds'),
  'ر.س': ('ريال سعودي', 'Saudi riyals'),
  'SAR': ('ريال سعودي', 'Saudi riyals'),
  'د.إ': ('درهم إماراتي', 'UAE dirhams'),
  'AED': ('درهم إماراتي', 'UAE dirhams'),
  'د.ك': ('دينار كويتي', 'Kuwaiti dinars'),
  'KWD': ('دينار كويتي', 'Kuwaiti dinars'),
  'USD': ('دولار أمريكي', 'US dollars'),
  'EUR': ('يورو', 'euros'),
  'GBP': ('جنيه إسترليني', 'pounds sterling'),
};

/// اسم العملة اللي بيتنطق. اللي مش في الخريطة بيتنطق بكوده.
String spokenCur(String cur, bool ar) {
  final n = kSpokenCur[cur.trim()];
  return n == null ? cur.trim() : (ar ? n.$1 : n.$2);
}

/// «1250 جنيه مصري» بدل «١٬٢٥٠٫٠٠ ج.م».
///
/// الأرقام لاتينية دايمًا، والكسر العشري بنقطة، ومفيش فواصل آلاف — عشان
/// النظام يقراها رقم واحد. الصفر العشري بيتشال.
String spokenAmount(num v, String cur, {bool ar = true}) {
  var s = v.abs().toStringAsFixed(2);
  if (s.endsWith('.00')) {
    s = s.substring(0, s.length - 3);
  } else if (s.endsWith('0')) {
    s = s.substring(0, s.length - 1);
  }
  final name = spokenCur(cur, ar);
  return name.isEmpty ? s : '$s $name';
}
