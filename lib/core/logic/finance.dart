import '../models/cats.dart';
import '../models/models.dart';
import '../i18n/names.dart';
import 'plan_logic.dart';
import 'commit_logic.dart';
import 'debt_logic.dart';

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// الشهر المالي (من يوم startDay لحد اليوم اللي قبل الشهر اللي بعده).
class Period {
  final DateTime s, e;
  final String si, ei;
  const Period(this.s, this.e, this.si, this.ei);
}

Period periodOf(int startDay, DateTime now, [int offset = 0]) {
  // (305) 31 = آخر يوم في الشهر فعلاً: الشهور اللي 31 يوم تبدأ 31، والباقي بيتقصّر لطوله.
  final sd = startDay.clamp(1, 31).toInt();
  DateTime monthStart(int y, int m) {
    final dim = DateTime(y, m + 1, 0).day;
    return DateTime(y, m, sd < dim ? sd : dim);
  }

  var m = now.month;
  if (now.day < monthStart(now.year, now.month).day) m--;
  final s = monthStart(now.year, m + offset);
  final next = monthStart(now.year, m + offset + 1);
  final e = DateTime(next.year, next.month, next.day - 1);
  return Period(s, e, _iso(s), _iso(e));
}

int daysLeftIn(Period p, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final v = (p.e.difference(today).inHours / 24).round() + 1;
  return v < 1 ? 1 : v;
}

/// (271) العملات: المحفظة ممكن تبقى بعملة غير الأساسية.
/// العملة الفاضية = العملة الأساسية في الإعدادات (جنيه افتراضيًا).
/// الأسعار محفوظة في rest['rates'] كـ {كود العملة: كام جنيه للوحدة}.
Map<String, num> ratesOf(AppData d) {
  final r = d.rest['rates'];
  if (r is! Map) return const {};
  final out = <String, num>{};
  r.forEach((k, v) {
    final n = v is num ? v : num.tryParse('$v');
    if (n != null && n > 0) out['$k'] = n;
  });
  return out;
}

/// سعر العملة بالعملة الأساسية. 1 للأساسية، و0 لو مفيش سعر متسجل.
num rateOf(AppData d, String cur) =>
    cur.isEmpty ? 1 : (ratesOf(d)[cur] ?? 0);

String walletCurOf(AppData d, String? id) {
  if (id == null || id.isEmpty) return '';
  for (final w in d.wallets) {
    if (w.id == id) return w.cur;
  }
  return '';
}

/// العملات الأجنبية المستخدمة في المحافظ، مرتّبة.
List<String> foreignCurs(AppData d) {
  final s = <String>{for (final w in d.wallets) if (w.cur.isNotEmpty) w.cur};
  final l = s.toList()..sort();
  return l;
}

/// عمليات مش داخلة في الإجمالي لأن عملتها مالهاش سعر متسجل.
int unconvertedCount(Iterable<Tx> list) {
  var n = 0;
  for (final t in list) {
    if (t.cur.isNotEmpty && t.amtBase == null) n++;
  }
  return n;
}

/// أرصدة المحافظ الأجنبية بعملاتها: {'USD': 120}.
Map<String, num> foreignBalances(AppData d) {
  final m = <String, num>{};
  for (final w in d.wallets) {
    if (w.cur.isEmpty) continue;
    m[w.cur] = (m[w.cur] ?? 0) + walletBalance(w, d.tx);
  }
  return m;
}

class Sums {
  num income = 0, expense = 0, loan = 0, repay = 0;
  num borrow = 0, payback = 0, save = 0, unsave = 0;
  num get bal => income + repay + borrow + unsave - expense - loan - payback - save;
}

/// (271) المجاميع بالعملة الأساسية: العملية الأجنبية بتتحسب بقيمتها الأساسية
/// (المبلغ × السعر وقت التسجيل)، ولو مفيش سعر ليها بتتساب برة المجموع خالص
/// بدل ما تتجمع على الجنيه بالغلط.
Sums sumsOf(Iterable<Tx> list) {
  final r = Sums();
  for (final t in list) {
    if (t.cur.isNotEmpty && t.amtBase == null) continue;
    final v = t.base;
    switch (t.type) {
      case 'income':
        r.income += v;
      case 'expense':
        r.expense += v;
      case 'loan':
        r.loan += v;
      case 'repay':
        r.repay += v;
      case 'borrow':
        r.borrow += v;
      case 'payback':
        r.payback += v;
      case 'save':
        r.save += v;
      case 'unsave':
        r.unsave += v;
    }
  }
  return r;
}

/// (283) مطابقة بالظبط: العملية بتنتمي للمحفظة اللي معرّفها متسجل فيها وبس.
/// قبل كده كانت `t.w ?? firstId`، فكل عملية من غير محفظة كانت بتتحسب على
/// المحفظة الأولى، وأي معرّف لمحفظة اتشالت كان بيختفي من كل الأرصدة.
/// معرّف فاضي ('') = العملية في السجل بس، مش على أي محفظة.
num walletBalance(Wallet w, List<Tx> tx) {
  num v = w.open;
  for (final t in tx) {
    if (t.type == 'transfer') {
      if (t.w == w.id) v -= t.amt;
      if (t.w2 == w.id) v += t.amt;
    } else if (t.w == w.id) {
      v += signOf(t.type) * t.base;
    }
  }
  return v;
}

/// (283) المبلغ اللي بيدخل في أي مجموع بالعملة الأساسية: القيمة الأساسية لو
/// العملية أجنبية ومعاها سعر، وإلا المبلغ زي ما هو. null = مش داخلة في المجموع
/// (أجنبية بدون سعر) — بتتعرض في القوائم بعلامة «بدون سعر» بدل ما تتجمع غلط.
num? baseOrNull(Tx t) {
  if (t.cur.isNotEmpty && t.amtBase == null) return null;
  return t.base;
}

/// (283) صافي مجموعة عمليات بالعملة الأساسية، بنفس قاعدة [sumsOf]:
/// العملية الأجنبية اللي مالهاش سعر بتتساب برة بدل ما تتجمع على الجنيه.
num netOf(Iterable<Tx> list) {
  num v = 0;
  for (final t in list) {
    if (t.cur.isNotEmpty && t.amtBase == null) continue;
    v += signOf(t.type) * t.base;
  }
  return v;
}

/// لو مفيش محافظ: رصيد الشهر الحالي. لو فيه: مجموع أرصدة المحافظ.
/// (271) الإجمالي بالعملة الأساسية: المحفظة الأجنبية بتتحوّل بسعرها الحالي،
/// واللي مالهاش سعر بتتساب برة الرقم (وبتتعرض لوحدها في foreignBalances).
num totalBalance(AppData d, Sums period) {
  if (d.wallets.isEmpty) return period.bal;
  num v = 0;
  for (final w in d.wallets) {
    final b = walletBalance(w, d.tx);
    if (w.cur.isEmpty) {
      v += b;
    } else {
      final r = rateOf(d, w.cur);
      if (r > 0) v += b * r;
    }
  }
  return v;
}

/// تقدير مبسط للسلف المستحقة: سلف - استرداد (الربط بكل سلفة على حدة في مرحلة الديون).
num outstandingLoans(List<Tx> tx) {
  num l = 0, r = 0;
  for (final t in tx) {
    final b = baseOrNull(t);
    if (b == null) continue;
    if (t.type == 'loan') l += b;
    if (t.type == 'repay') r += b;
  }
  return l > r ? l - r : 0;
}


String longDate(DateTime d, String lang) => longDateIn(d, lang);

/// (378) يوم وشهر من غير سنة.
String dayMonth(DateTime d, String lang) => dayMonthIn(d, lang);

/// (379) حالة الرقم اليومي: عادي، مفيش حاجة النهارده، أو آخر يوم في الشهر.
enum DailyState { ok, nothing, lastDay, short }

/// (379) «يكفي كام يوم»: المتاح ÷ متوسط الصرف اليومي الفعلي.
///
/// النافذة ٣٠ يوم: طويلة كفاية إن أسبوع غالي أو رخيص ما يقلبش الرقم، وقصيرة
/// كفاية إن الشهر اللي فات ما يمسكش الرقم لشهور. مفيش صرف في النافذة = مفيش
/// تقدير (null) بدل قسمة على صفر.
int? runwayDays(num available, num avgDailySpend) {
  if (available <= 0 || avgDailySpend <= 0) return null;
  return (available / avgDailySpend).floor();
}

/// متوسط الصرف اليومي على آخر [days] يوم (المصروف بس، من غير الدخل).
num avgDailySpend(Iterable<Tx> tx, DateTime now, {int days = 30}) {
  final from = DateTime(now.year, now.month, now.day)
      .subtract(Duration(days: days - 1));
  var sum = 0.0;
  for (final t in tx) {
    if (t.type != 'expense') continue;
    final d = DateTime.tryParse(t.date);
    if (d == null || d.isBefore(from)) continue;
    sum += t.amt;
  }
  return sum / days;
}

/// الرقم اليومي في الرئيسية: المتاح ÷ الأيام الفاضلة.
///
/// قاعدتين مالهمش استثناء، لأن كل واحدة منهم بتطلع رقم بيضحك لو اتسابت:
/// - المتاح سالب: الكارت بيوري النقص نفسه (المتاح بالسالب) مش صفر ولا
///   «مفيش حاجة النهارده» — اللي ناقص ٦٥٠ لازم يشوف الـ٦٥٠.
/// - الأيام الفاضلة صفر (آخر يوم في الشهر): المتاح كله هو رقم النهارده،
///   مش قسمة على صفر.
(num, DailyState) dailyAllowance(num available, int daysLeft) {
  if (available < 0) return (available, DailyState.short);
  if (daysLeft <= 0) return (available, DailyState.lastDay);
  return (available / daysLeft, DailyState.ok);
}

/// (379) «المتاح» بنفس حساب الرئيسية بالظبط: رصيد الشهر − الديون − الفواتير
/// الجاية. أي حساب تاني هنا كان هيخلي الكارت والتنبيه يتكلموا بأرقام مختلفة.
num availableNow(AppData d, DateTime now) {
  final per = periodOf(d.settings.startDay, now);
  final L = [
    for (final x in d.tx)
      if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
  ];
  final sm = sumsOf(L);
  final plan = PlanData.from(d.rest);
  final unpaid = [for (final b in plan.bills) if (!billPaid(b, L)) b];
  final billsDue = unpaid.fold<num>(0, (v, b) => v + b.amt) +
      gamDueNow(CommitData.from(d.rest).gams, d.tx, now);
  final debtOut = sumRem(openOf('borrow', d.tx));
  return sm.bal - debtOut - billsDue;
}
