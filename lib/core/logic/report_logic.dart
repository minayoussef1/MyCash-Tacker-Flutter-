import 'dart:math' as math;

import '../models/models.dart';
import 'commit_logic.dart' show ymOf;
import 'finance.dart';
import '../i18n/names.dart';

class ReportRange {
  final DateTime s, e;
  final String si, ei, label;
  const ReportRange(this.s, this.e, this.si, this.ei, this.label);
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';


String monthName(int m, String lang) =>
    monthNames(lang, short: true)[(m - 1).clamp(0, 11).toInt()];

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
  final label = monthYearIn(b.s.month, b.s.year, lang);
  return ReportRange(b.s, b.e, b.si, b.ei, label);
}

ReportRange customReportRange(DateTime start, DateTime end, String lang) {
  final s = DateTime(start.year, start.month, start.day);
  final e = DateTime(end.year, end.month, end.day);
  if (e.isBefore(s)) throw ArgumentError('Report end is before its start');
  String label(DateTime d) => '${d.day} ${monthYearIn(d.month, d.year, lang)}';
  return ReportRange(s, e, _iso(s), _iso(e), '${label(s)} – ${label(e)}');
}

List<Tx> inRange(List<Tx> tx, ReportRange r) => [
      for (final t in tx)
        if (t.date.compareTo(r.si) >= 0 && t.date.compareTo(r.ei) <= 0) t
    ];

/// المصروفات حسب البند (الأكبر أولاً).
/// (268) العملية المقسومة بتتحسب بأجزائها: كل جزء على بنده.
List<MapEntry<String, num>> expenseByCat(List<Tx> l) {
  final m = <String, num>{};
  for (final t in l) {
    if (t.type != 'expense') continue;
    // (271) لو العملية بعملة غير الأساسية بنحوّل أجزاءها بنفس نسبة العملية
    final k = t.amt == 0 ? 1 : t.base / t.amt;
    for (final (cat, amt) in t.splitCats) {
      m[cat] = (m[cat] ?? 0) + amt * k;
    }
  }
  return m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

/// (268) المصروف حسب التاجر/المحل. اللي مالوش تاجر بيتجمع في سطر واحد فاضي.
List<MapEntry<String, num>> expenseByPayee(List<Tx> l) {
  final m = <String, num>{};
  for (final t in l) {
    if (t.type != 'expense') continue;
    final k = t.payee.trim();
    m[k] = (m[k] ?? 0) + t.base;
  }
  final e = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  return e;
}

/// (268) المصروف حسب الوسم. العملية اللي عليها وسوم بتتحسب في كل وسم منها.
List<MapEntry<String, num>> expenseByTag(List<Tx> l) {
  final m = <String, num>{};
  for (final t in l) {
    if (t.type != 'expense') continue;
    for (final g in t.tags) {
      final k = g.trim();
      if (k.isEmpty) continue;
      m[k] = (m[k] ?? 0) + t.base;
    }
  }
  return m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

/// (268) شهر في اتجاه السنة: دخل ومصروف.
class MonthTrend {
  final int m;
  final num income, expense;
  const MonthTrend(this.m, this.income, this.expense);
  num get net => income - expense;
}

/// (268) اتجاه 12 شهر لسنة كاملة، من الشهر 1 لـ12.
List<MonthTrend> yearTrend(List<Tx> l, int year) {
  final inc = List<num>.filled(12, 0), exp = List<num>.filled(12, 0);
  for (final t in l) {
    if (t.date.length < 7) continue;
    if (int.tryParse(t.date.substring(0, 4)) != year) continue;
    final m = (int.tryParse(t.date.substring(5, 7)) ?? 0) - 1;
    if (m < 0 || m > 11) continue;
    if (t.type == 'income' || t.type == 'repay') {
      inc[m] += t.base;
    } else if (t.type == 'expense') {
      exp[m] += t.base;
    }
  }
  return [for (var i = 0; i < 12; i++) MonthTrend(i + 1, inc[i], exp[i])];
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
      if (m >= 0 && m < 12) b[m].v += t.base;
    }
    return b;
  }
  if (mode == 'q') {
    final n = ((_dn(r.ei) - base + 1) / 7).ceil();
    final b = [for (var i = 0; i < n; i++) Bar('${i + 1}', 0)];
    for (final t in ex) {
      final k = ((_dn(t.date) - base) / 7).floor();
      if (k >= 0 && k < n) b[k].v += t.base;
    }
    return b;
  }
  if (mode == 'c') {
    final days = _dn(r.ei) - base + 1;
    final span = math.max(1, (days / 31).ceil());
    final out = [for (var i = 0; i < days; i += span) Bar('${i + 1}', 0)];
    for (final t in ex) {
      final day = _dn(t.date) - base;
      if (day >= 0 && day < days) out[day ~/ span].v += t.base;
    }
    return out;
  }
  final n = _dn(r.ei) - base + 1;
  final b = [for (var i = 0; i < n; i++) Bar('${i + 1}', 0)];
  for (final t in ex) {
    final k = _dn(t.date) - base;
    if (k >= 0 && k < n) b[k].v += t.base;
  }
  return b;
}

/// Seven contiguous bins: aggregate, never sample, so no expense day is lost.
List<double> expensePreview(ReportRange range, List<Tx> tx) {
  final first = _dn(range.si);
  final days = _dn(range.ei) - first + 1;
  final count = math.min(7, days);
  final out = List<double>.filled(count, 0);
  for (final t in tx) {
    if (t.type != 'expense') continue;
    final day = _dn(t.date) - first;
    if (day >= 0 && day < days) out[day * count ~/ days] += t.base;
  }
  return out;
}

num niceTop(num v) {
  final p = math.pow(10, (math.log(math.max(v, 1)) / math.ln10).floor()).toDouble();
  final u = p / 2;
  return math.max(u, (v / u).ceil() * u);
}

/// صافي الثروة عند نهاية آخر 6 شهور (بنفس معادلة النسخة القديمة)
List<(int, num)> netWorthPoints(AppData d, DateTime now) {
  // (505) القرض والالتزام بيتخزنوا «مستحق عليّا» موجب، فبيتخصموا هنا.
  final opens = d.wallets.fold<num>(0, (a, w) => a + (w.isOwed ? -w.open : w.open));
  final out = <(int, num)>[];
  for (var k = 5; k >= 0; k--) {
    final end = DateTime(now.year, now.month - k + 1, 0);
    final es = _iso(end);
    num v = 0;
    for (final t in d.tx) {
      if (t.date.isEmpty || t.date.compareTo(es) > 0 || t.type == 'transfer') continue;
      if (t.type == 'income' || t.type == 'repay') {
        v += t.base;
      } else if (t.type == 'expense' || t.type == 'loan' || t.type == 'payback' || t.type == 'borrow') {
        v -= t.base;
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
    g[k] = (e.$1 + 1, e.$2 + t.base);
  }
  final out = [for (final e in g.entries) InsightItem(e.key, e.value.$1, e.value.$2)]
    ..sort((a, b) => b.v.compareTo(a.v));
  return out.take(5).toList();
}

String ymKey(DateTime d) => ymOf(d);
