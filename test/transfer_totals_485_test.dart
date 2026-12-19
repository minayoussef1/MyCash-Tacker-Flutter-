// (485) التحويل بين المحافظ: بيحرّك المحفظتين بس، ومابيدخلش في أي مجموع صرف
// ولا في الرصيد الكلي، ولا في صافي اليوم.
//   flutter test test/transfer_totals_485_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/models/cats.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/util/format.dart';

AppData _d({String? w2 = 'w2', bool withTransfer = true}) {
  final d0 = isoDay(DateTime.now());
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(id: 'e1', type: 'expense', cat: 'أكل', note: 'أكل', amt: 50, date: d0, t: 700, w: 'w1'),
      Tx(id: 'e2', type: 'expense', cat: 'مواصلات', note: 'مواصلات', amt: 46, date: d0, t: 710, w: 'w1'),
      Tx(id: 'i1', type: 'income', cat: 'مرتب', note: 'مرتب', amt: 300, date: d0, t: 720, w: 'w1'),
      if (withTransfer)
        Tx(id: 't1', type: 'transfer', amt: 96, date: d0, t: 656, w: 'w1', w2: w2),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'Cash', open: 1000),
      Wallet(id: 'w2', name: 'Bank', open: 500),
    ],
    rest: const {'tourDone': true},
  );
}

void main() {
  test('485 التحويل ما بيغيّرش أي مجموع صرف ولا الرصيد الكلي', () {
    final before = _d(withTransfer: false);
    final after = _d();
    final sBefore = sumsOf(before.tx);
    final sAfter = sumsOf(after.tx);

    // المجاميع: المصروف والدخل وصافي الشهر زي ما هما
    expect(sAfter.expense, sBefore.expense);
    expect(sAfter.income, sBefore.income);
    expect(sAfter.bal, sBefore.bal);

    // صافي اليوم (اللي بيتكتب في السجل والويدجت) مابيتغيرش
    expect(netOf(after.tx), netOf(before.tx));

    // الرصيد الكلي ثابت
    expect(totalBalance(after, sAfter), totalBalance(before, sBefore));

    // المحفظتين اتحركوا: المصدر نقص ٩٦ والهدف زاد ٩٦
    final cashBefore = walletBalance(before.wallets[0], before.tx);
    final cashAfter = walletBalance(after.wallets[0], after.tx);
    final bankBefore = walletBalance(before.wallets[1], before.tx);
    final bankAfter = walletBalance(after.wallets[1], after.tx);
    expect(cashAfter, cashBefore - 96);
    expect(bankAfter, bankBefore + 96);
    // ومجموعهم زي ما هو
    expect(cashAfter + bankAfter, cashBefore + bankBefore);
  });

  test('485 تحويل من غير طرف تاني مابيحرّكش فلوس', () {
    final withBad = _d(w2: null);
    final clean = _d(withTransfer: false);
    expect(walletBalance(withBad.wallets[0], withBad.tx),
        walletBalance(clean.wallets[0], clean.tx),
        reason: 'مايصحّش الفلوس تخرج من محفظة وماتدخلش حاجة');
    expect(totalBalance(withBad, sumsOf(withBad.tx)),
        totalBalance(clean, sumsOf(clean.tx)));
  });

  test('485 التحويل بيتعرض من غير إشارة', () {
    expect(displaySignOf('transfer'), 0);
    expect(displaySignOf('expense'), -1);
    expect(displaySignOf('income'), 1);
    final t = Tx(id: 't', type: 'transfer', amt: 96, date: '2026-12-19', w: 'w1', w2: 'w2');
    expect(moneyLabel(t, 'ج.م'), isNot(startsWith('-')));
  });
}
