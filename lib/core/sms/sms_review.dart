import '../models/models.dart';
import 'sms_bridge.dart';
import 'sms_detect.dart';
import 'sms_inbox.dart';

/// (527) مراجعة أول تشغيل: بنبص على الرسايل القديمة ونجمّعها لمصادر.
///
/// القواعد اللي الخطة اتفقت عليها:
///  - مرة واحدة، بموافقة، وبسقف: ٣٦٥ يوم · ١٥٠٠ رسالة · ٢٠٠ لكل مرسل.
///  - الأحدث الأول.
///  - المرسل اللي المستخدم شاله في شاشة النتائج مش بيتقري تاني.
///  - أي رصيد بنعرضه جنبه مصدره وتاريخه، ومش بيدخل الدفتر غير بموافقة.
class SmsReviewRow {
  /// اسم المرسل زي ما هو على التليفون (مفتاح التجميع).
  final String sender;

  /// الاسم اللي بنعرضه: اسم المصدر المعروف لو اتعرّف، وإلا المرسل نفسه.
  final String name;
  final String type;
  final int count;
  final DateTime last;

  /// آخر رصيد اتقرا من رسالة، ووقت الرسالة اللي جابه.
  final num? balance;
  final DateTime? balanceAt;

  /// المصدر ده متعرّف ولا مجرّد رقم؟ (بيتحكم في «مش متأكد»)
  final bool known;

  const SmsReviewRow({
    required this.sender,
    required this.name,
    required this.type,
    required this.count,
    required this.last,
    this.balance,
    this.balanceAt,
    this.known = true,
  });

  String get key => sender.toUpperCase();
}

class SmsReview {
  static const int days = 365;
  static const int max = 1500;
  static const int perSender = 200;

  static List<String> dismissed(AppData d) {
    final v = d.rest['smsDismissed'];
    if (v is! List) return const [];
    return [for (final e in v) '$e'.toUpperCase()];
  }

  static bool isDismissed(AppData d, String sender) =>
      dismissed(d).contains(sender.toUpperCase());

  /// بيمسح ويرجع صف لكل مرسل. بيرجع فاضي لو مفيش رسايل (حالة طبيعية).
  static Future<List<SmsReviewRow>> scan(AppData d) async {
    final senders = [
      for (final s in SmsInbox.sources(d))
        if (!isDismissed(d, s.name)) s.name
    ];
    if (senders.isEmpty) return const [];
    final msgs = await SmsBridge.scan(
        senders: senders, days: days, max: max, perSender: perSender);
    return aggregate(d, msgs);
  }

  /// تجميع خام — منفصل عن القراءة عشان يتست من غير تليفون.
  static List<SmsReviewRow> aggregate(
      AppData d, List<Map<String, dynamic>> msgs) {
    final acc = <String, SmsReviewRow>{};
    for (final m in msgs) {
      final body = '${m['body'] ?? ''}';
      final sender = '${m['sender'] ?? ''}'.trim();
      if (body.trim().isEmpty || sender.isEmpty) continue;
      if (isDismissed(d, sender)) continue;
      final ts = m['ts'] is num
          ? DateTime.fromMillisecondsSinceEpoch((m['ts'] as num).toInt())
          : DateTime.now();
      final det = SmsRoute.detect(body, const []);
      final declared = SmsInbox.typeOf(d, sender);
      final type = declared ?? det?.type ?? 'bank';
      final name = det?.name ?? sender;
      // الرصيد من نفس مسار القراءة الكامل (قالب معروف ثم المفكّك العام).
      final bal = SmsRoute.parseText(body, d).tx?.balance;

      final old = acc[sender.toUpperCase()];
      if (old == null) {
        acc[sender.toUpperCase()] = SmsReviewRow(
          sender: sender,
          name: name,
          type: type,
          count: 1,
          last: ts,
          balance: bal,
          balanceAt: bal == null ? null : ts,
          known: det != null,
        );
        continue;
      }
      // الأحدث أول (القراءة مرتبة أصلاً، بس بنتأكد).
      final newer = ts.isAfter(old.last);
      final newerBal = bal != null &&
          (old.balanceAt == null || ts.isAfter(old.balanceAt!));
      acc[sender.toUpperCase()] = SmsReviewRow(
        sender: old.sender,
        name: old.name,
        type: old.type,
        count: old.count + 1,
        last: newer ? ts : old.last,
        balance: newerBal ? bal : old.balance,
        balanceAt: newerBal ? ts : old.balanceAt,
        known: old.known,
      );
    }
    final out = acc.values.toList()
      ..sort((a, b) => b.last.compareTo(a.last));
    return out;
  }
}
