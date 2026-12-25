import 'package:intl/intl.dart';

import '../models/cats.dart';
import '../models/models.dart';

/// نمط الأرقام المعروضة: 'western' (123) أو 'arabic' (٠١٢٣). بيتضبط مرة واحدة
/// من main.dart (زي displayLang بالظبط) من rest['digits']، وبيتحدث فوريًا مع
/// أول build بعد التغيير. الافتراضي western = سلوك النهارده.
String digitStyle = 'western';

/// (562) لغة الواجهة الحالية، بتتظبط من جذر التطبيق زي [digitStyle] بالظبط.
/// محتاجة لأي منسّق تاريخ بياخد اسم الشهر من غير ما يبقى معاه context.
String uiLang = 'ar';

/// (531) قاعدة واحدة لشكل الأرقام: عربي-هندي للعربي بس، ولأي لغة تانية غربي.
/// مينا: «كل رقم في التطبيق يتبع اختياره». تفضيل 'western' المحفوظ بيكسب
/// في العربي، وبيترجع لوحده لما اللغة ترجع عربي.
String digitsFor(String lang, Object? pref) =>
    lang == 'ar' && pref != 'western' ? 'arabic' : 'western';

const String _arDigs = '٠١٢٣٤٥٦٧٨٩';

/// فاصل الكسر العربي (٫) — للعرض بس، زي ما Intl بيطلعه في ar_EG.
/// ثابت هنا عشان أي واجهة تستخدمه من غير ما تكتب حرف عربي في lib/ui.
const String kArDecimal = '٫';

/// (379) ساعة ١٢ من طابع زمني بالملي ثانية: «11:25 م» / «11:25 PM».
///
/// مصدر واحد للوقت في التطبيق. كان كل مكان بيعملها لوحده، وواحد منهم
/// (الرئيسية) كان بياخد الملي ثانية على إنها دقايق من نص الليل، فالساعة
/// والدقيقة الاتنين كانوا بيطلعوا أرقام عشوائية: الدقيقة كانت باقي القسمة
/// على ٦٠ من الملي ثانية، والساعة كانت (الملي ÷ ٦٠) باقي ٢٤. عشان كده
/// عمليتين اتسجلوا في نفس الثانية طلعوا «11:25 م» و«11:26 م».
String clockLabel(int epochMs, {required bool ar, String lang = 'ar'}) {
  final d = DateTime.fromMillisecondsSinceEpoch(epochMs);
  // (531) الفرنساوي والإسباني 24 ساعة زي آبل، من غير AM/PM.
  if (lang == 'fr' || lang == 'es') {
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '${d2a(h)}:${d2a(m)}';
  }
  final h24 = d.hour;
  final h12 = h24 % 12 == 0 ? 12 : h24 % 12;
  final mm = d.minute.toString().padLeft(2, '0');
  final sfx = ar ? (h24 < 12 ? 'ص' : 'م') : (h24 < 12 ? 'AM' : 'PM');
  return '${d2a(h12)}:${d2a(mm)} $sfx';
}

/// بيحوّل الأرقام الغربية في أي نص لعربية-مشرقية لو النمط مفعّل. للعرض فقط —
/// الإدخال والتحليل (parseAmount) بيقبلوا الشكلين أصلًا ومتغيروش.
String d2a(Object s) {
  final src = '$s';
  if (digitStyle != 'arabic') return src;
  final b = StringBuffer();
  for (final ch in src.split('')) {
    final i = ch.codeUnitAt(0) - 0x30;
    b.write(i >= 0 && i <= 9 ? _arDigs[i] : ch);
  }
  return b.toString();
}

/// نسبة مئوية بدون علامة %: 10 -> "10"، 2.5 -> "2.5" (وبالأرقام العربية "٢٫٥").
/// بتحافظ على الكسر عشان الزكاة 2.5٪ ما تتحولش 2.
String fmtPctNum(num v) {
  final x = (v * 10).round() / 10;
  return x == x.truncate() ? _numFmt(0).format(x) : _numFmt(1).format(x);
}

String fmtPct(num v) => '${fmtPctNum(v)}%';

/// نوع النسبة: 'tithe' | 'zakat' | 'custom'. القيمة المخزنة في rest['titheKind']
/// لو موجودة، وغير كده بتتستنتج من النسبة (10 عشور، 2.5 زكاة، غيرهم مخصص)
/// فالبيانات القديمة بتفضل شغالة من غير ترحيل.
String titheKindOf(Map<String, dynamic> rest, num rate) {
  final k = '${rest['titheKind'] ?? ''}';
  if (k == 'tithe' || k == 'zakat' || k == 'custom') return k;
  if (rate == 10) return 'tithe';
  if (rate == 2.5) return 'zakat';
  return 'custom';
}

/// (432) مفتاح «إخفاء المبالغ». البالِت والويدجتس بيقروا من هنا، فيبقى
/// الرقم المخفي بيختفي من كل سطح بيعدي على [fmtNum] — مرة واحدة، مش في كل
/// شاشة لوحدها.
bool kAmtHidden = false;

/// (432) رقم مخفي = «••••» لوحدها من غير عملة، في كل الأسطح. الشكل الواحد
/// ده هو اللي طلبه: مفيش «•••• ج.م» في كارت و«••••» في صف.
const String kMask = '••••';

/// (432) رقم + عملة بنفس القاعدة: مخفي = «••••» من غير عملة.
String amtText(num v, String cur) =>
    kAmtHidden ? kMask : (cur.isEmpty ? fmtNum(v) : '${fmtNum(v)} $cur');

/// (514) منسّق واحد لكل رقم في التطبيق، بلغة واحدة: ar_EG لما الأرقام عربية
/// (فاصل ٬ وكسر ٫) وen_US لما غربية. مفتاح واحد (digitStyle) بيقلبهم كلهم.
NumberFormat _numFmt(int decimals) => NumberFormat.decimalPatternDigits(
    locale: digitStyle == 'arabic' ? 'ar_EG' : 'en_US',
    decimalDigits: decimals);

/// 12345.5 -> "12,345.50" ، 1200 -> "1,200" (وبالعربي "١٢٬٣٤٥٫٥٠" و"١٬٢٠٠")
String fmtNum(num v) {
  if (kAmtHidden) return kMask;
  final neg = v < 0;
  final x = v.abs();
  final out = x == x.truncate()
      ? _numFmt(0).format(x)
      : _numFmt(2).format(x);
  // (402) السالب بيتقري بعلامة في الأول في كل التطبيق. (379) كان بيحط LRM
  // قبل العلامة، وده مش كفاية مع الأرقام العربية-الهندية: العلامة كانت لسه
  // بتقعد بين الرقم والعملة («115- ج.م»)، يعني بتتقري شرطة. الحل جزيرة LTR
  // (U+2066…U+2069) حوالين «الإشارة + الأرقام»: جوّاها الاتجاه LTR بالظبط،
  // فالعلامة تقعد شمال الأرقام زي أي رقم سالب.
  return neg ? '\u2066-$out\u2069' : out;
}

/// (402) رقم بإشارة من برّه، والإشارة جوه نفس الجزيرة اللي فيها الأرقام.
///
/// قبل كده الشاشات كانت بتلزق الإشارة قبل ناتج [fmtNum]: `'-' + fmtNum(180)`.
/// في نص عربي الإشارة المحايدة اللي برّه الجزيرة بتبقى علامة ترقيم، فبتقفز
/// لآخر الرقم — «180-» — واللي بيقراها بيشوفها شرطة مش سالب. الحل مش علامة
/// إضافية في كل مكان: الإشارة بتبقى جزء من تنسيق الرقم نفسه، زي ما (379)
/// عمل مع السالب.
String signedNum(num v, int sign) {
  if (sign < 0) return fmtNum(-v.abs());
  if (sign > 0) return d2a('\u2066+${fmtNum(v.abs())}\u2069');
  return fmtNum(v);
}

/// (516) تاريخ/وقت بأرقام اللغة وفواصلها: نفس المفتاح (digitStyle) بيقلب
/// الأرقام والفاصل مع بعض، بدل ما كل شاشة تبني التاريخ بإيدها.
String fmtDateTime(DateTime d, String pattern) => DateFormat(
        pattern, digitStyle == 'arabic' ? 'ar_EG' : 'en_US')
    .format(d);

/// (516) نسبة قاعدة التقسيم بأرقام اللغة: «٥٠/٣٠/٢٠» أو "50/30/20".
String ruleRatio() => '${fmtNum(50)}/${fmtNum(30)}/${fmtNum(20)}';

/// (529) منسّق واحد للفلوس في التطبيق كله: `fmtNum`. كان `fmtMoney`
/// بيفرض خانتين عشريتين، فالسجل والتقارير كانوا بيوروا «180.00 ج.م»
/// والرئيسية «180 ج.م». آبل بتستخدم NumberFormatter واحد لكل رقم،
/// والكسر بيظهر بس لما يكون فيه كسر فعلاً.
String fmtMoney(num v) => fmtNum(v);

/// (402) نسبة مئوية: النسبة و«%» في جزيرة LTR واحدة، عشان «%» ما تقفزش
/// قدام الرقم في نص عربي («%١٢»).
String pctNum(num v) => d2a('\u2066${fmtNum(v.abs())}%\u2069');

/// بيحوّل الأرقام العربية (٠-٩) لإنجليزي، وبيعامل الفاصلة صح:
/// «1,200» = ١٢٠٠ (فاصلة آلاف)، و«12,5» = ١٢٫٥ (فاصلة عشرية)،
/// و«1,200.50» = ١٢٠٠٫٥، و«1.200,50» = ١٢٠٠٫٥ (لصق أوروبي).
/// قبل كده كل فاصلة كانت بتتحول نقطة، فلصق «1,200» كان بيتسجل 1.2.
num? parseAmount(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final raw = StringBuffer();
  for (final ch in s.trim().split('')) {
    final i = ar.indexOf(ch);
    if (i >= 0) {
      raw.write(i);
    } else if (ch == '٫' || ch == '٬') {
      raw.write(ch == '٫' ? '.' : ',');
    } else {
      raw.write(ch);
    }
  }
  return num.tryParse(normalizeSeparators(raw.toString()));
}

/// الفاصلة العشرية هي آخر فاصل لو وراها رقم أو رقمين، وإلا فهي فاصلة آلاف.
String normalizeSeparators(String s) {
  final t = s.replaceAll(RegExp(r'\s'), '');
  final lastComma = t.lastIndexOf(',');
  final lastDot = t.lastIndexOf('.');
  if (lastComma >= 0 && lastDot >= 0) {
    // الاتنين موجودين: المتأخر هو العشري
    if (lastComma > lastDot) {
      return t.replaceAll('.', '').replaceAll(',', '.');
    }
    return t.replaceAll(',', '');
  }
  if (lastComma >= 0) {
    final tail = t.substring(lastComma + 1);
    final digits = RegExp(r'^[0-9]+$').hasMatch(tail) ? tail.length : 0;
    final head = t.substring(0, lastComma);
    // «1,200» = آلاف، «12,5» = عشري، «1,200,300» = آلاف
    if (digits == 3 && head.isNotEmpty) return t.replaceAll(',', '');
    if (digits >= 1 && digits <= 2) {
      return '${t.substring(0, lastComma).replaceAll(',', '')}.$tail';
    }
    return t.replaceAll(',', '');
  }
  return t;
}

String isoDay(DateTime d) => d.toIso8601String().substring(0, 10);

/// (286) جمع عربي سليم: 0 → many، 1 → one، 2 → two، 3-10 → few، 11+ → many.
/// بيرجع الكلمة بس؛ الرقم بيتنسّق برّه بـ d2a عشان الأرقام العربية تفضل شغالة.
String arPlural(num n, String one, String two, String few, String many) {
  final v = n.abs();
  if (v == 1) return one;
  if (v == 2) return two;
  final r = v - v.truncate() == 0 ? v.toInt() % 100 : -1;
  if (r >= 3 && r <= 10) return few;
  return many;
}

/// (332) كلمة «عملية» بصيغة العدد الصح: 1 عملية، 2 عمليتان، 3-10 عمليات،
/// 11+ عملية. الإنجليزي: operation / operations.
String opsWord(bool isAr, num n) => isAr
    ? arPlural(n, 'عملية', 'عمليتان', 'عمليات', 'عملية')
    : (n.abs() == 1 ? 'operation' : 'operations');

/// (449) عدد العمليات في جملة زي «حفظ …»: العملية / العمليتين /
/// الـ٣ عمليات / الـ١١ عملية.
///
/// ليه دالة تانية غير [opsWord]: opsWord بترجّع المثنى مرفوع («عمليتان»)،
/// وده مابيصحّش بعد فعل زي «حفظ» — الصح «حفظ العمليتين». والقاعدة نفسها
/// (١ / ٢ / ٣–١٠ / ١١+) بتفضل في [arPlural] لوحدها، فمفيش تكرار.
String opsCountLabel(num n, {bool isAr = true, String prefix = 'الـ'}) {
  final v = n.abs();
  if (!isAr) {
    return v == 1 ? '${d2a(n)} operation' : '${d2a(n)} operations';
  }
  if (v == 1) return 'العملية';
  if (v == 2) return 'العمليتين';
  return '$prefix${d2a(n)} ${arPlural(n, 'عملية', 'عمليتين', 'عمليات', 'عملية')}';
}

/// (286) كلمة معدودة: «٤ عمليات» / «١١ عملية». الرقم بره d2a.
String arCount(num n, String one, String two, String few, String many) =>
    '${d2a(n)} ${arPlural(n, one, two, few, many)}';

/// (286) مبلغ العملية بعملتها الحقيقية: "100 USD" أو "100 ج.م" لو بالعملة
/// الأساسية. قبل كده كل صف كان بيطبع عملة الإعدادات، فدولار كان بيبان جنيه.
/// (402) مبلغ العملية **بإشارتها** من الفورماتر نفسه.
///
/// قبل كده كل شاشة كانت بتكتب `'-' + moneyLabel(...)`، وده اللي خلّى الإشارة
/// تقعد بعد الأرقام في العربي («115-»). الإشارة بقت جوه التنسيق، فأي شاشة
/// جديدة بتستدعي الدالة دي بتاخد الشكل الصح من غير ما تفتكر.
String moneyLabel(Tx t, String baseCur) =>
    '${signedNum(t.amt, displaySignOf(t.type))} ${t.cur.isEmpty ? baseCur : t.cur}';

/// (283) نفس المبلغ بالعملة الأساسية، لو العملية بعملة تانية ومعاها سعر
/// متسجل. null = مفيش حاجة تتعرض (عملية أساسية، أو أجنبية بدون سعر).
String? baseLabel(Tx t, String baseCur) {
  if (t.cur.isEmpty) return null;
  final b = t.amtBase;
  if (b == null) return null;
  return '${fmtNum(b)} $baseCur';
}
