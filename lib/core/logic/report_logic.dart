import 'dart:math' as math;

import '../models/models.dart';
import 'commit_logic.dart' show ymOf;
import 'finance.dart';

class ReportRange {
  final DateTime s, e;
  final String si, ei, label;
  const ReportRange(this.s, this.e, this.si, this.ei, this.label);
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _arM = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
const _enM = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String monthName(int m, String lang) => (lang == 'en' ? _enM : _arM)[(m - 1).clamp(0, 11).toInt()];

/// نطاق التقرير: m = الشهر المالي، q = آخر 3 أشهر، y = السنة. label فاضي للـ q (الواجهة بتترجمه).
ReportRange reportRange(String mode, int off, int startDay, DateTime now, String lang) {
  if (mode == 'y') {
    final y = now.year + off;
    final s = DateTime(y, 1, 1), e = DateTime(y, 12, 31);
    return ReportRange(s, e, _iso(s), _iso(e), '$y');
  }
  final b = periodOf(startDay, now, off);
  if (mode == 'q') {
    final s = DateTime(b.s.year, b.s.month - 2, b.s.day);
    return ReportRange(s, b.e, _iso(s), b.ei, '');
  }
  const months = _arM;
  final label = lang == 'en'
      ? '${_enM[b.s.month - 1]} ${b.s.year}'
      : '${months[b.s.month - 1]} ${b.s.year}';
  return ReportRange(b.s, b.e, b.si, b.ei, label);
}

List<Tx> inRange(List<Tx> tx, ReportRange r) => [
      for (final t in tx)
        if (t.date.compareTo(r.si) >= 0 && t.date.compareTo(r.ei) <= 0) t
    ];

/// المصروفات حسب البند (الأكبر أولاً)
List<MapEntry<String, num>> expenseByCat(List<Tx> l) {
  final m = <String, num>{};
  for (final t in l) {
    if (t.type == 'expense') m[t.cat] = (m[t.cat] ?? 0) + t.amt;
  }
  return m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

class Bar {
  final String lab;
  num v;
  Bar(this.lab, this.v);
}

int _dn(String s) {
  final p = s.split('-');
  if (p.length < 3) return 0;
  return DateTime.utc(int.tryParse(p[0]) ?? 1970, int.tryParse(p[1]) ?? 1, int.tryParse(p[2]) ?? 1)
      .difference(DateTime.utc(1970))
      .inDays;
}

/// أعمدة المصروف: شهور (سنة) / أسابيع (3 أشهر) / أيام (شهر)
List<Bar> expenseBars(String mode, ReportRange r, List<Tx> l) {
  final ex = [for (final t in l) if (t.type == 'expense') t];
  final base = _dn(r.si);
  if (mode == 'y') {
    final b = [for (var i = 0; i < 12; i++) Bar('${i + 1}', 0)];
    for (final t in ex) {
      final m = (int.tryParse(t.date.length >= 7 ? t.date.substring(5, 7) : '') ?? 1) - 1;
      if (m >= 0 && m < 12) b[m].v += t.amt;
    }
    return b;
  }
  if (mode == 'q') {
    final n = ((_dn(r.ei) - base + 1) / 7).ceil();
    final b = [for (var i = 0; i < n; i++) Bar('${i + 1}', 0)];
    for (final t in ex) {
      final k = ((_dn(t.date) - base) / 7).floor();
      if (k >= 0 && k < n) b[k].v += t.amt;
    }
    return b;
  }
  final n = _dn(r.ei) - base + 1;
  final b = [for (var i = 0; i < n; i++) Bar('${i + 1}', 0)];
  for (final t in ex) {
    final k = _dn(t.date) - base;
    if (k >= 0 && k < n) b[k].v += t.amt;
  }
  return b;
}

num niceTop(num v) {
  final p = math.pow(10, (math.log(math.max(v, 1)) / math.ln10).floor()).toDouble();
  final u = p / 2;
  return math.max(u, (v / u).ceil() * u);
}

/// صافي الثروة عند نهاية آخر 6 شهور (بنفس معادلة النسخة القديمة)
List<(int, num)> netWorthPoints(AppData d, DateTime now) {
  final opens = d.wallets.fold<num>(0, (a, w) => a + w.open);
  final out = <(int, num)>[];
  for (var k = 5; k >= 0; k--) {
    final end = DateTime(now.year, now.month - k + 1, 0);
    final es = _iso(end);
    num v = 0;
    for (final t in d.tx) {
      if (t.date.isEmpty || t.date.compareTo(es) > 0 || t.type == 'transfer') continue;
      if (t.type == 'income' || t.type == 'repay') {
        v += t.amt;
      } else if (t.type == 'expense' || t.type == 'loan' || t.type == 'payback' || t.type == 'borrow') {
        v -= t.amt;
      }
    }
    out.add((end.month, opens + v));
  }
  return out;
}

class MonthCmp {
  final int month;
  final num income, expense;
  final bool cur;
  const MonthCmp(this.month, this.income, this.expense, this.cur);
}

List<MonthCmp> monthCompare(AppData d, DateTime now) {
  final out = <MonthCmp>[];
  for (var o = -5; o <= 0; o++) {
    final p = periodOf(d.settings.startDay, now, o);
    final s = sumsOf([
      for (final t in d.tx)
        if (t.date.compareTo(p.si) >= 0 && t.date.compareTo(p.ei) <= 0) t
    ]);
    out.add(MonthCmp(p.s.month, s.income, s.expense, o == 0));
  }
  return out;
}

class InsightItem {
  final String name;
  final int n;
  final num v;
  const InsightItem(this.name, this.n, this.v);
}

/// أكتر 5 حاجات بتصرف عليها (بالوصف أو بالبند)
List<InsightItem> topItems(List<Tx> l) {
  final g = <String, (int, num)>{};
  for (final t in l) {
    if (t.type != 'expense') continue;
    final k = t.note.trim().isNotEmpty ? t.note.trim() : t.cat;
    final e = g[k] ?? (0, 0);
    g[k] = (e.$1 + 1, e.$2 + t.amt);
  }
  final out = [for (final e in g.entries) InsightItem(e.key, e.value.$1, e.value.$2)]
    ..sort((a, b) => b.v.compareTo(a.v));
  return out.take(5).toList();
}

String ymKey(DateTime d) => ymOf(d);
