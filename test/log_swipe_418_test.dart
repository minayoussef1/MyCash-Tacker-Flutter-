// (418) سحب صف السجل على طريقة iOS: الصف بيمشي مع الصبع، الأكشن ثابت العرض
// وورا حرفه، السحب الكامل بينفّذ الحذف، وصف واحد بس بيفضل مفتوح.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/log_screen.dart';

AppData _data(String lang) => const AppData(
      settings: Settings(lang: 'ar', weekStart: 1),
      wallets: [],
      rest: {},
      tx: [
        Tx(id: '1', type: 'expense', amt: 25, note: 'مخبز', date: '2026-12-03'),
        Tx(id: '2', type: 'income', amt: 300, note: 'مرتب', date: '2026-12-02'),
      ],
    );

Widget _app(String lang) {
  final data = _data(lang);
  return ProviderScope(
    overrides: [appProvider.overrideWith((_) => AppNotifier(data))],
    child: MaterialApp(
      builder: (_, child) => AppScope(
          pal: Pal.light,
          acc: accentPair(data.settings),
          tr: const Tr('ar'),
          perf: Perf.low,
          child: child!),
      home: Scaffold(
        body: LogScreen(clock: () => DateTime(2026, 12, 3)),
      ),
    ),
  );
}

void main() {
  testWidgets('418 سحب أقل من النص بيرجع الصف مكانه', (t) async {
    await t.pumpWidget(_app('ar'));
    await t.pumpAndSettle();
    await t.drag(find.text('مخبز'), const Offset(40, 0));
    await t.pumpAndSettle();
    // الزرار مش مكشوف: الحذف مش ظاهر.
    expect(find.text(const Tr('ar').t('delete')), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('418 السحب الكامل بينفّذ الحذف', (t) async {
    await t.pumpWidget(_app('ar'));
    await t.pumpAndSettle();
    expect(find.text('مخبز'), findsOneWidget);
    await t.drag(find.text('مخبز'), const Offset(240, 0));
    await t.pumpAndSettle();
    expect(find.text('مخبز'), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('418 السحب للنص بيكشّف الأكشن على الحرف الشمال (RTL)', (t) async {
    await t.pumpWidget(_app('ar'));
    await t.pumpAndSettle();
    final row = t.getRect(find.text('مخبز'));
    await t.drag(find.text('مخبز'), const Offset(130, 0));
    await t.pumpAndSettle();
    final del = find.text(const Tr('ar').t('delete'));
    expect(del, findsOneWidget);
    // (418) في العربي الحرف اللي بيتكشّف هو الشمال: الزرار على شمال الصف.
    expect(t.getRect(del).center.dx, lessThan(row.center.dx));
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('418 صف واحد مفتوح: فتح التاني بيقفل الأول', (t) async {
    await t.pumpWidget(_app('ar'));
    await t.pumpAndSettle();
    // (485) القايمة بقت بتقف فوق شريط الدوك، فمحتاجة سكرول في مساحة التست
    await t.drag(find.byType(CustomScrollView).last, const Offset(0, -280));
    await t.pumpAndSettle();
    await t.drag(find.text('مخبز'), const Offset(130, 0));
    await t.pumpAndSettle();
    expect(find.text(const Tr('ar').t('delete')), findsOneWidget);
    await t.drag(find.text('مرتب'), const Offset(130, 0));
    await t.pumpAndSettle();
    // صف واحد بس مفتوح ⇒ زرار حذف واحد على الشاشة.
    expect(find.text(const Tr('ar').t('delete')), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('420 القايمة لما بتتحرك بتقفل الصف المفتوح', (t) async {
    await t.pumpWidget(_app('ar'));
    await t.pumpAndSettle();
    // (485) القايمة بقت بتقف فوق شريط الدوك، فمحتاجة سكرول في مساحة التست
    await t.drag(find.byType(CustomScrollView).last, const Offset(0, -280));
    await t.pumpAndSettle();
    await t.drag(find.text('مخبز'), const Offset(130, 0));
    await t.pumpAndSettle();
    expect(find.text(const Tr('ar').t('delete')), findsOneWidget);
    // سكرول رأسي — آبل بتقفل الصف المفتوح أول ما القايمة تتحرك.
    await t.drag(find.text('مرتب'), const Offset(0, -120));
    await t.pumpAndSettle();
    expect(find.text(const Tr('ar').t('delete')), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('418 دوسة برّه الصف المفتوح بتقفله', (t) async {
    await t.pumpWidget(_app('ar'));
    await t.pumpAndSettle();
    await t.drag(find.text('مخبز'), const Offset(130, 0));
    await t.pumpAndSettle();
    expect(find.text(const Tr('ar').t('delete')), findsOneWidget);
    await t.tapAt(const Offset(200, 60));
    await t.pumpAndSettle();
    expect(find.text(const Tr('ar').t('delete')), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });
}
