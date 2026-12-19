// (486) هيدر المجموعة في السجل: المجموعة بتتكوّن من (النوع + القسم + الوصف)،
// يعني قسم واحد بس، فبيلزمها لون القسم ورمزه زي الصفوف اللي جوّاها — مش لون
// النوع وإيموجي. الاختبار بيمسك القاعدة: نفس اللون، ونفس رمز المادة.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/cat_picker.dart' show catColorOf;
import 'package:mycash/ui/log_screen.dart';

const Tr _tr = Tr('ar');

AppData _data() => const AppData(
      settings: Settings(lang: 'ar', weekStart: 1),
      wallets: [],
      rest: {},
      tx: [
        Tx(
            id: '1',
            type: 'expense',
            cat: 'مواصلات',
            amt: 40,
            note: 'مواصلات الشغل',
            date: '2026-12-18'),
        Tx(
            id: '2',
            type: 'expense',
            cat: 'مواصلات',
            amt: 60,
            note: 'مواصلات الشغل',
            date: '2026-12-18'),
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
      home: Scaffold(body: LogScreen(clock: () => DateTime(2026, 12, 18))),
    ),
  );
}

void main() {
  testWidgets('486 هيدر المجموعة بلون القسم ورمز المادة', (t) async {
    await t.pumpWidget(_app());
    await t.pumpAndSettle();

    final grp = find.byKey(
        const ValueKey('2026-12-18|expense|مواصلات|مواصلات الشغل'));
    expect(grp, findsOneWidget);

    // نفس لون القسم اللي الصفوف بترسم بيه، مش لون النوع المخفّف.
    final fills = t
        .widgetList<DecoratedBox>(
            find.descendant(of: grp, matching: find.byType(DecoratedBox)))
        .map((b) => (b.decoration as BoxDecoration).color)
        .toList();
    expect(fills, contains(catColorOf('مواصلات')));

    // ونفس رمز المادة اللي الصف بيستخدمه — رمز بيتشاف في الستيل.
    expect(
        find.descendant(
            of: grp, matching: find.byIcon(CupertinoIcons.bus)),
        findsWidgets);
  });
}
