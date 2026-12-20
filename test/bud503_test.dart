// (503) عقد صف ميزانية البند في شاشة الخطة:
//   - سطر واحد: «صرفت X من Y ج.م» لما فيه حد، و«صرفت X ج.م» لما مفيش.
//   - الأيام الفاضلة بتتكتب مرة واحدة في هيدر القسم، مش في كل صف.
//   - الفئة اللي ملهاش حد: الحقل بيقول «بدون حد» في الـhint، ومفيش سطر «فاضل».
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/plan_screen.dart';

AppData _data() {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(id: 'f1', type: 'expense', cat: 'فواتير', amt: 300, note: 'كهرباء', date: d(1), t: 500, w: 'w1'),
      Tx(id: 'm1', type: 'expense', cat: 'مواصلات', amt: 900, note: 'بنزين', date: d(2), t: 500, w: 'w1'),
    ],
    wallets: const [Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 1000)],
    rest: {
      'tourDone': true,
      'budgets': {'فواتير': 500, 'مواصلات': 400},
    },
  );
}

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, brightness: Brightness.light),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: w!,
          ),
        ),
        home: const Material(child: PlanScreen(initialSub: 'bud')),
      ),
    );

void main() {
  testWidgets('503 صف البند: سطر واحد «صرفت X من Y»، والأيام في الهيدر مرة واحدة',
      (t) async {
    t.view.physicalSize = const Size(393, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data()));
    await t.pumpAndSettle();

    expect(find.text('صرفت 300 من 500 ج.م'), findsOneWidget);
    expect(find.text('صرفت 900 من 400 ج.م'), findsOneWidget);

    // الأيام في الهيدر بس: مرة واحدة على الشاشة كلها.
    expect(find.textContaining('فاضل'), findsOneWidget);
  });

  testWidgets('503 الفئة اللي ملهاش حد: «صرفت X ج.م» وحقل بيقول «بدون حد»',
      (t) async {
    t.view.physicalSize = const Size(393, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data()));
    await t.pumpAndSettle();

    expect(find.text('صرفت 0 ج.م'), findsWidgets);

    final hints = t
        .widgetList<TextField>(find.byType(TextField))
        .map((f) => f.decoration?.hintText)
        .where((h) => h == 'بدون حد')
        .length;
    expect(hints, greaterThan(0));
  });

  testWidgets('503 مفيش «في المسار» ولا «تعديّت الميزانية» في الصفوف',
      (t) async {
    t.view.physicalSize = const Size(393, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data()));
    await t.pumpAndSettle();

    expect(find.text('في المسار'), findsNothing);
    expect(find.text('تعديّت الميزانية'), findsNothing);
  });
}
