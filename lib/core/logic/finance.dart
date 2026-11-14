import '../models/cats.dart';
import '../models/models.dart';

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// الشهر المالي (من يوم startDay لحد اليوم اللي قبل الشهر اللي بعده).
class Period {
  final DateTime s, e;
  final String si, ei;
  const Period(this.s, this.e, this.si, this.ei);
}

Period periodOf(int startDay, DateTime now, [int offset = 0]) {
  final sd = startDay.clamp(1, 30).toInt();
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

class Sums {
  num income = 0, expense = 0, loan = 0, repay = 0;
  num borrow = 0, payback = 0, save = 0, unsave = 0;
  num get bal => income + repay + borrow + unsave - expense - loan - payback - save;
}

Sums sumsOf(Iterable<Tx> list) {
  final r = Sums();
  for (final t in list) {
    switch (t.type) {
      case 'income':
        r.income += t.amt;
      case 'expense':
        r.expense += t.amt;
      case 'loan':
        r.loan += t.amt;
      case 'repay':
        r.repay += t.amt;
      case 'borrow':
        r.borrow += t.amt;
      case 'payback':
        r.payback += t.amt;
      case 'save':
        r.save += t.amt;
      case 'unsave':
        r.unsave += t.amt;
    }
  }
  return r;
}

num walletBalance(Wallet w, List<Tx> tx, String firstId) {
  num v = w.open;
  for (final t in tx) {
    if (t.type == 'transfer') {
      if (t.w == w.id) v -= t.amt;
      if (t.w2 == w.id) v += t.amt;
    } else if ((t.w ?? firstId) == w.id) {
      v += signOf(t.type) * t.amt;
    }
  }
  return v;
}

/// لو مفيش محافظ: رصيد الشهر الحالي. لو فيه: مجموع أرصدة المحافظ.
num totalBalance(AppData d, Sums period) {
  if (d.wallets.isEmpty) return period.bal;
  final first = d.wallets.first.id;
  return d.wallets.fold<num>(0, (a, w) => a + walletBalance(w, d.tx, first));
}

/// تقدير مبسط للسلف المستحقة: سلف - استرداد (الربط بكل سلفة على حدة في مرحلة الديون).
num outstandingLoans(List<Tx> tx) {
  num l = 0, r = 0;
  for (final t in tx) {
    if (t.type == 'loan') l += t.amt;
    if (t.type == 'repay') r += t.amt;
  }
  return l > r ? l - r : 0;
}

const _arDays = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
const _arMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];
const _enDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _enMonths = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];

String longDate(DateTime d, String lang) {
  final ar = lang != 'en';
  final wd = (ar ? _arDays : _enDays)[d.weekday - 1];
  final mo = (ar ? _arMonths : _enMonths)[d.month - 1];
  return ar ? '$wd ${d.day} $mo ${d.year}' : '$wd, $mo ${d.day}, ${d.year}';
}
