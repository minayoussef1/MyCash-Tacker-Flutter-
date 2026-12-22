// (530) فهم السؤال من أول كلمة — على الجهاز، من غير أي موديل ولا شبكة.
//
// أول كلمة بتحدد النية: هل / فين / كام / إمتى / وريني = سؤال. أي حاجة تانية
// = تسجيل عملية زي ما الصوت شغال دلوقتي. السؤال مابيسجّلش أي حاجة أبدًا.
//
// اللي بيتفهم من السؤال: نوع الفاتورة (غاز/كهربا/مياه/نت/تليفون)، الشهر
// والسنة، والمبلغ. الشهر لوحده كافي — اليوم مش مطلوب.

/// كلمات السؤال. لو الجملة بدأت بواحدة منها، دي مسألة مش عملية.
const List<String> kAskOpeners = ['هل', 'فين', 'كام', 'إمتى', 'امتى', 'وريني', 'ورينى'];

/// بادئات الأشهر بالعربي كما يكتبها الناس (بدون التشكيل).
const Map<int, List<String>> kMonthWords = {
  1: ['يناير', '1', '٠١'],
  2: ['فبراير', '2', '٠٢'],
  3: ['مارس', '3', '٠٣'],
  4: ['ابريل', 'أبريل', '4', '٠٤'],
  5: ['مايو', '5', '٠٥'],
  6: ['يونيو', 'يونيه', '6', '٠٦'],
  7: ['يوليو', 'يوليه', '7', '٠٧'],
  8: ['اغسطس', 'أغسطس', '8', '٠٨'],
  9: ['سبتمبر', '9', '٠٩'],
  10: ['اكتوبر', 'أكتوبر', '10', '١٠'],
  11: ['نوفمبر', '11', '١١'],
  12: ['ديسمبر', '12', '١٢'],
};

/// نوع الفاتورة زي ما بيتقال في الكلام.
const Map<String, List<String>> kBillWords = {
  'غاز': ['غاز', 'الغاز'],
  'كهربا': ['كهربا', 'كهرباء', 'الكهربا', 'الكهرباء'],
  'مياه': ['مياه', 'مية', 'المياه', 'المية'],
  'نت': ['نت', 'النت', 'انترنت', 'إنترنت', 'الانترنت'],
  'تليفون': ['تليفون', 'تلفون', 'التليفون', 'موبايل', 'الموبايل'],
};

/// سؤال مفهوم. الحقول الفاضية معناها «مش محدد».
class AskQuery {
  final String bill; // نوع الفاتورة أو ''
  final int? month; // ١..١٢
  final int? year;
  final num? amount;
  const AskQuery({this.bill = '', this.month, this.year, this.amount});

  bool get isEmpty => bill.isEmpty && month == null && year == null && amount == null;

  @override
  String toString() => 'AskQuery(bill: $bill, month: $month, year: $year, amount: $amount)';
}

/// هل الجملة سؤال؟ القرار من أول كلمة بس.
bool isQuestion(String said) {
  final w = said.trim().split(RegExp(r'\s+'));
  if (w.isEmpty || w.first.isEmpty) return false;
  final first = w.first.replaceAll(RegExp(r'[؟?،,.]'), '');
  return kAskOpeners.contains(first);
}

String _digits(String s) => s
    .replaceAll('٠', '0')
    .replaceAll('١', '1')
    .replaceAll('٢', '2')
    .replaceAll('٣', '3')
    .replaceAll('٤', '4')
    .replaceAll('٥', '5')
    .replaceAll('٦', '6')
    .replaceAll('٧', '7')
    .replaceAll('٨', '8')
    .replaceAll('٩', '9');

/// يفهم السؤال. بيرجّع AskQuery فاضية لو مفهمش حاجة — والنداء بيعامل
/// الفاضي على إنه «مفهمتش»، مش على إنه عملية.
AskQuery parseAsk(String said) {
  final raw = said.trim();
  if (!isQuestion(raw)) return const AskQuery();
  final low = raw.replaceAll('ال', 'ال');

  String bill = '';
  for (final e in kBillWords.entries) {
    if (e.value.any((w) => low.contains(w))) {
      bill = e.key;
      break;
    }
  }

  int? month;
  // ٦/٢٠٢٦ أو 6/2026
  final slash = RegExp(r'(\d{1,2})\s*[/\-]\s*(\d{4})').firstMatch(_digits(low));
  if (slash != null) {
    final m = int.tryParse(slash.group(1)!);
    final y = int.tryParse(slash.group(2)!);
    if (m != null && m >= 1 && m <= 12) month = m;
    final year = y;
    if (year != null) {
      return AskQuery(bill: bill, month: month, year: year);
    }
  }
  // الأسماء الأول (مفيش لبس)، وبعدها «شهر ٦» كرقم مستقل — مش أي رقم في
  // الجملة، عشان ٢٠٢٦ ما تتقريش شهر ٢.
  for (final e in kMonthWords.entries) {
    if (e.value.where((w) => !RegExp(r'^\d+$').hasMatch(w)).any((w) => low.contains(w))) {
      month = e.key;
      break;
    }
  }
  if (month == null) {
    final mm = RegExp(r'شهر\s*(\d{1,2})').firstMatch(_digits(low));
    final v = mm == null ? null : int.tryParse(mm.group(1)!);
    if (v != null && v >= 1 && v <= 12) month = v;
  }
  final y4 = RegExp(r'\b(20\d{2})\b').firstMatch(_digits(low));
  final year = y4 == null ? null : int.tryParse(y4.group(1)!);

  // المبلغ: رقم فيه فاصلة أو أكبر من ١٢ (عشان ما يتلخبطش مع الشهر).
  num? amount;
  final nums = RegExp(r'(\d[\d,٬]*(?:[.٫]\d+)?)').allMatches(_digits(low)).toList();
  for (final m in nums) {
    final s = m.group(1)!.replaceAll(',', '').replaceAll('٬', '');
    final v = num.tryParse(s);
    if (v == null) continue;
    if (v == month || v == year) continue;
    if (v >= 20) {
      amount = v;
      break;
    }
  }

  return AskQuery(bill: bill, month: month, year: year, amount: amount);
}

/// فلترة العمليات على السؤال. بتشتغل على النوع والشهر والسنة والمبلغ.
/// الإيصال شرط أساسي: السؤال عن إيصال، فالعملية لازم يكون معاها صورة.
List<T> matchAsk<T>(
  List<T> tx, {
  required AskQuery q,
  required String Function(T) catOf,
  required String Function(T) dateOf,
  required Map<String, dynamic> Function(T) extraOf,
  required num Function(T) amtOf,
}) {
  return tx.where((x) {
    final extra = extraOf(x);
    if ('${extra['img'] ?? ''}'.isEmpty) return false;
    if (q.bill.isNotEmpty && '${extra['bill'] ?? ''}' != q.bill) return false;
    if (q.month != null || q.year != null) {
      final d = dateOf(x);
      if (d.length >= 7) {
        final y = int.tryParse(d.substring(0, 4));
        final m = int.tryParse(d.substring(5, 7));
        if (q.month != null && m != q.month) return false;
        if (q.year != null && y != q.year) return false;
      }
    }
    if (q.amount != null && amtOf(x) != q.amount) return false;
    return true;
  }).toList();
}

/// اسم الشهر بالعربي — بيستخدمه نص الرد.
String monthName(int m) => const [
      '',
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر'
    ][m.clamp(1, 12)];

/// نوع الفاتورة من مفتاحه للعرض.
String billLabel(String b) => b.isEmpty ? 'فاتورة' : b;
