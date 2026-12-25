import '../models/models.dart';

/// سلفة (loan) أو دين (borrow) لسه فيه متبقي.
class OpenItem {
  final Tx tx;
  final num rem;
  const OpenItem(this.tx, this.rem);

  num get paid => tx.amt - rem;

  String? get due {
    final v = tx.extra['due'];
    return v is String && v.isNotEmpty ? v : null;
  }
}

Map<String, num> _repaidMap(List<Tx> tx) {
  final m = <String, num>{};
  for (final t in tx) {
    if ((t.type == 'repay' || t.type == 'payback') && t.ref != null) {
      m[t.ref!] = (m[t.ref!] ?? 0) + t.amt;
    }
  }
  return m;
}

/// المتبقي من سلفة/دين بعد خصم السداد المربوط بيه (ref)
num remaining(Tx l, List<Tx> tx) {
  num r = 0;
  for (final t in tx) {
    if ((t.type == 'repay' || t.type == 'payback') && t.ref == l.id) r += t.amt;
  }
  return l.amt - r;
}

/// السلف (loan) أو الديون (borrow) المفتوحة، الأقدم أولاً
List<OpenItem> openOf(String type, List<Tx> tx) {
  final m = _repaidMap(tx);
  final out = <OpenItem>[];
  for (final t in tx) {
    if (t.type != type) continue;
    final rem = t.amt - (m[t.id] ?? 0);
    if (rem > 0.001) out.add(OpenItem(t, rem));
  }
  out.sort((a, b) => a.tx.date.compareTo(b.tx.date));
  return out;
}

num sumRem(List<OpenItem> l) => l.fold<num>(0, (v, e) => v + e.rem);

/// (548) صافي الديون: اللي ليك (loan) ناقص اللي عليك (borrow).
/// موجب = ليك أكتر، سالب = عليك أكتر.
num debtsNetOf(List<Tx> tx) =>
    sumRem(openOf('loan', tx)) - sumRem(openOf('borrow', tx));
