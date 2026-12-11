import '../i18n/strings.dart';
import '../models/cats.dart';
import '../models/models.dart';
import '../util/format.dart';
import 'commit_logic.dart';
import 'debt_logic.dart';
import 'finance.dart';
import 'plan_logic.dart';

// =====================================================================
// توقع نهاية الشهر
// =====================================================================
class Forecast {
  /// need = لسه بيانات قليلة | ok = هيفضل معاك | short = مش هتكفي الالتزامات | run = هتخلص يوم كذا
  final String kind;
  final num avg, safe, end;
  final int day, month, daysBefore;
  const Forecast(this.kind, {this.avg = 0, this.safe = 0, this.end = 0, this.day = 0, this.month = 0, this.daysBefore = 0});
}

Forecast forecast(AppData d, Period p, List<Tx> L, int left, num hero, DateTime now) {
  final td = isoDay(now);
  final dim = (p.e.difference(p.s).inHours / 24).round() + 1;
  final el = dim - left + 1 < 1 ? 1 : dim - left + 1;
  final varTx = [
    for (final t in L)
      if (t.type == 'expense' && t.bill == null && t.extra['rec'] == null && t.extra['sub'] == null) t
  ];
  if (varTx.length < 3 || el < 2) return const Forecast('need');
  // (271) كل الأرقام بالعملة الأساسية
  final varSo = varTx.fold<num>(0, (a, t) => a + t.base);
  final todaySp =
      varTx.where((t) => t.date == td).fold<num>(0, (a, t) => a + t.base);
  final avg = varSo / el;
  final plan = PlanData.from(d.rest);
  final c = CommitData.from(d.rest);
  final bd = plan.bills.where((b) => !L.any((t) => t.bill == b.id)).fold<num>(0, (a, b) => a + b.amt);
  final pm = p.ei.substring(0, 7);
  final rc = c.recs
      .where((r) => r.type == 'expense' && !L.any((t) => t.extra['rec'] == r.id) && r.start.compareTo(pm) <= 0)
      .fold<num>(0, (a, r) => a + r.amt);
  final sb = c.subs.where((s) => s.next.compareTo(p.ei) <= 0).fold<num>(0, (a, s) => a + s.amt);
  final fixed = bd + rc + sb;
  final futureVar = avg * (left - 1 > 0 ? left - 1 : 0) + (avg - todaySp > 0 ? avg - todaySp : 0);
  final end = hero - fixed - futureVar;
  final safe = (hero - fixed) / left;
  final safe0 = safe > 0 ? safe : 0;
  if (end >= 0) return Forecast('ok', avg: avg, safe: safe0, end: end);
  final a2 = hero - fixed;
  if (a2 <= 0) return Forecast('short', avg: avg, safe: safe0);
  final days = (a2 / (avg > 1 ? avg : 1)).floor();
  final ro = DateTime(now.year, now.month, now.day + days);
  final before = left - 1 - days;
  return Forecast('run',
      avg: avg, safe: safe0, day: ro.day, month: ro.month, daysBefore: before > 0 ? before : 0);
}

// =====================================================================
// ملخص الأسبوع
// =====================================================================
class WeekSummary {
  final num cur, prev;
  final String? topCat;
  const WeekSummary(this.cur, this.prev, this.topCat);
}

WeekSummary? weekSummary(List<Tx> all, DateTime now) {
  if (all.isEmpty) return null;
  String d(int k) => isoDay(DateTime(now.year, now.month, now.day - k));
  final a0 = d(6), b0 = d(13), b1 = d(7), td = d(0);
  num cur = 0, prev = 0;
  final by = <String, num>{};
  for (final t in all) {
    if (t.type != 'expense') continue;
    if (t.date.compareTo(a0) >= 0 && t.date.compareTo(td) <= 0) {
      cur += t.base;
      by[t.cat] = (by[t.cat] ?? 0) + t.base;
    } else if (t.date.compareTo(b0) >= 0 && t.date.compareTo(b1) <= 0) {
      prev += t.base;
    }
  }
  String? top;
  num best = -1;
  by.forEach((k, v) {
    if (v > best) {
      best = v;
      top = k;
    }
  });
  return WeekSummary(cur, prev, top);
}

// =====================================================================
// نصيحة اليوم
// =====================================================================
class Tip {
  final String icon, text;
  const Tip(this.icon, this.text);
}

Tip getTip({
  required AppData d,
  required Tr tr,
  required Sums s,
  required num avail,
  required Period p,
  required List<Tx> L,
  required int left,
  required num tithe,
  required DateTime now,
}) {
  final t = tr.t;
  if (L.isEmpty) return Tip('👋', t('tip_start'));
  if (s.income <= 0) return Tip('📝', t('tip_income'));
  final plan = PlanData.from(d.rest);
  final spentBy = <String, num>{};
  for (final x in L) {
    if (x.type == 'expense') spentBy[x.cat] = (spentBy[x.cat] ?? 0) + x.base;
  }
  final ov = [for (final e in plan.budgets.entries) if ((spentBy[e.key] ?? 0) > e.value) e.key];
  if (ov.isNotEmpty) return Tip('🚧', t('tip_budget').replaceFirst('{c}', ov.map((k) => catLabel(k, tr.lang)).join(', ')));
  final td0 = isoDay(now);
  final lb = [
    for (final b in plan.bills)
      if (!billPaid(b, L) && billDueIso(b, p, d.settings.startDay).compareTo(td0) < 0) b.name
  ];
  if (lb.isNotEmpty) return Tip('⏰', t('tip_bill').replaceFirst('{c}', lb.join(', ')));

  final total = (p.e.difference(p.s).inHours / 24).round() + 1;
  final el = (total - left + 1) / total;
  final r = s.expense / s.income;
  final good = [
    Tip('✅', t('tip_good1')),
    Tip('💰', t('tip_good2')),
    Tip('📐', t('tip_good3')),
  ];
  List<Tip> pool;
  if (avail < 0) {
    pool = [Tip('🚨', t('tip_neg1')), Tip('⏳', t('tip_neg2')), Tip('✂️', t('tip_neg3'))];
  } else if (r > el + .15) {
    pool = [Tip('⚡', t('tip_fast1')), Tip('🎯', t('tip_fast2'))];
  } else if (r < .4 && el > .5) {
    pool = [Tip('🌱', t('tip_low')), ...good];
  } else {
    pool = [...good];
  }
  final top = spentBy.entries.isEmpty
      ? null
      : (spentBy.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first;
  if (top != null && s.expense > 0 && top.value / s.expense > .4) {
    pool.add(Tip('📊',
        t('tip_top').replaceFirst('{c}', catLabel(top.key, tr.lang)).replaceFirst('{p}', d2a('${(top.value / s.expense * 100).round()}'))));
  }
  if (openOf('borrow', d.tx).isNotEmpty) pool.add(Tip('⚖️', t('tip_debts')));
  if (openOf('loan', d.tx).isNotEmpty) pool.add(Tip('🤝', t('tip_loans')));
  if (avail >= 0 && tithe > 0) {
    pool.add(Tip('🙏', t('tip_tithe').replaceFirst('{a}', '${fmtNum(tithe.round())} ${d.settings.cur}'.trim())));
  }
  return pool[now.day % pool.length];
}
