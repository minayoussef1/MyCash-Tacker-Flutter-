/// التسجيل السريع: "غدا 80" أو "تاكسي 50" -> نوع + فئة + مبلغ.
class Quick {
  final String type, cat, note;
  final num amt;
  const Quick(this.type, this.cat, this.amt, this.note);
}

final List<(String, String, RegExp)> _qk = [
  ('income', 'مرتب', RegExp(r'مرتب|راتب|قبضت|salary|income')),
  ('expense', 'أكل',
      RegExp(r'اكل|أكل|غدا|غداء|عشا|عشاء|فطار|قهوة|قهوه|مطعم|بيتزا|ساندوتش|food|lunch|dinner|breakfast|coffee|restaurant')),
  ('expense', 'مواصلات',
      RegExp(r'مواصلات|تاكسي|اوبر|أوبر|بنزين|مترو|اتوبيس|أتوبيس|ميكروباص|taxi|uber|fuel|gas|bus|metro')),
  ('expense', 'فواتير',
      RegExp(r'فاتورة|فواتير|كهرباء|مياه|غاز|انترنت|إنترنت|ايجار|إيجار|تليفون|bill|electric|internet|rent|phone')),
  ('expense', 'تسوق', RegExp(r'تسوق|هدوم|ملابس|سوبر|shopping|clothes|market')),
  ('expense', 'صحة', RegExp(r'دواء|دكتور|صيدلية|علاج|health|doctor|pharmacy|medicine')),
  ('expense', 'ترفيه', RegExp(r'سينما|خروجة|لعبة|نتفلكس|ترفيه|cinema|movie|game|netflix')),
  ('expense', 'تعليم', RegExp(r'كورس|كتاب|مدرسة|جامعة|دروس|course|book|school|class')),
];

Quick? qkParse(String raw) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final b = StringBuffer();
  for (final ch in raw.split('')) {
    final i = ar.indexOf(ch);
    if (i >= 0) {
      b.write(i);
    } else if (ch == ',') {
      // فاصل آلاف: نتجاهله
    } else if (ch == '٫') {
      b.write('.');
    } else {
      b.write(ch);
    }
  }
  final t = b.toString();
  final m = RegExp(r'\d+(\.\d+)?').firstMatch(t);
  if (m == null) return null;
  final amt = double.tryParse(m.group(0)!);
  if (amt == null || amt <= 0) return null;
  final note = t.replaceFirst(m.group(0)!, '').trim();
  final lw = note.toLowerCase();
  var type = 'expense', cat = 'أخرى';
  for (final k in _qk) {
    if (k.$3.hasMatch(lw)) {
      type = k.$1;
      cat = k.$2;
      break;
    }
  }
  return Quick(type, cat, amt, note);
}

/// قالب عملية (محفوظ في rest['tpl'] بنفس شكل النسخة القديمة)
class Tpl {
  final String name, type, cat, note;
  final String? w;
  final num amt;
  const Tpl(this.name, this.type, this.cat, this.w, this.amt, this.note);

  factory Tpl.fromJson(Map<String, dynamic> j) => Tpl(
        '${j['name'] ?? ''}',
        '${j['type'] ?? 'expense'}',
        '${j['cat'] ?? ''}',
        j['w'] == null ? null : '${j['w']}',
        j['amt'] is num ? j['amt'] as num : (num.tryParse('${j['amt']}') ?? 0),
        '${j['note'] ?? ''}',
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        'cat': cat,
        if (w != null) 'w': w,
        'amt': amt == 0 ? '' : amt,
        'note': note,
      };

  Tpl rename(String n) => Tpl(n, type, cat, w, amt, note);

  static List<Tpl> listFrom(dynamic v) => v is List
      ? [for (final m in v) if (m is Map) Tpl.fromJson(Map<String, dynamic>.from(m))]
      : <Tpl>[];
}
