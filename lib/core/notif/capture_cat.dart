import '../models/models.dart';
import '../sms/bank_sms.dart';

/// اختيار بند للحركة الجاية من إشعار/رسالة من غير ما نخترع حاجة:
/// لو المستخدم سجّل قبل كده نفس التاجر أو نفس المصدر، بناخد البند الغالب.
/// لو مفيش تاريخ، بنرجّع null وبنسيبه يفتح شاشة المراجعة بدل ما نحط بند من عندنا.
class CaptureCat {
  /// البند الغالب لتاجر/جهة معيّنة، أو null لو مفيش تاريخ كفاية.
  static String? guess(List<Tx> tx, BankSms b, {int minHits = 1}) {
    final who = _key(b);
    if (who.isEmpty) return null;
    final counts = <String, int>{};
    for (final t in tx) {
      if (t.type != b.txType) continue;
      if (t.cat.isEmpty) continue;
      final k = _norm(t.payee.isNotEmpty ? t.payee : t.note);
      if (k.isEmpty) continue;
      if (!k.contains(who) && !who.contains(k)) continue;
      counts[t.cat] = (counts[t.cat] ?? 0) + 1;
    }
    if (counts.isEmpty) return null;
    final best = counts.entries.reduce((a, c) => c.value > a.value ? c : a);
    return best.value >= minHits ? best.key : null;
  }

  static String _key(BankSms b) {
    final raw = (b.party ?? '').isNotEmpty
        ? b.party!
        : ((b.terminal ?? '').isNotEmpty ? b.terminal! : (b.account ?? ''));
    return _norm(raw);
  }

  static String _norm(String s) {
    var out = s.trim().toLowerCase();
    const drop = ['شركة', 'مؤسسة', 'مطعم', 'فرع', 'company', 'ltd', 'llc', 'co.'];
    for (final d in drop) {
      out = out.replaceAll(d, ' ');
    }
    out = out.replaceAll(RegExp(r'[^\u0621-\u064Aa-z0-9 ]'), ' ');
    return out.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
