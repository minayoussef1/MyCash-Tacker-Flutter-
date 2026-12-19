// (452) السجل بيفتح على الشهر الحالي، والمنتقي فيه «كل الوقت»، والشهر
// الفاضي بيقول إنه فاضي بدل «مفيش نتائج».
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/names.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/log_screen.dart';

const Tr _tr = Tr('ar');

AppData _data() => const AppData(
      settings: Settings(lang: 'ar', weekStart: 1),
      wallets: [],
      rest: {},
      tx: [
        Tx(id: '1', type: 'expense', amt: 25, note: 'مخبز', date: '2026-12-03'),
        Tx(id: '2', type: 'income', amt: 300, note: 'ملاحظة نوفمبر', date: '2026-11-05'),
        Tx(id: '3', type: 'expense', amt: 60, note: 'عشاء', date: '2026-12-18'),
      ],
    );

Widget _app() {
  final data = _data();
  return ProviderScope(
    overrides: [appProvider.overrideWith((_) => AppNotifier(data))],
    child: MaterialApp(
      builder: (_, child) => AppScope(
          pal: Pal.light,
          acc: accentPair(data.settings),
          tr: _tr,
          perf: Perf.low,
          child: child!),
      home: Scaffold(
        body: LogScreen(clock: () => DateTime(2026, 12, 18)),
      ),
    ),
  );
}

void main() {
  testWidgets('452 السجل بيفتح على الشهر الحالي', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    // (485) القايمة بقت بتقف فوق شريط الدوك، فمحتاجة سكرول في مساحة التست
    await t.drag(find.byType(CustomScrollView).last, const Offset(0, -280));
    await t.pumpAndSettle();
    expect(find.text(monthYearIn(12, 2026, 'ar')), findsNWidgets(2));
    expect(find.text('عشاء'), findsOneWidget);
    expect(find.text('مخبز'), findsOneWidget);
    expect(find.text('ملاحظة نوفمبر'), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('452 «كل الوقت» في المنتقي بيشيل فلتر الشهر', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    // (485) القايمة بقت بتقف فوق شريط الدوك، فمحتاجة سكرول في مساحة التست
    await t.drag(find.byType(CustomScrollView).last, const Offset(0, -280));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('ledger-month-open')));
    await t.pumpAndSettle();
    expect(find.text(_tr.t('log_all_time')), findsOneWidget);
    await t.tap(find.text(_tr.t('log_all_time')));
    await t.pumpAndSettle();
    // نوفمبر رجع ظاهر مع ديسمبر
    expect(find.text('ملاحظة نوفمبر'), findsOneWidget);
    expect(find.text('عشاء'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('452 الشهر الفاضي بيقول إنه فاضي', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    // ديسمبر فيه حركات، يناير ٢٠٢٧ مفيش
    await t.tap(find.byKey(const ValueKey('ledger-month-next')));
    await t.pumpAndSettle();
    expect(find.text(_tr.t('mr_empty')), findsOneWidget);
    expect(find.text(_tr.t('no_match')), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });
}
