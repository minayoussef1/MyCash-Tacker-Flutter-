import '../util/format.dart';

/// (286) لغة التعرف على الصوت: عربي لمصر، وأي لغة تانية بلهجتها مع en-US
/// كاحتياطي. قبل كده كان `lang == 'en' ? 'en-US' : 'ar-EG'` فكل اللغات
/// التانية كانت بتسمع عربي.
String speechLocale(String lang) {
  switch (lang) {
    case 'ar':
      return 'ar-EG';
    case 'en':
      return 'en-US';
    case 'fr':
      return 'fr-FR';
    case 'es':
      return 'es-ES';
    case 'de':
      return 'de-DE';
    case 'it':
      return 'it-IT';
    case 'zh':
      return 'zh-CN';
    case 'ja':
      return 'ja-JP';
  }
  return 'en-US';
}

/// أسماء الأيام والشهور في كل لغة، عشان كل الشاشات تعرضها بنفس الشكل.
/// أي لغة مش موجودة بترجع إنجليزي.
const Map<String, List<String>> wdLong = {
  'ar': ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'],
  'en': ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
  'fr': ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'],
  'es': ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
  'de': ['Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag', 'Sonntag'],
  'it': ['lunedì', 'martedì', 'mercoledì', 'giovedì', 'venerdì', 'sabato', 'domenica'],
  'zh': ['周一', '周二', '周三', '周四', '周五', '周六', '周日'],
  'ja': ['月曜日', '火曜日', '水曜日', '木曜日', '金曜日', '土曜日', '日曜日'],
};

const Map<String, List<String>> wdShort = {
  'ar': ['اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت', 'أحد'],
  'en': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  'fr': ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'],
  'es': ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'],
  'de': ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'],
  'it': ['lun', 'mar', 'mer', 'gio', 'ven', 'sab', 'dom'],
  'zh': ['周一', '周二', '周三', '周四', '周五', '周六', '周日'],
  'ja': ['月', '火', '水', '木', '金', '土', '日'],
};

const Map<String, List<String>> mnLong = {
  'ar': ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'],
  'en': ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
  'fr': ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'],
  'es': ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'],
  'de': ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'],
  'it': ['gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno', 'luglio', 'agosto', 'settembre', 'ottobre', 'novembre', 'dicembre'],
  'zh': ['1月', '2月', '3月', '4月', '5月', '6月', '7月', '8月', '9月', '10月', '11月', '12月'],
  'ja': ['1月', '2月', '3月', '4月', '5月', '6月', '7月', '8月', '9月', '10月', '11月', '12月'],
};

const Map<String, List<String>> mnShort = {
  'ar': ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'],
  'en': ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
  'fr': ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'],
  'es': ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'],
  'de': ['Jan.', 'Feb.', 'März', 'Apr.', 'Mai', 'Juni', 'Juli', 'Aug.', 'Sept.', 'Okt.', 'Nov.', 'Dez.'],
  'it': ['gen', 'feb', 'mar', 'apr', 'mag', 'giu', 'lug', 'ago', 'set', 'ott', 'nov', 'dic'],
  'zh': ['1月', '2月', '3月', '4月', '5月', '6月', '7月', '8月', '9月', '10月', '11月', '12月'],
  'ja': ['1月', '2月', '3月', '4月', '5月', '6月', '7月', '8月', '9月', '10月', '11月', '12月'],
};

List<String> wdNames(String lang, {bool short = false}) =>
    (short ? wdShort : wdLong)[lang] ?? (short ? wdShort : wdLong)['en']!;

List<String> monthNames(String lang, {bool short = false}) =>
    (short ? mnShort : mnLong)[lang] ?? (short ? mnShort : mnLong)['en']!;

/// (562) تاريخ قصير بالترتيب اللي اللغة بتكتبه: «25 ديسمبر 2026»،
/// "December 25, 2026"، "25 de diciembre de 2026". نفس منطق [longDateIn]
/// من غير اسم اليوم.
String stampDateIn(DateTime d, String lang) {
  if (lang == 'zh' || lang == 'ja') return d2a('${d.year}年${d.month}月${d.day}日');
  final mo = monthNames(lang)[d.month - 1];
  if (lang == 'es') return d2a('${d.day} de $mo de ${d.year}');
  if (lang == 'en') return d2a('$mo ${d.day}, ${d.year}');
  return d2a('${d.day} $mo ${d.year}');
}

/// التاريخ الطويل. الصيني والياباني بالأرقام، والباقي بنفس شكل العربي/الإنجليزي.
String longDateIn(DateTime d, String lang) {
  if (lang == 'zh' || lang == 'ja') return d2a('${d.year}年${d.month}月${d.day}日');
  final wd = wdNames(lang)[d.weekday - 1];
  final mo = monthNames(lang)[d.month - 1];
  // (531) الفرنساوي زي العربي في الترتيب: lundi 22 décembre 2026
  final dayFirst = lang == 'ar' || lang == 'fr' || lang == 'es';
  if (lang == 'es') return d2a('$wd, ${d.day} de $mo de ${d.year}');
  return d2a(dayFirst
      ? '$wd ${d.day} $mo ${d.year}'
      : '$wd, $mo ${d.day}, ${d.year}');
}

/// يوم وشهر من غير سنة — لسطر تحت اسم الفاتورة في «الجاي».
String dayMonthIn(DateTime d, String lang) {
  if (lang == 'zh' || lang == 'ja') return d2a('${d.month}月${d.day}日');
  final wd = wdNames(lang)[d.weekday - 1];
  final mo = monthNames(lang)[d.month - 1];
  final dayFirst = lang == 'ar' || lang == 'fr' || lang == 'es';
  return d2a(dayFirst ? '$wd ${d.day} $mo' : '$wd, $mo ${d.day}');
}

/// (514) تاريخ قصير للصفوف: «اليوم» / «أمس» / «٢٠ ديسمبر» — من غير اسم
/// اليوم، ومن غير السنة لو نفس السنة الحالية. الشكل ده اللي بيدخل في مساحة
/// صف واحد من غير قص، زي ما أبل بتعمل في صفوف التاريخ.
String shortDateIn(DateTime d, String lang, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return lang == 'ar' ? 'اليوم' : 'Today';
  if (diff == 1) return lang == 'ar' ? 'أمس' : 'Yesterday';
  final mo = monthNames(lang)[d.month - 1];
  final body = lang == 'ar' ? '${d.day} $mo' : '$mo ${d.day}';
  final sameYear = d.year == n.year;
  final zh = lang == 'zh' || lang == 'ja';
  if (zh) return d2a('${d.month}月${d.day}日${sameYear ? '' : '، ${d.year}'}');
  return d2a(sameYear ? body : '$body ${d.year}');
}

/// شهر + سنة (سنة ممكن تكون نص أو رقم).
String monthYearIn(int month, Object year, String lang) {
  final m = month <= 0 ? 1 : (month > 12 ? 12 : month);
  if (lang == 'zh' || lang == 'ja') return d2a('${year}年${m}月');
  return d2a('${monthNames(lang)[m - 1]} $year');
}

/// (372) أسماء الألوان اللي قارئ الشاشة بيقولها — التدرّج بيتسمى ككل،
/// مش نصه. الأسماء اللي مش في الخريطة بتترجع باسمها اللاتيني.
const Map<String, (String ar, String en)> kAccNames = {
  'blue': ('أزرق', 'Blue'),
  'blueDeep': ('أزرق غامق', 'Deep blue'),
  'yellow': ('أصفر', 'Yellow'),
  'yellowDeep': ('أصفر غامق', 'Deep yellow'),
  'teal': ('تركوازي', 'Teal'),
  'tealDeep': ('تركوازي غامق', 'Deep teal'),
  'green': ('أخضر', 'Green'),
  'greenDeep': ('أخضر غامق', 'Deep green'),
  'purple': ('بنفسجي', 'Purple'),
  'purpleDeep': ('بنفسجي غامق', 'Deep purple'),
  'pink': ('وردي', 'Pink'),
  'pinkDeep': ('وردي غامق', 'Deep pink'),
  'red': ('أحمر', 'Red'),
  'redDeep': ('أحمر غامق', 'Deep red'),
  'orange': ('برتقالي', 'Orange'),
  'sky': ('سماوي', 'Sky'),
  'indigo': ('نيلي', 'Indigo'),
  'violet': ('بنفسجي', 'Violet'),
  'purple2': ('بنفسجي فاتح', 'Light purple'),
  'pink2': ('وردي فاتح', 'Light pink'),
  'rose': ('زهري', 'Rose'),
  'red2': ('أحمر غامق', 'Deep red'),
  'orange2': ('برتقالي فاتح', 'Light orange'),
  'amber': ('عنبري', 'Amber'),
  'lime': ('ليموني', 'Lime'),
  'green2': ('أخضر غامق', 'Dark green'),
  'emerald': ('زمردي', 'Emerald'),
  'teal2': ('تركوازي غامق', 'Dark teal'),
  'cyan': ('أزرق سماوي', 'Cyan'),
  'slate': ('رمادي مزرق', 'Blue grey'),
  'graphite': ('جرافيت', 'Graphite'),
  'brown': ('بني', 'Brown'),
  'sunset': ('غروب', 'Sunset'),
  'ocean': ('محيط', 'Ocean'),
  'aurora': ('شفق', 'Aurora'),
  'berry': ('توتي', 'Berry'),
  'mint': ('نعناعي', 'Mint'),
  'flame': ('لهبي', 'Flame'),
  'candy': ('كاندي', 'Candy'),
  'gold': ('ذهبي', 'Gold'),
  'midnight': ('ليلي', 'Midnight'),
  'peach': ('خوخي', 'Peach'),
  'lagoon': ('بحيرة', 'Lagoon'),
  'cherry': ('كرزي', 'Cherry'),
};

/// (372) اسم اللون من الخريطة، وباسمه اللاتيني لو مش موجود فيها.
