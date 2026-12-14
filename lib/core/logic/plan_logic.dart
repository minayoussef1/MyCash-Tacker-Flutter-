import '../i18n/strings.dart';
import '../models/cats.dart';
import '../models/models.dart';
import 'finance.dart';

num _n(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);

/// فاتورة ثابتة شهرية (نفس شكل النسخة القديمة: id, name, amt, day)
class Bill {
  final String id, name;
  final num amt;
  final int day;
  const Bill(this.id, this.name, this.amt, this.day);

  factory Bill.fromJson(Map<String, dynamic> j) =>
      Bill('${j['id']}', '${j['name'] ?? ''}', _n(j['amt']), _n(j['day']).toInt());

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'amt': amt, 'day': day};
}

/// هدف ادخار (id, name, target, ...). اللي اتدخّر بيتحسب من المعاملات.
class Goal {
  final String id, name;
  final num target;
  final Map<String, dynamic> extra;
  const Goal(this.id, this.name, this.target, [this.extra = const {}]);

  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
        '${j['id']}',
        '${j['name'] ?? ''}',
        _n(j['target']),
        restOf(j, {'id', 'name', 'target'}),
      );

  Map<String, dynamic> toJson() => {...extra, 'id': id, 'name': name, 'target': target};
}

class PlanData {
  final Map<String, num> budgets;
  final List<Bill> bills;
  final List<Goal> goals;
  const PlanData(this.budgets, this.bills, this.goals);

  factory PlanData.from(Map<String, dynamic> rest) {
    final b = rest['budgets'];
    final budgets = <String, num>{};
    if (b is Map) {
      for (final e in b.entries) {
        final v = _n(e.value);
        if (v > 0) budgets['${e.key}'] = v;
      }
    }
    List<T> list<T>(dynamic v, T Function(Map<String, dynamic>) f) => v is List
        ? [for (final m in v) if (m is Map) f(Map<String, dynamic>.from(m))]
        : <T>[];
    return PlanData(budgets, list(rest['bills'], Bill.fromJson), list(rest['goals'], Goal.fromJson));
  }
}

num goalSaved(Goal g, List<Tx> tx) {
  num s = 0;
  for (final t in tx) {
    if (t.goal != g.id) continue;
    if (t.type == 'save') s += t.base; // (271) الأساسية
    if (t.type == 'unsave') s -= t.base;
  }
  return s;
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// تاريخ استحقاق الفاتورة داخل الشهر المالي
String billDueIso(Bill b, Period p, int startDay) {
  // (305) نفس منطق periodOf: 31 معناها آخر يوم في الشهر، مش 30.
  final sd = startDay.clamp(1, 31).toInt();
  final y = p.s.year;
  final m = p.s.month + (b.day < sd ? 1 : 0);
  // (308) فاتورة يومها 31 في شهر 30 يوم: موعدها آخر يوم في الشهر (30)،
  // مش 1 الشهر اللي بعده زي ما كان DateTime بيعمل.
  final dim = DateTime(y, m + 1, 0).day;
  final day = b.day.clamp(1, dim);
  return _iso(DateTime(y, m, day));
}

bool billPaid(Bill b, List<Tx> month) => month.any((x) => x.bill == b.id);

/// تنبيه الميزانية بعد تسجيل مصروف (بنفس منطق النسخة القديمة)
String? budgetWarning(AppData d, Tr tr, String type, String cat) {
  if (type != 'expense') return null;
  final lim = PlanData.from(d.rest).budgets[cat];
  if (lim == null) return null;
  final per = periodOf(d.settings.startDay, DateTime.now());
  num sp = 0;
  for (final x in d.tx) {
    if (x.type == 'expense' &&
        x.cat == cat &&
        x.date.compareTo(per.si) >= 0 &&
        x.date.compareTo(per.ei) <= 0) {
      final b = baseOrNull(x);
      if (b != null) sp += b;
    }
  }
  if (sp > lim) return tr.t('bud_over').replaceFirst('{c}', catLabel(cat, tr.lang));
  if (sp >= lim * .8) return tr.t('bud_near').replaceFirst('{c}', catLabel(cat, tr.lang));
  return null;
}
