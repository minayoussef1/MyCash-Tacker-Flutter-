import '../models/models.dart';
import '../sms/bank_sms.dart';

/// كشف التكرار: نفس المبلغ ونفس الاتجاه في حدود دقيقة.
/// بيستخدمه كارت الانتظار عشان مايرشّحش "تأكيد" على حركة شكلها مسجّلة،
/// وبيستخدمه كمان مسار الإشعارات قبل ما يضيف حاجة للانتظار.
class CaptureDup {
  static const int windowSeconds = 60;

  /// حركة مسجّلة أصلًا بنفس المبلغ والاتجاه في نفس الدقيقة؟
  static bool inLedger(List<Tx> tx, {required num amount, required bool isIn, required DateTime when}) {
    for (final t in tx) {
      if ((t.amt - amount).abs() > 0.005) continue;
      final sameDir = (t.type == 'income') == isIn;
      if (!sameDir) continue;
      final at = _whenOf(t);
      if (at == null) continue;
      if (at.difference(when).inSeconds.abs() <= windowSeconds) return true;
    }
    return false;
  }

  /// اقتراحين في نفس اللحظة بنفس المبلغ (رسالة + إشعار مثلًا).
  static bool inPending(List<BankSms> pend, BankSms b) {
    for (final p in pend) {
      if (identical(p, b)) continue;
      if ((p.total - b.total).abs() > 0.005) continue;
      if (p.isIn != b.isIn) continue;
      if (p.when.difference(b.when).inSeconds.abs() <= windowSeconds) return true;
    }
    return false;
  }

  static DateTime? _whenOf(Tx t) {
    if (t.t > 0) {
      return DateTime.fromMillisecondsSinceEpoch(t.t < 100000000000 ? t.t * 1000 : t.t);
    }
    final d = DateTime.tryParse(t.date);
    return d;
  }
}
