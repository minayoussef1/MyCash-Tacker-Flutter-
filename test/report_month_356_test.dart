import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/names.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';
import 'package:mycash/ui/reports_screen.dart';

/// (356) منتقي تاريخ التقارير: شيت واحد فيه عجلة شهر/سنة وفترة مخصصة،
/// وبيتفتح من ضغطة على اسم الفترة بين السهمين في أي وضع.
void main() {
  testWidgets('356 the month label opens one sheet with a month wheel',
      (t) async {
    final now = DateTime.now();
    final d = AppData(
      settings: const Settings(lang: 'en', startDay: 1, done: true),
      tx: const [],
      wallets: const [],
      rest: const {},
    );
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        builder: (c, child) => AppScope(
            pal: Pal.light,
            tr: const Tr('en'),
            perf: Perf.low,
            acc: accentPair(d.settings),
            child: child!),
        home: Scaffold(
            body: ReportsScreen(onGo: (_) {}),
            bottomNavigationBar:
                AppDock(index: 1, onTap: (_) {}, onFab: () {})),
      ),
    ));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const ValueKey('report-month-open')));
    await t.pumpAndSettle();

    // شيت واحد: عجلة شهر/سنة + تاب الفترة المخصصة + تطبيق
    expect(find.byKey(const ValueKey('report-month-wheel')), findsOneWidget);
    expect(find.text('Custom date range'), findsOneWidget);
    expect(find.byKey(const ValueKey('report-range-apply')), findsOneWidget);
    // ومفيش شيت تاني فوقه
    expect(find.byType(CupertinoDatePicker), findsOneWidget);

    // نختار شهر قبل الحالي بشهرين
    final target = DateTime(now.year, now.month - 2);
    t
        .widget<CupertinoDatePicker>(
            find.byKey(const ValueKey('report-month-wheel')))
        .onDateTimeChanged(target);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('report-range-apply')));
    await t.pumpAndSettle();

    expect(
        find.text(monthYearIn(target.month, target.year, 'en')), findsWidgets);
  });
}
