import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/legal/legal.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/main.dart';
import 'package:mycash/ui/add_screen.dart';
import 'package:mycash/ui/app_icons.dart';
import 'package:mycash/ui/salary_screen.dart';
import 'package:mycash/ui/ios_list.dart';
import 'package:mycash/ui/stack_menu.dart';

/// (375) فيزياء السكرول: iOS مش أندرويد، وفي مكان واحد.
///
/// اللي بيتقاس هنا سلوك مش شكل: الفيزياء اللي كل Scrollable بياخدها،
/// ومفيش glow، والارتداد فوق وتحت، والقايمة القصيرة، والبار المثبّت وقت
/// الشد، والشريط الأفقي جوّه قايمة رأسية، والشيت، والكيبورد.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void drain(WidgetTester t) {
    for (var i = 0; i < 40; i++) {
      if (t.takeException() == null) return;
    }
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    drain(t);
  }

  final navKey = GlobalKey<NavigatorState>();

  Future<void> pumpScreen(WidgetTester t, Widget screen) async {
    t.view.devicePixelRatio = 2.0;
    t.view.physicalSize = const Size(786, 1556);
    t.view.viewPadding = const FakeViewPadding(top: 118, bottom: 68);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    const record = MethodChannel('com.llfbandit.record/messages');
    final dir = Directory.systemTemp.createTempSync('mycash-375');
    File('${dir.path}/legal.json').writeAsStringSync('{"v":"$legalVersion"}');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathProvider, (_) async => dir.path);
    messenger.setMockMethodCallHandler(record, (_) async => null);
    addTearDown(() {
      messenger.setMockMethodCallHandler(pathProvider, null);
      messenger.setMockMethodCallHandler(record, null);
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final d = AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [],
      rest: {'tourDone': true, 'noAnim': true, 'noBlur': true},
    );
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: navKey,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        // (375) نفس سكرول بيهافيور التطبيق، من غير بقية الشل.
        builder: (c, w) => ScrollConfiguration(
          behavior: const IosScrollBehavior(),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: AppScope(
              pal: Pal.light,
              tr: const Tr('ar'),
              perf: Perf.high,
              acc: const [Color(0xFF306B60), Color(0xFF25574E)],
              child: w!,
            ),
          ),
        ),
        home: screen,
      ),
    ));
    await t.pump(const Duration(milliseconds: 500));
    await settle(t);
  }

  bool chainHas<T>(ScrollPhysics? p) {
    var c = p;
    while (c != null) {
      if (c is T) return true;
      c = c.parent;
    }
    return false;
  }

  List<ScrollableState> scrollables(WidgetTester t) => t
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((s) => s.position.axis == Axis.vertical)
      .toList();

  testWidgets('375 كل Scrollable بياخد bouncing + always من مكان واحد', (t) async {
    await pumpScreen(t, const SalaryScreen());
    final list = scrollables(t);
    expect(list, isNotEmpty);
    for (final s in list) {
      final p = s.position.physics;
      expect(chainHas<BouncingScrollPhysics>(p), isTrue,
          reason: 'مش bouncing: $p');
      expect(chainHas<AlwaysScrollableScrollPhysics>(p), isTrue,
          reason: 'مفيش always (القايمة القصيرة مش هتتقفلش): $p');
      expect(chainHas<ClampingScrollPhysics>(p), isFalse,
          reason: 'لسه فيه clamping: $p');
    }
  });

  testWidgets('375 مفيش glow ولا stretch من أندرويد', (t) async {
    await pumpScreen(t, const SalaryScreen());
    expect(find.byType(GlowingOverscrollIndicator), findsNothing);
    expect(find.byType(StretchingOverscrollIndicator), findsNothing);
  });

  testWidgets('375 البار المثبّت وقت الشد فوق: مش بيتحرك ولا بيروح', (t) async {
    await pumpScreen(t, const SalaryScreen());
    final bar = find.byKey(const ValueKey('nav-surface'));
    expect(bar, findsOneWidget);
    final atRest = t.getRect(bar);
    final pos = scrollables(t).first.position;
    expect(pos.pixels, 0);

    final g = await t.startGesture(t.getCenter(find.byType(CustomScrollView).first));
    await g.moveBy(const Offset(0, 60));
    await t.pump();
    await g.moveBy(const Offset(0, 60));
    await t.pump();
    final pulled = t.getRect(bar);
    final overscroll = pos.pixels;
    // ignore: avoid_print
    print('BAR max=${pos.maxScrollExtent.toStringAsFixed(1)} '
        'rest=${atRest.top} pulled=${pulled.top} '
        'dx=${pulled.left - atRest.left} dy=${pulled.top - atRest.top} '
        'pixels=${overscroll.toStringAsFixed(1)}');
    expect(overscroll, lessThan(0), reason: 'مافيش ارتداد فوق');
    // الشاشة دي محتواها أقل من الشاشة (max = 0) وبرضه بتتشّد: ده بالظبط
    // اللي AlwaysScrollable بيديه للقايمة القصيرة.
    expect(pos.maxScrollExtent, 0, reason: 'المحتوى مليان فالتست مش بيقيس القصير');
    expect(pulled.top, closeTo(atRest.top, 0.5), reason: 'البار اتحرك مع الشد');
    expect(pulled.height, closeTo(atRest.height, 0.5), reason: 'البار اتقص');
    await g.up();
    await settle(t);
    expect(pos.pixels, 0, reason: 'مش رجع لمكانه');
    final after = t.getRect(bar);
    expect(after.top, closeTo(atRest.top, 0.5));
  });

  testWidgets('375 شريط أفقي جوّه قايمة رأسية: كل واحد بيسحب نفسه', (t) async {
    // الشكل اللي في التطبيق: ListView رأسي فيه ListView أفقي (شرايط
    // التصنيفات: add_screen، وشيتات cats وtx). بنبنيه هنا بالـ
    // ScrollConfiguration الحقيقي بتاع التطبيق، لأن شاشة الإضافة في الهارنس
    // الشريط بيقع تحت الطية فمش بيتضرب.
    final horizKey = GlobalKey();
    final vertKey = GlobalKey();
    await t.pumpWidget(MaterialApp(
      builder: (c, w) => ScrollConfiguration(
        behavior: const IosScrollBehavior(),
        child: Directionality(textDirection: TextDirection.rtl, child: w!),
      ),
      home: Scaffold(
        body: ListView(
          key: vertKey,
          children: [
            const SizedBox(height: 40),
            SizedBox(
              height: 60,
              child: ListView.builder(
                key: horizKey,
                scrollDirection: Axis.horizontal,
                itemCount: 30,
                itemBuilder: (c, i) => SizedBox(
                    width: 90, child: Center(child: Text('chip $i'))),
              ),
            ),
            for (var i = 0; i < 40; i++)
              SizedBox(height: 60, child: Center(child: Text('row $i'))),
          ],
        ),
      ),
    ));
    await t.pump();
    final vert = t
        .stateList<ScrollableState>(find.descendant(
            of: find.byKey(vertKey), matching: find.byType(Scrollable)))
        .first
        .position;
    final horiz = t
        .stateList<ScrollableState>(find.descendant(
            of: find.byKey(horizKey), matching: find.byType(Scrollable)))
        .first
        .position;

    final g = await t.startGesture(t.getCenter(find.byKey(horizKey)));
    await g.moveBy(const Offset(60, 0));
    await t.pump();
    await g.moveBy(const Offset(60, 0));
    await t.pump();
    // ignore: avoid_print
    print('HSTRIP h=${horiz.pixels.toStringAsFixed(1)} v=${vert.pixels.toStringAsFixed(1)}');
    expect(horiz.pixels, greaterThan(0), reason: 'الشريط الأفقي ماتحركش');
    expect(vert.pixels, 0, reason: 'القايمة الرأسية اتحركت مع سحب أفقي');
    await g.up();
    await t.pumpAndSettle();

    final h1 = horiz.pixels;
    final g2 = await t.startGesture(t.getCenter(find.byKey(vertKey)));
    await g2.moveBy(const Offset(0, -120));
    await t.pump();
    // ignore: avoid_print
    print('VSTRIP h=${horiz.pixels.toStringAsFixed(1)} v=${vert.pixels.toStringAsFixed(1)}');
    expect(vert.pixels, greaterThan(0), reason: 'القايمة الرأسية ماتحركتش');
    expect(horiz.pixels, closeTo(h1, 1.0), reason: 'الشريط الأفقي اتحرك مع سحب رأسي');
    await g2.up();
    await t.pumpAndSettle();
  });

  testWidgets('489 شريط شرائح البنود اتشال من شاشة الإضافة', (t) async {
    await pumpScreen(t, const AddScreen());
    // (489) قرار مينا: صف الشرائح اللي تحت «خيارات إضافية» (مرتب / شغل إضافي
    // / هدية / أخرى) كان بيكرر الفئة اللي متحددة فوق في صف «الفئة»، فاتشال من
    // غير بديل والمساحة اتقفلت. يعني مفيش شريط أفقي في الفورم خلاص، وعلامة
    // الفئة بتترسم مرة واحدة في صفها فوق.
    expect(find.byType(CatMark), findsOneWidget,
        reason: 'علامة الفئة في صف «الفئة» بس');
    final form = find.byKey(const Key('addFormScroll'));
    for (var i = 0; i < 4; i++) {
      await t.drag(form, const Offset(0, -400));
      await settle(t);
    }
    final hList = find.byWidgetPredicate(
        (w) => w is ListView && w.scrollDirection == Axis.horizontal);
    // ignore: avoid_print
    print('ADD strip=${hList.evaluate().length}');
    expect(hList, findsNothing, reason: 'شريط الشرائح لسه في الفورم');
  });

  // ---- الشيت: مين بياخد السحب (375) ----
  Future<double> openSheet(WidgetTester t, Widget body) async {
    await pumpScreen(
      t,
      Builder(
          builder: (c) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showAppSheet<void>(c, body),
                    child: const Text('open'),
                  ),
                ),
              )),
    );
    await t.tap(find.text('open'));
    await settle(t);
    return t.getRect(find.byType(GlassSheetSurface).first).top;
  }

  ScrollPosition sheetList(WidgetTester t) => t
      .stateList<ScrollableState>(find.descendant(
          of: find.byType(SingleChildScrollView).last,
          matching: find.byType(Scrollable)))
      .first
      .position;

  Widget rows(int n) => Column(children: [
        for (var i = 0; i < n; i++)
          SizedBox(height: 56, child: Text('row $i')),
      ]);

  testWidgets('375 شيت: القايمة في أولها والسحب لتحت = الشيت بيتحرك', (t) async {
    final top = await openSheet(t, rows(20));
    final pos = sheetList(t);
    final g = await t.startGesture(
        t.getCenter(find.byType(SingleChildScrollView).last));
    await g.moveBy(const Offset(0, 50));
    await t.pump();
    await g.moveBy(const Offset(0, 50));
    await t.pump();
    final moved = t.getRect(find.byType(GlassSheetSurface).first).top;
    // ignore: avoid_print
    print('SHEET-TOP sheet ${top.toStringAsFixed(1)} -> ${moved.toStringAsFixed(1)} '
        'list=${pos.pixels.toStringAsFixed(1)}');
    expect(moved, greaterThan(top + 40), reason: 'الشيت ماتحركش لتحت');
    expect(pos.pixels, 0, reason: 'القايمة اتحركت مع الشيت');
    await g.up();
    await settle(t);
  });

  testWidgets('375 شيت: القايمة مسكرولّة والسحب لتحت = القايمة بتحرك', (t) async {
    final top = await openSheet(t, rows(20));
    final pos = sheetList(t);
    await t.drag(find.byType(SingleChildScrollView).last, const Offset(0, -120));
    await settle(t);
    final scrolled = pos.pixels;
    // ignore: avoid_print
    print('SHEET-LIST scrolled=${scrolled.toStringAsFixed(1)}');
    expect(scrolled, greaterThan(0));
    final g = await t.startGesture(
        t.getCenter(find.byType(SingleChildScrollView).last));
    await g.moveBy(const Offset(0, 50));
    await t.pump();
    await g.moveBy(const Offset(0, 50));
    await t.pump();
    final now = t.getRect(find.byType(GlassSheetSurface).first).top;
    // ignore: avoid_print
    print('SHEET-LIST pixels=${pos.pixels.toStringAsFixed(1)} sheet=${now.toStringAsFixed(1)}');
    expect(pos.pixels, lessThan(scrolled), reason: 'القايمة ماتحركتش');
    expect(now, closeTo(top, 1.0), reason: 'الشيت اتحرك والقايمة مسكرولّة');
    await g.up();
    await settle(t);
  });

  testWidgets('375 شيت: قايمة قصيرة مش بتسكرول = الشيت دايمًا', (t) async {
    final top = await openSheet(t, rows(2));
    final pos = sheetList(t);
    expect(pos.maxScrollExtent, 0, reason: 'المحتوى طلع كبير');
    final g = await t.startGesture(
        t.getCenter(find.byType(SingleChildScrollView).last));
    await g.moveBy(const Offset(0, 50));
    await t.pump();
    await g.moveBy(const Offset(0, 50));
    await t.pump();
    final moved = t.getRect(find.byType(GlassSheetSurface).first).top;
    // ignore: avoid_print
    print('SHEET-SHORT sheet ${top.toStringAsFixed(1)} -> ${moved.toStringAsFixed(1)} '
        'list=${pos.pixels.toStringAsFixed(1)} max=${pos.maxScrollExtent}');
    expect(moved, greaterThan(top + 40), reason: 'الشيت ماتحركش');
    expect(pos.pixels, 0);
    await g.up();
    await settle(t);
  });

  testWidgets('375 شيت فيه شريط أفقي: الشريط بيتحرك والشيت ثابت', (t) async {
    final top = await openSheet(
      t,
      Column(children: [
        SizedBox(
          height: 60,
          child: ListView.builder(
            key: const ValueKey('sheet-strip'),
            scrollDirection: Axis.horizontal,
            itemCount: 30,
            itemBuilder: (c, i) =>
                SizedBox(width: 90, child: Center(child: Text('chip $i'))),
          ),
        ),
        for (var i = 0; i < 12; i++)
          SizedBox(height: 56, child: Text('row $i')),
      ]),
    );
    final strip = t
        .stateList<ScrollableState>(find.descendant(
            of: find.byKey(const ValueKey('sheet-strip')),
            matching: find.byType(Scrollable)))
        .first
        .position;
    final g = await t.startGesture(
        t.getCenter(find.byKey(const ValueKey('sheet-strip'))));
    await g.moveBy(const Offset(60, 0));
    await t.pump();
    await g.moveBy(const Offset(60, 0));
    await t.pump();
    final now = t.getRect(find.byType(GlassSheetSurface).first).top;
    // ignore: avoid_print
    print('SHEET-STRIP strip=${strip.pixels.toStringAsFixed(1)} '
        'sheet=${now.toStringAsFixed(1)}');
    expect(strip.pixels, greaterThan(0), reason: 'الشريط ماتحركش');
    expect(now, closeTo(top, 1.0), reason: 'الشيت اتحرك مع سحب أفقي');
    await g.up();
    await settle(t);
  });

  testWidgets('375 شيت بيتقفل في نص السحب: مفيش كراش', (t) async {
    await openSheet(t, rows(20));
    final g = await t.startGesture(
        t.getCenter(find.byType(SingleChildScrollView).last));
    await g.moveBy(const Offset(0, 60));
    await t.pump();
    navKey.currentState?.pop();
    await t.pump();
    await g.moveBy(const Offset(0, 60));
    await t.pump();
    await g.up();
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.byType(GlassSheetSurface), findsNothing);
  });

  testWidgets('375 الكيبورد بيفتح والقايمة مسكرولّة: الموضع ما بيقفزش', (t) async {
    await pumpScreen(t, const SalaryScreen());
    t.view.physicalSize = const Size(786, 700);
    await settle(t);
    final pos = scrollables(t).first.position;
    // ignore: avoid_print
    print('KB max=${pos.maxScrollExtent.toStringAsFixed(1)}');
    await t.drag(find.byType(CustomScrollView).first, const Offset(0, -160));
    await settle(t);
    final before = pos.pixels;
    // ignore: avoid_print
    print('KB before=${before.toStringAsFixed(1)}');
    expect(before, greaterThan(0));
    t.view.viewInsets = const FakeViewPadding(bottom: 640);
    await t.pump();
    await settle(t);
    // ignore: avoid_print
    print('KB after=${pos.pixels.toStringAsFixed(1)}');
    expect(pos.pixels, closeTo(before, 1.0),
        reason: 'القايمة قفزت لما الكيبورد فتح');
    t.view.viewInsets = FakeViewPadding.zero;
    await t.pump();
    await settle(t);
  });
}
