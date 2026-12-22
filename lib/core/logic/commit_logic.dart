import '../models/models.dart';
import 'finance.dart';
import 'plan_logic.dart';
import '../i18n/names.dart';

num _n(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);
String _s(dynamic v) => v == null ? '' : '$v';

String _pad(int v) => v.toString().padLeft(2, '0');
String ymOf(DateTime d) => '${d.year}-${_pad(d.month)}';
String isoOf(int y, int m, int d) => '${y.toString().padLeft(4, '0')}-${_pad(m)}-${_pad(d)}';

/// عملية متكررة شهريًا (مرتب، إيجار...). نفس شكل النسخة القديمة.
class RecItem {
  final String id, type, cat, name, start, last;
  final String? w;
  final num amt;
  final int day;
  final Map<String, dynamic> extra;
  const RecItem(this.id, this.type, this.cat, this.name, this.amt, this.day, this.start,
      {this.last = '', this.w, this.extra = const {}});

  static const _k = {'id', 'type', 'cat', 'name', 'amt', 'day', 'start', 'last', 'w'};

  factory RecItem.fromJson(Map<String, dynamic> j) => RecItem(
        _s(j['id']), _s(j['type']).isEmpty ? 'expense' : _s(j['type']), _s(j['cat']),
        _s(j['name']), _n(j['amt']), _n(j['day']).toInt(), _s(j['start']),
        last: _s(j['last']), w: j['w'] == null ? null : _s(j['w']), extra: restOf(j, _k),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'id': id, 'type': type, 'cat': cat, 'name': name, 'amt': amt, 'day': day,
        'start': start,
        if (last.isNotEmpty) 'last': last,
        if (w != null) 'w': w,
      };
}

/// جمعية: قسط شهري، عدد شهور، دورك، أيدي، أول شهر.
class Gam {
  final String id, name, start;
  final String? w;
  final num amt;
  final int months, turn, hands;
  final Map<String, dynamic> extra;
  const Gam(this.id, this.name, this.amt, this.months, this.turn, this.hands, this.start,
      {this.w, this.extra = const {}});

  static const _k = {'id', 'name', 'amt', 'months', 'turn', 'hands', 'start', 'w'};

  factory Gam.fromJson(Map<String, dynamic> j) => Gam(
        _s(j['id']), _s(j['name']), _n(j['amt']), _n(j['months']).toInt(),
        _n(j['turn']).toInt(), _n(j['hands']).toInt() < 1 ? 1 : _n(j['hands']).toInt(),
        _s(j['start']), w: j['w'] == null ? null : _s(j['w']), extra: restOf(j, _k),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'id': id, 'name': name, 'amt': amt, 'months': months, 'turn': turn,
        'hands': hands, 'start': start,
        if (w != null) 'w': w,
      };

  num get pay => amt * hands;
  num get pool => amt * months * hands;
}

/// اشتراك (نتفليكس...): شهري أو سنوي.
class Sub {
  final String id, name, cycle, next, cat;
  final int day;
  final num amt;
  final Map<String, dynamic> extra;
  const Sub(this.id, this.name, this.amt, this.cycle, this.next, this.day, this.cat,
      {this.extra = const {}});

  static const _k = {'id', 'name', 'amt', 'cycle', 'next', 'day', 'cat'};

  factory Sub.fromJson(Map<String, dynamic> j) => Sub(
        _s(j['id']), _s(j['name']), _n(j['amt']), _s(j['cycle']) == 'y' ? 'y' : 'm',
        _s(j['next']), _n(j['day']).toInt(), _s(j['cat']).isEmpty ? 'ترفيه' : _s(j['cat']),
        extra: restOf(j, _k),
      );

  Map<String, dynamic> toJson() => {
        ...extra,
        'id': id, 'name': name, 'amt': amt, 'cycle': cycle, 'next': next,
        'day': day, 'cat': cat,
      };

  num get monthly => cycle == 'y' ? amt / 12 : amt;
}

class CommitData {
  final List<RecItem> recs;
  final List<Gam> gams;
  final List<Sub> subs;
  const CommitData(this.recs, this.gams, this.subs);

  factory CommitData.from(Map<String, dynamic> rest) {
    List<T> list<T>(dynamic v, T Function(Map<String, dynamic>) f) => v is List
        ? [for (final m in v) if (m is Map) f(Map<String, dynamic>.from(m))]
        : <T>[];
    return CommitData(list(rest['rec'], RecItem.fromJson), list(rest['gams'], Gam.fromJson),
        list(rest['subs'], Sub.fromJson));
  }
}

// ---------- الجمعيات ----------
List<String> gamMonths(Gam g, DateTime now) {
  final p = (g.start.isEmpty ? ymOf(now) : g.start).split('-');
  final y = int.tryParse(p[0]) ?? now.year;
  final m = int.tryParse(p.length > 1 ? p[1] : '') ?? now.month;
  return [for (var i = 0; i < g.months; i++) ymOf(DateTime(y, m + i, 1))];
}

bool gamPaidOf(Gam g, String ym, List<Tx> tx) => tx.any((t) =>
    t.type == 'save' && t.extra['gam'] == g.id && t.extra['gm'] == ym);

bool gamGot(Gam g, List<Tx> tx) =>
    tx.any((t) => t.type == 'unsave' && t.extra['gam'] == g.id);

/// أول شهر مستحق ولسه ماتدفعش
String? gamNextMonth(Gam g, List<Tx> tx, DateTime now) {
  final cur = ymOf(now);
  for (final m in gamMonths(g, now)) {
    if (m.compareTo(cur) <= 0 && !gamPaidOf(g, m, tx)) return m;
  }
  return null;
}

num gamDueNow(List<Gam> gams, List<Tx> tx, DateTime now) =>
    gams.fold<num>(0, (a, g) => a + (gamNextMonth(g, tx, now) != null ? g.pay : 0));


String monthLabel(String ym, String lang) {
  final p = ym.split('-');
  if (p.length < 2) return ym;
  final m = (int.tryParse(p[1]) ?? 1).clamp(1, 12).toInt();
  return monthYearIn(m, p[0], lang);
}

// ---------- الاشتراكات ----------
String addCycle(String iso, String cycle, int day) {
  final p = iso.split('-');
  var y = int.tryParse(p[0]) ?? DateTime.now().year;
  var m = int.tryParse(p.length > 1 ? p[1] : '') ?? 1;
  final d0 = int.tryParse(p.length > 2 ? p[2] : '') ?? 1;
  if (cycle == 'y') {
    y += 1;
  } else {
    m += 1;
    if (m > 12) {
      m = 1;
      y += 1;
    }
  }
  final dim = DateTime(y, m + 1, 0).day;
  final dd = day > 0 ? day : d0;
  return isoOf(y, m, dd < dim ? dd : dim);
}

int daysTo(String iso) {
  // (529v) بناخد أول ١٠ حروف بس (YYYY-MM-DD): لو النص جايب معاه وقت
  // («2026-12-22T00:00:00.000») اليوم كان بيتقرا غلط كـ1، فالتجديد بكرة
  // كان بيطلع «فات».
  final p = iso.length >= 10 ? iso.substring(0, 10).split('-') : iso.split('-');
  if (p.length < 3) return 9999;
  final d = DateTime(int.tryParse(p[0]) ?? 0, int.tryParse(p[1]) ?? 1, int.tryParse(p[2]) ?? 1);
  final n = DateTime.now();
  return (d.difference(DateTime(n.year, n.month, n.day)).inHours / 24).round();
}

// ---------- المصاريف الثابتة ----------
class FixedItem {
  final String name, icon;
  final num amt;
  final String day;
  const FixedItem(this.name, this.icon, this.amt, this.day);
}

class FixedSummary {
  final List<FixedItem> items;
  final num total;
  final int? pct;
  const FixedSummary(this.items, this.total, this.pct);
}

/// المبلغ الشهري المعادل لعملية متكررة: المرتب الأسبوعي x 52/12 والأسبوعين x 26/12
num monthlyOf(RecItem r) {
  final f = r.extra['freq'];
  if (f == 'w') return r.amt * 52 / 12;
  if (f == 'b') return r.amt * 26 / 12;
  return r.amt;
}

FixedSummary fixedSummary(AppData d) {
  final plan = PlanData.from(d.rest);
  final c = CommitData.from(d.rest);
  final items = <FixedItem>[
    for (final b in plan.bills) FixedItem(b.name, '🧾', b.amt, '${b.day}'),
    for (final r in c.recs)
      if (r.type == 'expense') FixedItem(r.name, '🔁', r.amt, '${r.day}'),
    for (final s in c.subs)
      FixedItem(s.name, '📺', s.monthly, s.next.length >= 10 ? s.next.substring(8, 10) : '${s.day}'),
  ]..sort((a, b) => b.amt.compareTo(a.amt));
  final total = items.fold<num>(0, (v, x) => v + x.amt);
  final recInc = c.recs.where((r) => r.type == 'income').fold<num>(0, (v, r) => v + monthlyOf(r));
  final now = DateTime.now();
  num incomeOf(Period p) => sumsOf(d.tx.where((t) => t.date.compareTo(p.si) >= 0 && t.date.compareTo(p.ei) <= 0)).income;
  final base = [recInc, incomeOf(periodOf(d.settings.startDay, now, -1)), incomeOf(periodOf(d.settings.startDay, now))]
      .reduce((a, b) => a > b ? a : b);
  return FixedSummary(items, total, base > 0 ? (total / base * 100).round() : null);
}
