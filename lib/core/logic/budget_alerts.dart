import '../i18n/strings.dart';
import '../models/cats.dart';
import '../models/models.dart';
import '../util/format.dart';
import 'finance.dart';
import 'plan_logic.dart';

/// تنبيه ميزانية واحد: بند + مستواه (قرب / تعدّى) + اللي اتصرف + الحد
class BudgetAlert {
  final String cat, level;
  final num spent, limit;
  const BudgetAlert(this.cat, this.level, this.spent, this.limit);
  String get key => '$cat|$level';
}

/// نتيجة فحص الميزانيات: التنبيهات الجديدة + اللي لازم يتخزن عشان مايتكررش
class BudgetScan {
  final String period;
  final List<BudgetAlert> fresh;
  final Map<String, dynamic> store;
  const BudgetScan(this.period, this.fresh, this.store);
}

/// بيقارن مصروف الشهر المالي الحالي بحدود الميزانيات.
/// كل بند بيطلع تنبيه واحد لكل مستوى في الشهر: ٨٠٪ (قرب) وبعدين تعدّى.
/// اللي اتبعت بيتخزن في rest['budAlerts'] بمفتاح الشهر، فأول ما الشهر يتغير بيرجع يبدأ.
BudgetScan scanBudgets(AppData d, {DateTime? now}) {
  final t0 = now ?? DateTime.now();
  final per = periodOf(d.settings.startDay, t0);
  final budgets = PlanData.from(d.rest).budgets;
  final prev = d.rest['budAlerts'];
  final old = prev is Map ? Map<String, dynamic>.from(prev) : <String, dynamic>{};
  final sent = <String>{
    if ('${old['per']}' == per.si && old['k'] is List)
      for (final k in old['k'] as List) '$k'
  };
  final keys = <String>[...sent];

  final spent = <String, num>{};
  for (final x in d.tx) {
    if (x.type != 'expense') continue;
    if (x.date.compareTo(per.si) < 0 || x.date.compareTo(per.ei) > 0) continue;
    spent[x.cat] = (spent[x.cat] ?? 0) + x.base; // (271) الأساسية
  }

  final fresh = <BudgetAlert>[];
  budgets.forEach((cat, lim) {
    if (lim <= 0) return;
    final sp = spent[cat] ?? 0;
    if (sp > lim) {
      if (!sent.contains('$cat|over')) {
        fresh.add(BudgetAlert(cat, 'over', sp, lim));
        keys.add('$cat|over');
      }
      // لو اتعدّى خلاص، مفيش معنى لتنبيه "قرب" بعد كده في نفس الشهر
      if (!sent.contains('$cat|near')) keys.add('$cat|near');
    } else if (sp >= lim * .8 && !sent.contains('$cat|near')) {
      fresh.add(BudgetAlert(cat, 'near', sp, lim));
      keys.add('$cat|near');
    }
  });

  return BudgetScan(per.si, fresh, {'per': per.si, 'k': keys});
}

String budgetAlertTitle(Tr tr) => tr.t('bud_notif_title');

String budgetAlertBody(Tr tr, BudgetAlert a, String cur) => tr
    .t(a.level == 'over' ? 'bud_notif_over' : 'bud_notif_near')
    .replaceFirst('{c}', catLabel(a.cat, tr.lang))
    .replaceFirst('{s}', fmtNum(a.spent.round()))
    .replaceFirst('{l}', fmtNum(a.limit.round()))
    .replaceFirst('{cur}', cur);
