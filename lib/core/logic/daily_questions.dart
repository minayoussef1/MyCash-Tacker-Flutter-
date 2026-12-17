/// الأسئلة اليومية (182): سؤال بيتسأل مرة واحدة في اليوم من كارت على الرئيسية.
/// «آه، سجّلها» بتسجل عملية بالمبلغ والبند المحددين، «لأ» بتخفي السؤال
/// للنهارده بس من غير ما تسجل حاجة. التخزين في settings.rest['dailyQs']
/// كقايمة خرايط — نفس نمط bills/goals بالظبط.
import '../models/models.dart';
import '../util/format.dart' show isoDay;

class DailyQ {
  final String id, q, cat;
  final num amt;
  final bool on;
  final String lastDone; // isoDay لآخر يوم اتجاوب فيه، فاضي يعني لسه

  /// (439) وقت السؤال 'HH:mm'. فاضي = يستخدم وقت التذكير اليومي، فالأسئلة
  /// القديمة بتشتغل زي ما هي من غير ترحيل.
  final String time;

  const DailyQ({
    required this.id,
    required this.q,
    required this.cat,
    required this.amt,
    this.on = true,
    this.lastDone = '',
    this.time = '',
  });

  /// الوقت الفعلي: وقت السؤال، وإلا وقت التذكير اليومي.
  String timeOr(String daily) => time.isEmpty ? daily : time;

  DailyQ copyWith(
          {String? q,
          String? cat,
          num? amt,
          bool? on,
          String? lastDone,
          String? time}) =>
      DailyQ(
        id: id,
        q: q ?? this.q,
        cat: cat ?? this.cat,
        amt: amt ?? this.amt,
        on: on ?? this.on,
        lastDone: lastDone ?? this.lastDone,
        time: time ?? this.time,
      );

  Map<String, dynamic> toJson() =>
      {
        'id': id,
        'q': q,
        'cat': cat,
        'amt': amt,
        'on': on,
        'lastDone': lastDone,
        'time': time,
      };

  factory DailyQ.fromJson(Map<String, dynamic> j) => DailyQ(
        id: '${j['id'] ?? ''}',
        q: '${j['q'] ?? ''}',
        cat: '${j['cat'] ?? ''}',
        amt: j['amt'] is num ? j['amt'] as num : num.tryParse('${j['amt']}') ?? 0,
        on: j['on'] != false,
        lastDone: '${j['lastDone'] ?? ''}',
        time: '${j['time'] ?? ''}',
      );
}

List<DailyQ> dailyQuestions(AppData d) => [
      for (final m in (d.rest['dailyQs'] as List? ?? const []))
        DailyQ.fromJson(Map<String, dynamic>.from(m as Map)),
    ];

List<Map<String, dynamic>> dailyQsToJson(List<DailyQ> l) =>
    [for (final q in l) q.toJson()];

/// (439) دقايق اليوم من 'HH:mm'. وقت مش مفهوم = 0 (يعني عدّى).
int hhmm(String v) {
  final p = v.split(':');
  return (int.tryParse(p[0]) ?? 0) * 60 +
      (int.tryParse(p.length > 1 ? p[1] : '') ?? 0);
}

/// (439) السؤال اللي المفروض يتعرض دلوقتي: أول سؤال شغال، لسه ما اتجاوبش
/// النهارده، ووقته عدّى. قبل وقته مابيظهرش في التطبيق ولا في إشعار.
/// [dailyTime] وقت التذكير اليومي، وهو الافتراضي لأي سؤال ملوش وقت.
DailyQ? pendingQuestion(AppData d, DateTime now, String dailyTime) {
  final today = isoDay(now);
  final nowMin = now.hour * 60 + now.minute;
  for (final x in dailyQuestions(d)) {
    if (!x.on || x.lastDone == today) continue;
    if (hhmm(x.timeOr(dailyTime)) > nowMin) continue;
    return x;
  }
  return null;
}
