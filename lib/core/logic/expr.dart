/// (269) حاسبة خانة المبلغ: بتفك تعبير زي «٤٥+٣٠+٢٠» أو «٣٤٠/٣» أو «١٢٠٠*٢».
///
/// القواعد اللي بنمشي عليها:
/// - الضرب والقسمة قبل الجمع والطرح، والباقي من الشمال لليمين.
/// - الأرقام العربية (٠-٩) والعلامة العشرية العربية (٫) والفاصلة بتتقري زي
///   ما [parseAmount] بيقراها، فالمستخدم بيكتب بنفس الطريقة في كل حتة.
/// - سالب في الأول مسموح (مش بنستخدمه في المبلغ بس بنحسبه صح).
/// - (388) النسبة: رقم وراه ٪ أو % = الرقم على ١٠٠، فـ«٥٠٠*٢٠٪» = ١٠٠.
///   ٪ لوحدها من غير رقم = null، زي أي تعبير ناقص.
/// - أي حاجة مش سليمة بترجع null: حرف غريب، علامة في الآخر، قسمة على صفر.
library;

const String _arDigits = '٠١٢٣٤٥٦٧٨٩';

/// بيوحّد التعبير لأرقام إنجليزي وعلامات حسابية واحدة.
String normalizeExpr(String raw) {
  final b = StringBuffer();
  for (final ch in raw.trim().split('')) {
    final i = _arDigits.indexOf(ch);
    if (i >= 0) {
      b.write(i);
      continue;
    }
    if (ch == '٫') {
      b.write('.');
      continue;
    }
    if (ch == ',' || ch == '٬') {
      // (287) الفاصلة بتفضل فاصلة لحد ما نعرف هي آلاف ولا عشرية
      b.write(',');
      continue;
    }
    // (388) النسبة: ٪ عربية أو % إنجليزية، بتتحول لعلامة واحدة والقراءة
    // في [evalExpr]: الرقم اللي وراها على ١٠٠.
    if (ch == '٪' || ch == '%' || ch == '\u066a' || ch == '\uFE6A') {
      b.write('%');
      continue;
    }
    if (ch == '×' || ch == 'x' || ch == 'X' || ch == '·') {
      b.write('*');
      continue;
    }
    if (ch == '÷' || ch == ':') {
      b.write('/');
      continue;
    }
    if (ch == '−' || ch == '–' || ch == '—' || ch == 'ـ') {
      b.write('-');
      continue;
    }
    if (ch == ' ' || ch == '\u200f' || ch == '\u200e' || ch == '\u00a0') continue;
    b.write(ch);
  }
  // (287) فاصلة الآلاف جوه التعبير: «1,200+50» = 1250، و«12,5» = 12.5
  var out = b.toString();
  out = out.replaceAllMapped(RegExp(r',(?=\d{3}(?!\d))'), (_) => '');
  out = out.replaceAll(',', '.');
  // (293) كان بيرجّع b من غير التعديل، فـ«1,200+50» كانت بترجع null
  // و«12,5+0,5» كمان — يعني فاصلة الآلاف والعشرية جوه التعبير مكانوش شغالين.
  return out;
}

/// هل النص فيه عملية حسابية؟ (بيتحكم في ظهور زرار «=»)
bool isExpr(String raw) {
  final s = normalizeExpr(raw);
  if (s.isEmpty) return false;
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == '+' || c == '*' || c == '/' || c == '%') return true;
    if (c == '-' && i > 0) return true;
  }
  return false;
}

bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;

/// نتيجة التعبير، أو null لو مش سليم.
num? evalExpr(String raw) {
  final s = normalizeExpr(raw);
  if (s.isEmpty) return null;

  final nums = <num>[];
  final ops = <String>[];
  var i = 0;
  var expectNum = true;

  while (i < s.length) {
    if (expectNum) {
      var neg = false;
      if (s[i] == '-') {
        neg = true;
        i++;
        if (i >= s.length) return null;
      }
      final st = i;
      var dots = 0;
      while (i < s.length && (_isDigit(s[i]) || s[i] == '.')) {
        if (s[i] == '.' && ++dots > 1) return null;
        i++;
      }
      if (i == st) return null;
      var v = num.tryParse(s.substring(st, i));
      if (v == null) return null;
      // (388) «٢٠٪» = ٠٫٢: النسبة رقم على ١٠٠، فـ«٥٠٠*٢٠٪» = ١٠٠
      // و«٥٠٠+٢٠٪» = ٥٠٠٫٢ — نفس القاعدة، مش معنى تاني للجمع.
      if (i < s.length && s[i] == '%') {
        v = v / 100;
        i++;
      }
      nums.add(neg ? -v : v);
      expectNum = false;
    } else {
      final c = s[i];
      if (c != '+' && c != '-' && c != '*' && c != '/') return null;
      ops.add(c);
      i++;
      expectNum = true;
    }
  }
  if (expectNum || nums.isEmpty || ops.length != nums.length - 1) return null;

  // الضرب والقسمة الأول
  final n2 = <num>[nums.first];
  final o2 = <String>[];
  for (var k = 0; k < ops.length; k++) {
    final v = nums[k + 1];
    switch (ops[k]) {
      case '*':
        n2[n2.length - 1] = n2.last * v;
      case '/':
        if (v == 0) return null;
        n2[n2.length - 1] = n2.last / v;
      default:
        o2.add(ops[k]);
        n2.add(v);
    }
  }

  var acc = n2.first;
  for (var k = 0; k < o2.length; k++) {
    acc = o2[k] == '+' ? acc + n2[k + 1] : acc - n2[k + 1];
  }
  // بنشيل زغللة الكسور العشرية (0.30000000000000004) قبل ما تظهر للمستخدم
  final r = (acc * 1000000).roundToDouble() / 1000000;
  return r;
}

/// نص التعبير الناتج للخانة: عدد صحيح من غير «.0»، وكسر من غير أصفار زيادة.
String exprText(num v) {
  final r = (v * 1000000).roundToDouble() / 1000000;
  if (r == r.truncateToDouble()) return '${r.toInt()}';
  var s = r.toString();
  if (s.contains('.')) {
    s = s.replaceAll(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  return s;
}
