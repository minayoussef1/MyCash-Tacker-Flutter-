// (451) تنقّل التاريخ في السجل بنفس طريقة التقارير: الأسهم بتقلب شهر،
// عنوان الشهر بيفتح المنتقي، والدوس على يوم بيفلتر القايمة وبيرجّعها.
// وكمان: الشاشة مبنية بتاريخ اليوم مش بتاريخ آخر بناء.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/names.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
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
        // الجمعة ١٨ ديسمبر ٢٠٢٦
        body: LogScreen(clock: () => DateTime(2026, 12, 18)),
      ),
    ),
  );
}

void main() {
  testWidgets('451 سهم الشهر بيرجع شهر لورا ويفلتر القايمة', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    // العنوان موجود مرتين: الشيب الصغير فوق وكارت الشريط — الاتنين لازم
    // يتغيّروا مع بعض.
    expect(find.text(monthYearIn(12, 2026, 'ar')), findsNWidgets(2));
    // (452) القايمة بقت بتفتح على الشهر الحالي، فنوفمبر مش ظاهر.
    expect(find.text('عشاء'), findsOneWidget);
    expect(find.text('ملاحظة نوفمبر'), findsNothing);

    await t.tap(find.byKey(const ValueKey('ledger-month-prev')));
    await t.pumpAndSettle();

    // العنوان بقى نوفمبر، والقايمة بقت نوفمبر
    expect(find.text(monthYearIn(11, 2026, 'ar')), findsNWidgets(2));
    expect(find.text('ملاحظة نوفمبر'), findsOneWidget);
    expect(find.text('عشاء'), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('451 سهم الشهر بيروح شهر لقدام', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('ledger-month-next')));
    await t.pumpAndSettle();
    expect(find.text(monthYearIn(1, 2027, 'ar')), findsNWidgets(2));
    expect(find.text('عشاء'), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('451 عنوان الشهر بيفتح منتقي الشهر', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('ledger-month-open')));
    await t.pumpAndSettle();
    expect(find.text(_tr.t('log_p_month')), findsWidgets);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('451 الدوس على يوم بيفلتر وبيرجّع', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    // (485) القايمة بقت بتقف فوق شريط الدوك، فمحتاجة سكرول في مساحة التست
    await t.drag(find.byType(CustomScrollView).last, const Offset(0, -280));
    await t.pumpAndSettle();
    expect(find.text('مخبز'), findsOneWidget);
    expect(find.text('عشاء'), findsOneWidget);

    // الشريط بيوري أسبوع النهاردة (١٤–٢٠ ديسمبر)، فبندوس على ١٨.
    await t.tap(find.byKey(const ValueKey('ledger-day-2026-12-18')));
    await t.pumpAndSettle();
    expect(find.text('عشاء'), findsOneWidget);
    expect(find.text('مخبز'), findsNothing);

    // طريق الرجوع واضح وظاهر
    expect(find.text(_tr.t('log_show_all_days')), findsOneWidget);
    await t.tap(find.text(_tr.t('log_show_all_days')));
    await t.pumpAndSettle();
    expect(find.text('عشاء'), findsOneWidget);
    expect(find.text('مخبز'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('451 عنوان اليوم بتاريخ النهاردة مش تاريخ قديم', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    final today = '${_tr.t('log_today')} — ';
    final label = find.textContaining(today);
    expect(label, findsOneWidget);
    final text = (t.widget<Text>(label)).data!;
    // ١٨ ديسمبر، والأربعا ١٦ مالهاش وجود كـ«اليوم»
    expect(text.contains('${d2a(18)} ${monthNames('ar')[11]}'), isTrue);
    expect(text.contains(d2a(16)), isFalse);
    await t.pump(const Duration(seconds: 4));
  });
}
