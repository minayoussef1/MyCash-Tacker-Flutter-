// (493) الأربعة بتوع آبل للشريط العائم، على الخمس تابات:
//  ١) المحتوى بيعدي من ورا الشريط، وآخر عنصر بيتسكرول فوقه (مش بيتقص).
//  ٢) الشريط شفاف، مفيش قناع يخفي حاجة.
//  ٣) أي عنصر طافي بيتقاس من فوق الشريط بمسافة.
//  ٤) الكيبورد بيرفع الشريط مش بيغطيه.
//
// التِست بيقيس الهندسة (آخر نص في الشاشة مقابل حرف الشريط)، مش البكسل.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/debts_screen.dart';
import 'package:mycash/ui/dock.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/reports_screen.dart';
import 'package:mycash/ui/settings_screen.dart';

AppData _data() {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      for (var i = 0; i < 6; i++)
        Tx(
            id: 't$i',
            type: i.isEven ? 'expense' : 'income',
            cat: i.isEven ? 'أكل' : 'مرتب',
            amt: 100.0 + i,
            note: 'حركة $i',
            date: d(i),
            t: 600 + i,
            w: 'w1'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'كاش', open: 1000),
      Wallet(id: 'w2', name: 'بنك', open: 5000)
    ],
    rest: const {
      'tourDone': true,
      'rem': {'on': true, 'daily': true, 'due': true, 'time': '21:00'},
    },
  );
}

Widget _shell(AppData d, Widget screen, int idx,
        {double kb = 0, Perf perf = Perf.high}) =>
    ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(
              viewInsets: EdgeInsets.only(bottom: kb),
              padding: const EdgeInsets.only(bottom: 34)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: AppScope(
              pal: Pal.light,
              tr: const Tr('ar'),
              perf: perf,
              acc: accentPair(d.settings),
              child: w!,
            ),
          ),
        ),
        home: Scaffold(
          extendBody: true,
          body: screen,
          // نفس الشل: الـTransform بيتحط وقت الكيبورد بس (494).
          bottomNavigationBar: kb > 0
              ? Transform.translate(
                  offset: Offset(0, -kb),
                  child: AppDock(index: idx, onTap: (_) {}),
                )
              : AppDock(index: idx, onTap: (_) {}),
        ),
      ),
    );

/// آخر نص ظاهر جوه الشاشة (من غير الشريط نفسه) لازم يقف فوق حرف الشريط.
Future<void> _lastTextAboveDock(WidgetTester t, Type screen) async {
  const h = 852.0;
  // نسحب لآخر القايمة كذا مرة لحد ما مفيش حركة.
  for (var i = 0; i < 8; i++) {
    final sc = find.byType(Scrollable);
    if (sc.evaluate().isEmpty) break;
    await t.drag(sc.first, const Offset(0, -600));
    await t.pump(const Duration(milliseconds: 120));
  }
  await t.pumpAndSettle();

  final dock = t.getRect(find.byType(AppDock));
  final texts =
      find.descendant(of: find.byType(screen), matching: find.byType(RichText));
  var worst = -1.0;
  String? worstText;
  for (final e in texts.evaluate()) {
    final box = e.renderObject as RenderBox?;
    if (box == null || !box.hasSize) continue;
    final r = box.localToGlobal(Offset.zero) & box.size;
    if (r.top < 0 || r.bottom > h) continue; // برة الشاشة
    if (r.bottom > worst) {
      worst = r.bottom;
      worstText = (e.widget as RichText).text.toPlainText();
    }
  }
  expect(worst, greaterThan(0), reason: 'مفيش نص ظاهر في $screen');
  expect(worst, lessThanOrEqualTo(dock.top + 1.5),
      reason: 'آخر عنصر في $screen ("$worstText") بينزل تحت حرف الشريط');
}

void main() {
  final tabs = <(String, Type, Widget Function(AppData), int)>[
    ('الرئيسية', HomeScreen, (d) => HomeScreen(onGo: (_) {}), 0),
    ('التقارير', ReportsScreen, (d) => ReportsScreen(onGo: (_) {}), 1),
    ('السجل', LogScreen, (d) => const LogScreen(), 2),
    ('الإعدادات', SettingsScreen, (d) => const SettingsScreen(), 3),
    ('الديون', DebtsScreen, (d) => const DebtsScreen(embedded: true), 4),
  ];

  for (final (name, type, build, idx) in tabs) {
    testWidgets('493 $name: آخر عنصر فوق الشريط', (t) async {
      t.view.physicalSize = const Size(393, 852);
      t.view.devicePixelRatio = 1.0;
      t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(t.view.reset);

      final d = _data();
      await t.pumpWidget(_shell(d, build(d), idx));
      await t.pumpAndSettle();
      await _lastTextAboveDock(t, type);
    });
  }

  testWidgets('493 الكيبورد بيرفع الشريط مش بيغطيه', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.reset);

    final d = _data();
    await t.pumpWidget(_shell(d, HomeScreen(onGo: (_) {}), 0, kb: 320));
    await t.pumpAndSettle();
    final dock = t.getRect(find.byType(AppDock));
    expect(dock.bottom, lessThanOrEqualTo(852 - 320 + 1),
        reason: 'الشريط لازم يقعد فوق الكيبورد');
  });

  testWidgets('494 مفيش Transform بين الدوك والصفحة والشريط من غير كيبورد',
      (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.reset);
    final d = _data();
    await t.pumpWidget(_shell(d, HomeScreen(onGo: (_) {}), 0));
    await t.pumpAndSettle();
    // أي Transform فوق الدوك = layer جديد = زجاج مصمت.
    expect(
        find.ancestor(
            of: find.byType(AppDock), matching: find.byType(Transform)),
        findsNothing);
  });

  testWidgets('496 الزجاج مش مربوط بمفتاح البلور', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.reset);
    final d = _data();

    // «التمويه» مقفول (Perf.low): الشريط بيفضل شفاف — مفيش تعبئة مصمتة.
    await t.pumpWidget(_shell(d, HomeScreen(onGo: (_) {}), 0, perf: Perf.low));
    await t.pumpAndSettle();
    final boxes = t.widgetList<DecoratedBox>(find.descendant(
        of: find.byType(AppDock), matching: find.byType(DecoratedBox)));
    var opaque = 0;
    for (final b in boxes) {
      final d0 = b.decoration;
      if (d0 is BoxDecoration && d0.color != null && d0.color!.a >= .95) opaque++;
    }
    expect(opaque, 0,
        reason: 'مفيش سطح مصمت في الشريط لما البلور يبقى مقفول');
  });

  testWidgets('497 الزجاج مقفول: مادة «تقليل الشفافية» مش أبيض مصمت', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(t.view.reset);
    final d = _data();
    liquidGlass = false;
    addTearDown(() => liquidGlass = true);
    await t.pumpWidget(_shell(d, HomeScreen(onGo: (_) {}), 0));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('dock-closed-bar')), findsOneWidget);
    final box =
        t.widget<DecoratedBox>(find.byKey(const ValueKey('dock-closed-bar')));
    final deco = box.decoration as BoxDecoration;
    expect(deco.color, const Color(0xFFF7F7F8));
    expect(deco.border, isNotNull, reason: 'خط شعرة علوي');
    expect(deco.boxShadow, isNotEmpty, reason: 'ظل خفيف');
  });
}
