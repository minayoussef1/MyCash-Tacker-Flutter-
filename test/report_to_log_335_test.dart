import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/report_logic.dart';
import 'package:mycash/core/models/cats.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/reports_screen.dart';

/// (335) ضغطة على بند في التقارير بتفتح تبويب السجل مفلتر على البند والفترة
/// اللي التقرير واقف عليها — بما فيها النطاق المخصص.
String _iso(int y, int m, int d) =>
    '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';

void main() {
  final now = DateTime.now();
  final y = now.year, m = now.month;
  final last = DateTime(y, m, 0); // آخر يوم في الشهر اللي فات
  final data = AppData(
    settings: const Settings(lang: 'en', startDay: 1, done: true),
    tx: [
      Tx(
          id: 'a',
          type: 'expense',
          cat: 'أكل',
          amt: 50,
          note: 'breakfast one',
          date: _iso(y, m, 1),
          t: DateTime(y, m, 1, 8, 15).millisecondsSinceEpoch,
          w: 'w1'),
      Tx(
          id: 'b',
          type: 'expense',
          cat: 'أكل',
          amt: 72,
          note: 'lunch two',
          date: _iso(y, m, 2),
          t: DateTime(y, m, 2, 14, 30).millisecondsSinceEpoch,
          w: 'w1'),
      Tx(
          id: 'c',
          type: 'expense',
          cat: 'مواصلات',
          amt: 28,
          note: 'metro two',
          date: _iso(y, m, 2),
          t: DateTime(y, m, 2, 9, 0).millisecondsSinceEpoch,
          w: 'w1'),
      Tx(
          id: 'd',
          type: 'expense',
          cat: 'أكل',
          amt: 96,
          note: 'old month',
          date: _iso(last.year, last.month, 20),
          t: DateTime(last.year, last.month, 20, 12, 0).millisecondsSinceEpoch,
          w: 'w1'),
    ],
    wallets: const [Wallet(id: 'w1', name: 'cash', open: 0)],
    rest: const {},
  );

  /// شل مصغّر: نفس ترتيب التبويبات في التطبيق (0 رئيسية، 1 تقارير، 2 سجل،
  /// 3 إعدادات) عشان نتحقق إن التقارير بتودّي على السجل فعلًا.
  Widget app() => ProviderScope(
        overrides: [appProvider.overrideWith((ref) => AppNotifier(data))],
        child: MaterialApp(
          builder: (context, child) => AppScope(
              pal: Pal.light,
              tr: const Tr('en'),
              perf: Perf.low,
              acc: accentPair(data.settings),
              child: child!),
          home: const _Harness(),
        ),
      );

  testWidgets(
      '335 a report category opens the ledger filtered by category and period',
      (tester) async {
    // (485) السجل بيحجز شريط الدوك في آخره، فمساحة ٨٠٠×٦٠٠ بقت ضيقة على الصفوف
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    // التقارير على الشهر الحالي: بند «أكل» فيه عمليتين الشهر ده وواحدة الشهر اللي فات
    await tester.tap(find.text(catLabel('أكل')).first);
    await tester.pumpAndSettle();

    // (377) رأس السجل كبر (بحث ٤٤ وشريط الفلتر ٤٦)، فالصفوف بقت تحت
    // الطية ولسه ما اتبنتش. بننزل قبل ما ندور عليها.
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    // بقى على تبويب السجل، وفيه عمليات البند في الفترة بس
    expect(find.textContaining('breakfast one', findRichText: true),
        findsOneWidget);
    expect(
        find.textContaining('lunch two', findRichText: true), findsOneWidget);
    expect(find.textContaining('metro two', findRichText: true),
        findsNothing); // بند تاني
    expect(find.textContaining('old month', findRichText: true),
        findsNothing); // برة فترة التقرير
    // شيب الفلتر بيقول الفترة اللي جاية من التقرير
    final label = reportRange('m', 0, 1, now, 'en').label;
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('log-chip-range')),
            matching: find.text(label)),
        findsOneWidget);
    expect(find.byKey(const ValueKey('log-chip-cat')), findsOneWidget);
  });

  testWidgets('335 a custom report range carries into the ledger exactly',
      (tester) async {
    // (485) السجل بيحجز شريط الدوك في آخره، فمساحة ٨٠٠×٦٠٠ بقت ضيقة على الصفوف
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    // نطاق مخصص: يوم ٢ بس
    await tester.tap(find.byKey(const ValueKey('report-period-c')));
    await tester.pumpAndSettle();
    // (356) تاب «الفترة المخصصة» جوه نفس الشيت، والعجلة تحت كل طرف.
    await tester.tap(find.text('Custom date range'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-range-start')));
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoDatePicker>(
            find.byKey(const ValueKey('report-wheel-start')))
        .onDateTimeChanged(DateTime(y, m, 2));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-range-end')));
    await tester.pumpAndSettle();
    tester
        .widget<CupertinoDatePicker>(
            find.byKey(const ValueKey('report-wheel-end')))
        .onDateTimeChanged(DateTime(y, m, 2));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('report-range-apply')));
    await tester.pumpAndSettle();

    await tester.tap(find.text(catLabel('أكل')).first);
    await tester.pumpAndSettle();

    expect(find.textContaining('lunch two', findRichText: true),
        findsOneWidget); // يوم ٢ جوه النطاق
    expect(find.textContaining('breakfast one', findRichText: true),
        findsNothing); // يوم ١ برة النطاق
    expect(find.textContaining('metro two', findRichText: true),
        findsNothing); // بند تاني
    expect(find.textContaining('old month', findRichText: true), findsNothing);
    final custom =
        customReportRange(DateTime(y, m, 2), DateTime(y, m, 2), 'en').label;
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('log-chip-range')),
            matching: find.text(custom)),
        findsOneWidget);
  });

  testWidgets('335 the period chip clears back to the whole ledger',
      (tester) async {
    // (485) السجل بيحجز شريط الدوك في آخره، فمساحة ٨٠٠×٦٠٠ بقت ضيقة على الصفوف
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text(catLabel('أكل')).first);
    await tester.pumpAndSettle();
    // (377) نفس السبب: رأس السجل أطول، فبننزل للصفوف.
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(find.textContaining('breakfast one', findRichText: true),
        findsOneWidget);
    // ونرجع فوق تاني عشان شرائط الفلتر تبقى في مكانها قبل ما ندوس عليها.
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 260));
    await tester.pumpAndSettle();

    // شيل شيب الفترة وشيب البند: السجل بيرجع لكل العمليات
    await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('log-chip-range')),
        matching: find.byType(Icon)));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('log-chip-cat')),
        matching: find.byType(Icon)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('log-chip-cat')), findsNothing);
    expect(find.byKey(const ValueKey('log-chip-range')), findsNothing);
    // كارت اليوم بقى فيه العمليتين (٧٢ + ٢٨ = ١٠٠)، والتانية متطوية تحت «عرض ١»
    expect(find.textContaining('100', findRichText: true), findsWidgets);
    await tester.tap(find.textContaining('Show 1 more', findRichText: true));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('metro two', findRichText: true), findsOneWidget);
  });

  testWidgets('335 the dock still has no Debts tab in the full shell',
      (tester) async {
    // (485) السجل بيحجز شريط الدوك في آخره، فمساحة ٨٠٠×٦٠٠ بقت ضيقة على الصفوف
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Debts'), findsNothing);
    expect(
        find.descendant(of: find.byType(AppDock), matching: find.text('Log')),
        findsOneWidget);
  });
}

class _Harness extends StatefulWidget {
  const _Harness();
  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int _i = 1;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: _i, children: [
          const SizedBox.shrink(),
          ReportsScreen(onGo: (i) => setState(() => _i = i)),
          const LogScreen(),
          const SizedBox.shrink(),
        ]),
        bottomNavigationBar: AppDock(
            index: _i, onTap: (i) => setState(() => _i = i)),
      );
}
