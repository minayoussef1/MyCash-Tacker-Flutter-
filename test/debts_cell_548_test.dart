// (548) خلية الديون في كارت الرصيد: صافي، إشارة صح في RTL، ولون حسب الاتجاه.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/debt_logic.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/today_card.dart';

Tx _tx(String id, String type, num amt) => Tx(
    id: id, type: type, cat: 'قرض', amt: amt, note: 'شخص', date: '2026-12-20',
    t: 0, w: 'w1');

Widget _app(Widget child, {VoidCallback? onDebts}) => MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: AppScope(
          pal: Pal.light,
          tr: const Tr('ar'),
          perf: Perf.high,
          acc: const [Colors.blue, Colors.indigo],
          child: Scaffold(
            body: Center(
              child: TodayCard(
                daily: 120,
                state: DailyState.ok,
                spentToday: 65,
                available: 640,
                cur: 'ج.م',
                monthSpent: 535,
                debtsNet: -700,
                onDebtsTap: onDebts,
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  test('548 صافي الديون = ليك ناقص عليك', () {
    final tx = [
      _tx('a', 'loan', 500), // ليك
      _tx('b', 'borrow', 1200), // عليك
    ];
    expect(debtsNetOf(tx), -700);
    expect(debtsNetOf([_tx('c', 'loan', 900)]), 900);
    expect(debtsNetOf(const []), 0);
  });

  testWidgets('548 الخلية بتكتب الإشارة شمال الرقم وباللون الصح', (t) async {
    var taps = 0;
    await t.pumpWidget(_app(const SizedBox(), onDebts: () => taps++));
    await t.pump(const Duration(milliseconds: 400));

    // (548) الليبل بقى «الديون»
    expect(find.textContaining('الديون'), findsOneWidget);

    // الرقم بإشارته: LRM + سالب، والعملة بعده
    final cellText = t
        .widgetList<Text>(find.byType(Text))
        .firstWhere((w) => (w.data ?? '').contains('700'));
    // (561) الاتجاه بقى في كلام جنب الرقم كمان، مش في اللون بس.
    expect(cellText.data, '\u200E-700 ج.م ${const Tr('ar').t('debts_you_owe')}');
    expect(cellText.style!.color, const Color(0xFFFF7B72));
  });
}
