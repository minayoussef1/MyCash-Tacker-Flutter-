import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/logic/home_logic.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/util/format.dart';

// (389) تعريف واحد للالتزامات: المتاح وتوقع آخر الشهر على نفس الأساس.
// التستات بتقول العلاقة مش الأرقام: التوقع = المتاح − المتوقع صرفه باقي
// الشهر، والاشتراك المدفوع مابيحركش أي من الرقمين.

AppData _data({required bool withSub, required bool subPaid}) {
  final now = DateTime.now();
  String d(int back) => isoDay(DateTime(now.year, now.month, now.day - back));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(id: 'i', type: 'income', cat: 'مرتب', amt: 10000, note: '', date: d(10), t: 600, w: 'w'),
      Tx(id: 'e1', type: 'expense', cat: 'أكل', amt: 100, note: '', date: d(2), t: 700, w: 'w'),
      Tx(id: 'e2', type: 'expense', cat: 'أكل', amt: 100, note: '', date: d(1), t: 700, w: 'w'),
      Tx(id: 'e3', type: 'expense', cat: 'أكل', amt: 100, note: '', date: d(0), t: 700, w: 'w'),
      if (subPaid)
        Tx(
            id: 'sp',
            type: 'expense',
            cat: 'ترفيه',
            amt: 300,
            note: 'نتفليكس',
            date: d(5),
            t: 800,
            w: 'w',
            extra: const {'sub': 's1'}),
    ],
    wallets: const [Wallet(id: 'w', name: 'كاش', open: 0)],
    rest: {
      if (withSub)
        'subs': [
          {'id': 's1', 'name': 'نتفليكس', 'amt': 300, 'cycle': 'm', 'next': d(20), 'day': 5, 'cat': 'ترفيه'},
        ],
    },
  );
}

(num, num, Forecast, num) _figures(AppData d) {
  final now = DateTime.now();
  final per = periodOf(d.settings.startDay, now);
  final L = [
    for (final x in d.tx)
      if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
  ];
  final sm = sumsOf(L);
  final left = daysLeftIn(per, now);
  final fc = forecast(d, per, L, left, sm.bal, now);
  return (availableNow(d, now), fc.end, fc, left);
}

void main() {
  test('389 التوقع = المتاح − المتوقع صرفه باقي الشهر', () {
    final now = DateTime.now();
    if (now.day < 3) return;
    final d = _data(withSub: true, subPaid: false);
    final (avail, end, fc, left) = _figures(d);
    final per = periodOf(d.settings.startDay, now);
    final L = [
      for (final x in d.tx)
        if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
    ];
    final pace = avgVarSpendPerDay(L, per, now);
    final todaySp = [
      for (final x in L)
        if (x.type == 'expense' && x.date == isoDay(now)) x
    ].fold<num>(0, (a, x) => a + x.base);
    final projection =
        pace * (left - 1 > 0 ? left - 1 : 0) + (pace - todaySp > 0 ? pace - todaySp : 0);
    expect(fc.kind, 'ok');
    expect(end, closeTo(avail - projection, .001),
        reason: 'المتاح $avail والتوقع $end على أساسين مختلفين');
  });

  test('389 اشتراك مدفوع ما بيحركش المتاح ولا التوقع', () {
    final now = DateTime.now();
    if (now.day < 3) return;
    final paid = _figures(_data(withSub: true, subPaid: true));
    final noDef = _figures(_data(withSub: false, subPaid: true));
    expect(paid.$1, noDef.$1);
    expect(paid.$2, closeTo(noDef.$2, .001));
  });

  test('389 اشتراك لسه ما اتدفعش بيتخصم من الاتنين بنفس المقدار', () {
    final now = DateTime.now();
    if (now.day < 3) return;
    final unpaid = _figures(_data(withSub: true, subPaid: false));
    final noDef = _figures(_data(withSub: false, subPaid: false));
    expect(noDef.$1 - unpaid.$1, 300);
    expect(noDef.$2 - unpaid.$2, closeTo(300, .001));
  });
}
