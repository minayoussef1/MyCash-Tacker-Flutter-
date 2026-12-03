/// الأسئلة اليومية (182): سؤال بيتسأل مرة واحدة في اليوم من كارت على الرئيسية.
/// «آه، سجّلها» بتسجل عملية بالمبلغ والبند المحددين، «لأ» بتخفي السؤال
/// للنهارده بس من غير ما تسجل حاجة. التخزين في settings.rest['dailyQs']
/// كقايمة خرايط — نفس نمط bills/goals بالظبط.
import '../models/models.dart';
import '../state/app_state.dart';

class DailyQ {
  final String id, q, cat;
  final num amt;
  final bool on;
  final String lastDone; // isoDay لآخر يوم اتجاوب فيه، فاضي يعني لسه

  const DailyQ({
    required this.id,
    required this.q,
    required this.cat,
    required this.amt,
    this.on = true,
    this.lastDone = '',
  });

  DailyQ copyWith({String? q, String? cat, num? amt, bool? on, String? lastDone}) =>
      DailyQ(
        id: id,
        q: q ?? this.q,
        cat: cat ?? this.cat,
        amt: amt ?? this.amt,
        on: on ?? this.on,
        lastDone: lastDone ?? this.lastDone,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'q': q, 'cat': cat, 'amt': amt, 'on': on, 'lastDone': lastDone};

  factory DailyQ.fromJson(Map<String, dynamic> j) => DailyQ(
        id: '${j['id'] ?? ''}',
        q: '${j['q'] ?? ''}',
        cat: '${j['cat'] ?? ''}',
        amt: j['amt'] is num ? j['amt'] as num : num.tryParse('${j['amt']}') ?? 0,
        on: j['on'] != false,
        lastDone: '${j['lastDone'] ?? ''}',
      );
}

List<DailyQ> dailyQuestions(AppData d) => [
      for (final m in (d.rest['dailyQs'] as List? ?? const []))
        DailyQ.fromJson(Map<String, dynamic>.from(m as Map)),
    ];

List<Map<String, dynamic>> dailyQsToJson(List<DailyQ> l) =>
    [for (final q in l) q.toJson()];
