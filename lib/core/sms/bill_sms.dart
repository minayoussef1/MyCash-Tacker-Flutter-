import 'bank_sms.dart';
import 'sms_fail.dart';

/// فاتورة جاية من رسالة (أورنج DSL دلوقتي، وقابلة للزيادة).
class BillSms {
  /// مفتاح ثابت لكل خط: نفس الفاتورة بتتحدّث بدل ما تتكرر كل ما الرسالة تيجي.
  final String id;
  final String provider;

  /// اسم الخدمة زي ما البنك/الشركة كتبته، مثلاً Home DSL.
  final String title;

  /// آخر 4 أرقام من رقم الخط بس.
  final String line;
  final num amount;

  /// عدد الأيام اللي الشركة قالتها للسداد.
  final int days;
  final DateTime due;

  const BillSms({
    required this.id,
    required this.provider,
    required this.title,
    required this.line,
    required this.amount,
    required this.days,
    required this.due,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'prov': provider,
        'title': title,
        'line': line,
        'amt': amount,
        'days': days,
        'due': due.millisecondsSinceEpoch,
      };

  static BillSms? fromJson(Map<String, dynamic> j) {
    final id = '${j['id'] ?? ''}';
    if (id.isEmpty) return null;
    final amt = j['amt'];
    final due = j['due'];
    final days = j['days'];
    return BillSms(
      id: id,
      provider: '${j['prov'] ?? 'orange'}',
      title: '${j['title'] ?? ''}',
      line: '${j['line'] ?? ''}',
      amount: amt is num ? amt : (num.tryParse('$amt') ?? 0),
      days: days is num ? days.toInt() : 0,
      due: DateTime.fromMillisecondsSinceEpoch(due is num ? due.toInt() : 0),
    );
  }
}

/// مفكّك رسائل الفواتير. النوع المعروف:
/// «فاتورة Home DSL لرقم 0223027776 بمبلغ 576.84 جنيه برجاء السداد خلال 5 ايام لضمان استمرارية الخدمة ...»
/// أي رسالة تانية بترجع null وبتتجاهل.
class BillSmsParser {
  static const Set<String> providers = {'ORANGE DSL', 'ORANGE', 'ORANGEDS'};

  static bool isProvider(String sender) {
    final s = sender.toUpperCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.isEmpty) return false;
    for (final k in providers) {
      if (s.contains(k)) return true;
    }
    return false;
  }

  static final RegExp _title = RegExp(r'فاتورة\s+(.+?)\s+لرقم\s');
  static final RegExp _line = RegExp(r'لرقم\s+([0-9]{4,})');
  static final RegExp _amount = RegExp(r'بمبلغ\s+([0-9][0-9,]*(?:\.[0-9]+)?)');
  static final RegExp _days = RegExp(r'خلال\s+([0-9]{1,2})\s*(?:ايام|أيام|يوم)');

  static BillSms? parse(String raw,
      {String? sender, DateTime? now, void Function(String code)? fail}) {
    if (sender != null && sender.isNotEmpty && !isProvider(sender)) {
      fail?.call(SmsFail.unknown);
      return null;
    }
    // نفس التوحيد بتاع رسائل البنك: علامات اتجاه، أرقام عربية، مسافات، وقص اللينكات.
    final s = BankSmsParser.trimTail(BankSmsParser.normalize(raw));
    if (!s.contains('فاتورة') || !s.contains('بمبلغ')) {
      fail?.call(SmsFail.billShape);
      return null;
    }

    final amtRaw = _amount.firstMatch(s)?.group(1);
    final amt = amtRaw == null ? null : num.tryParse(amtRaw.replaceAll(',', ''));
    if (amt == null || amt <= 0) {
      fail?.call(SmsFail.billAmount);
      return null;
    }

    final lineRaw = _line.firstMatch(s)?.group(1) ?? '';
    if (lineRaw.length < 4) {
      fail?.call(SmsFail.billLine);
      return null;
    }
    final tail = lineRaw.substring(lineRaw.length - 4);

    final title = (_title.firstMatch(s)?.group(1) ?? 'Orange').trim();
    final days = int.tryParse(_days.firstMatch(s)?.group(1) ?? '') ?? 0;
    final base = now ?? DateTime.now();
    final due = DateTime(base.year, base.month, base.day).add(Duration(days: days));

    return BillSms(
      id: 'org_$tail',
      provider: 'orange',
      title: title,
      line: tail,
      amount: amt,
      days: days,
      due: due,
    );
  }
}
