import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';
import 'package:mycash/ui/log_screen.dart';

Widget _ledger({VoidCallback? add}) {
  const data = AppData(
      settings: Settings(lang: 'en', weekStart: 1),
      wallets: [],
      rest: {},
      tx: [
        Tx(
            id: '1',
            type: 'expense',
            amt: 25,
            note: 'Bakery',
            date: '2026-12-03'),
        Tx(
            id: '2',
            type: 'income',
            amt: 300,
            note: 'Payroll',
            date: '2026-12-02'),
        Tx(
            id: '0',
            type: 'expense',
            amt: 90,
            note: 'November receipt',
            date: '2026-11-20'),
        Tx(
            id: '3',
            type: 'save',
            amt: 70,
            note: 'Circle payment',
            date: '2026-12-01',
            extra: {'gam': 'g'}),
      ]);
  return ProviderScope(
    overrides: [appProvider.overrideWith((_) => AppNotifier(data))],
    child: MaterialApp(
        builder: (_, child) => AppScope(
            pal: Pal.light,
            acc: accentPair(data.settings),
            tr: const Tr('en'),
            perf: Perf.low,
            child: child!),
        home: Scaffold(
          extendBody: true,
          body: LogScreen(clock: () => DateTime(2026, 12, 3)),
          bottomNavigationBar:
              AppDock(index: 2, onTap: (_) {}, onFab: add ?? () {}),
        )),
  );
}

void main() {
  testWidgets(
      'ledger advanced search, date filter, circles, and raised add are live',
      (tester) async {
    var adds = 0;
    await tester.pumpWidget(_ledger(add: () => adds++));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('log-filter')));
    await tester.pumpAndSettle();
    expect(find.text('Advanced filter'), findsOneWidget);
    Navigator.of(tester.element(find.text('Advanced filter'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ledger-day-2026-12-03')));
    await tester.pumpAndSettle();
    expect(find.text('Show all days'), findsOneWidget);
    expect(find.text('Bakery'), findsOneWidget);
    expect(find.text('Payroll'), findsNothing);
    await tester.tap(find.text('Show all days'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ledger-filter-circle')));
    await tester.pumpAndSettle();
    expect(find.text('Circle payment'), findsOneWidget);
    expect(find.text('Bakery'), findsNothing);
    final addButton = find.bySemanticsLabel('Add transaction');
    // (338) الدوك رجع نسخة 331: + دايرة لوحدها على طرف الشريط (يمين في
    // الإنجليزي)، مش عنصر في نصه زي 335.
    expect(
        tester.getCenter(addButton).dx,
        greaterThan(
            tester.view.physicalSize.width / tester.view.devicePixelRatio / 2));
    // (335) تبويب الديون اتشال من الدوك، والسجل هو اللي واقف مكانه.
    expect(find.text('Debts'), findsNothing);
    expect(
        find.descendant(of: find.byType(AppDock), matching: find.text('Log')),
        findsOneWidget);
    await tester.tap(addButton);
    expect(adds, 1);
  });

  testWidgets(
      'month picker filters real transactions rather than relabelling them',
      (tester) async {
    await tester.pumpWidget(_ledger());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ledger-month-picker')));
    await tester.pumpAndSettle();
    // (379) السجل بياخد نفس منتقي التقارير: عجلة شهر، وبعدها «تمام».
    final wheel = find.byKey(const ValueKey('report-month-wheel'));
    expect(wheel, findsOneWidget, reason: 'منتقي التقارير المشترك');
    // نلف العجلة لشهر لورا
    await tester.drag(wheel, const Offset(0, 44));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-range-apply')));
    await tester.pumpAndSettle();
    expect(find.text('November receipt'), findsOneWidget);
    expect(find.text('Bakery'), findsNothing);
  });

  testWidgets('ledger header scrolls with rows in a short viewport',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_ledger());
    await tester.pumpAndSettle();
    final pill = find.byKey(const ValueKey('log-filter'));
    final before = tester.getTopLeft(pill).dy;
    await tester.drag(
        find.byType(CustomScrollView).first, const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(
        pill.evaluate().isEmpty || tester.getTopLeft(pill).dy < before, isTrue);
    // Flutter reports layout exceptions directly.
  });
}
