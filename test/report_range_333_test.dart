import 'package:flutter/cupertino.dart' show CupertinoDatePicker;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/report_logic.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';
import 'package:mycash/ui/reports_screen.dart';

Tx expense(String date, num amt) =>
    Tx(id: date, type: 'expense', date: date, amt: amt);
void main() {
  test('custom report includes both boundaries and aggregates long ranges', () {
    final r = customReportRange(
        DateTime(2026, 1, 1, 12), DateTime(2026, 3, 31, 22), 'en');
    final tx = [
      expense('2025-12-31', 1000),
      expense('2026-01-01', 10),
      expense('2026-02-13', 20),
      expense('2026-03-31', 30),
      expense('2026-04-01', 2000)
    ];
    expect(inRange(tx, r).map((t) => t.amt), [10, 20, 30]);
    final bars = expenseBars('c', r, inRange(tx, r));
    expect(bars.length, lessThanOrEqualTo(31));
    expect(bars.fold<num>(0, (s, b) => s + b.v), 60);
    expect(() => customReportRange(r.e, r.s, 'en'), throwsArgumentError);
  });

  test(
      'preview preserves every expense, including days an index sampler misses',
      () {
    final r = customReportRange(DateTime(2026, 1), DateTime(2026, 1, 31), 'en');
    final list = [
      expense('2026-01-02', 13),
      expense('2026-01-03', 7),
      expense('2026-01-31', 42),
      expense('2026-02-01', 99),
      const Tx(id: 'inc', type: 'income', date: '2026-01-05', amt: 123)
    ];
    expect(expensePreview(r, list), [20, 0, 0, 0, 0, 0, 42]);
  });

  testWidgets(
      'custom sheet edits dates, applies the filter and keeps it on cancel',
      (tester) async {
    final now = DateTime.now();
    final date =
        DateTime(now.year, now.month, 1).toIso8601String().substring(0, 10);
    final d = AppData(
        settings: const Settings(lang: 'en', startDay: 1, done: true),
        tx: [expense(date, 17)],
        wallets: const [],
        rest: const {});
    int selected = -1;
    Widget app() => ProviderScope(
          overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
          child: MaterialApp(
            builder: (context, child) => AppScope(
                pal: Pal.light,
                tr: const Tr('en'),
                perf: Perf.low,
                acc: accentPair(d.settings),
                child: child!),
            home: Scaffold(
                body: ReportsScreen(onGo: (_) {}),
                bottomNavigationBar: AppDock(
                    index: 1, onTap: (i) => selected = i, onFab: () {})),
          ),
        );
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-period-c')));
    await tester.pumpAndSettle();
    // (356) الشيت بيفتح على عجلة الشهر/السنة، والفترة المخصصة تاب تحته.
    expect(find.byKey(const ValueKey('report-month-wheel')), findsOneWidget);
    await tester.tap(find.text('Custom date range'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-range-start')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('report-wheel-start')), findsOneWidget);
    tester
        .widget<CupertinoDatePicker>(
            find.byKey(const ValueKey('report-wheel-start')))
        .onDateTimeChanged(DateTime(now.year, now.month, 2));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-range-apply')));
    await tester.pumpAndSettle();
    final r = reportRange('m', 0, 1, now, 'en');
    final custom =
        customReportRange(DateTime(now.year, now.month, 2), r.e, 'en').label;
    expect(find.text(custom), findsWidgets);
    expect(find.text(const Tr('en').t('rep_empty')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('report-period-c')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text(custom), findsWidgets);
    expect(find.text('Log'), findsOneWidget);
    await tester.tap(find.text('Log'));
    expect(selected, 2);
  });
}
