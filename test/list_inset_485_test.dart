// (485) القوايم بتقف فوق الشريط العائم: الرئيسية فوق الكومبوزر، والسجل
// والتقارير والإعدادات والديون فوق الدوك.
//   flutter test test/list_inset_485_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/storage/store.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/dock.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/shell.dart';
import 'package:mycash/ui/status_bar.dart';

const _tr = Tr('ar');

AppData _data() {
  final d0 = isoDay(DateTime.now());
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      for (var i = 0; i < 6; i++)
        Tx(id: 'a$i', type: 'expense', cat: 'أكل', note: 'أكل', amt: 10 + i, date: d0, t: 700 + i, w: 'w1'),
    ],
    wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
    rest: const {'tourDone': true},
  );
}

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        color: Pal.light.page,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: _tr,
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: ColoredBox(
              color: Pal.light.page,
              child: DefaultTextStyle.merge(
                style: TextStyle(
                    fontFamily: 'PingAR',
                    color: Pal.light.text,
                    decoration: TextDecoration.none),
                child: StatusOverlays(child: w!),
              ),
            ),
          ),
        ),
        home: const Shell(),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('mycash485i');
    Store.resetForTest();
    Store.dirOverride = dir;
  });
  tearDown(() {
    Store.resetForTest();
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });
  setUpAll(() async {
    final loader = FontLoader('PingAR');
    for (final w in [400, 600, 700]) {
      loader.addFont(Future.value(ByteData.sublistView(
          File('test/fonts/Cairo-$w.ttf').readAsBytesSync())));
    }
    await loader.load();
    final ic = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('test/fonts/CupertinoIcons.ttf').readAsBytesSync())));
    await ic.load();
    final mi = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('test/fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
    await mi.load();
  });

  Future<void> boot(WidgetTester t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
  }

  // (487) العقد اتقلب بقرار مينا: الكومبوزر والدوك بقوا سطح سفلي واحد
  // متجمّد، والمحتوى بيفوت وراه بدل ما يقف فوقه. الحارس بقى:
  // ١) القايمة بتمتد ورا سطح الكومبوزر (مش بتقف عنده)،
  // ٢) والسطح المتجمّد (BackdropFilter) قاعد فوقها جوه الرئيسية،
  // ٣) والـsliver عنده بادينج سفلي يساوي سطح الكومبوزر + ارتفاعه + ١٦
  //    عشان آخر صف يقدر يتسكرول لحد فوق السطح.
  testWidgets('487 القايمة بتمتد ورا سطح الكومبوزر المتجمّد', (t) async {
    await boot(t);
    final list = find.descendant(
        of: find.byType(HomeScreen), matching: find.byType(CustomScrollView));
    final listRect = t.getRect(list.first);
    final composer = t.getRect(find.byKey(const ValueKey('home-composer')));
    // ignore: avoid_print
    print('HOME|listBottom=${listRect.bottom} composerTop=${composer.top}');
    // (494) العقد اتغيّر بقرار مينا: القايمة نفسها بتتقص عند حرف السطح
    // السفلي (نفس تعبير ارتفاعه) — أي صف تحته مش بيترسم خالص، عشان مفيش
    // حرف من الصف التالي يبان فوق الكومبوزر. السكرول زي ما هو.
    expect(listRect.bottom, lessThanOrEqualTo(composer.top),
        reason: 'القايمة بتتقص عند حرف السطح قبل الكومبوزر');
    // (488) اتشال الـBackdropFilter: حدّ الضباب كان بيسحب لون الصفحة اللي
    // تحت حرف الكارت فيبان خط أفقي بخمس درجات. العقد الجديد: سطح مصمت
    // بيتدرّج من الشفاف للون الصفحة على ٢٤pt — الكارت بيذوب فيه من غير حد،
    // والمحتوى اللي تحته مش مقروء لأن السطح مصمت.
    final surfaces = t
        .widgetList<DecoratedBox>(find.descendant(
            of: find.byType(HomeScreen), matching: find.byType(DecoratedBox)))
        .map((d) => d.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.gradient)
        .whereType<LinearGradient>()
        .where((g) => g.colors.length == 3 && g.colors.first.a == 0 && g.colors.last.a == 1);
    expect(surfaces, isNotEmpty,
        reason: 'سطح سفلي بيتلاشى من الشفاف للمصمت');
    expect(
        find.descendant(
            of: find.byType(HomeScreen), matching: find.byType(BackdropFilter)),
        findsNothing,
        reason: 'الضباب اتشال لأنه كان بيعمل خط عند الحد');
    await t.pump(const Duration(seconds: 4));
  });

  // (488) العقد اتقلب بقرار مينا: المحتوى بيفوت ورا الدوك لحد آخر الشاشة،
  // وآخر يوم بيقدر يتسكرول لفوق الشريط عشان يفضل قابل للوصول.
  testWidgets('488 قايمة السجل بتمشي ورا الدوك وآخر يوم بيطلع فوقه',
      (t) async {
    await boot(t);
    await t.tap(find.descendant(of: find.byType(AppDock), matching: find.bySemanticsLabel(_tr.t('nav_log'))));
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    final list = find.descendant(
        of: find.byType(LogScreen), matching: find.byType(CustomScrollView));
    final listRect = t.getRect(list.first);
    final dock = t.getRect(find.byType(AppDock));
    final screen = t.getRect(find.byType(Shell));
    // ignore: avoid_print
    print('LOG|listBottom=${listRect.bottom} dockTop=${dock.top}');
    expect(listRect.bottom, greaterThanOrEqualTo(screen.bottom - .5),
        reason: 'القايمة لازم توصل لآخر الشاشة عشان تعدي من ورا الدوك');
    final v = t
        .stateList<ScrollableState>(find.descendant(
            of: find.byType(LogScreen), matching: find.byType(Scrollable)))
        .firstWhere((s) => s.position.axis == Axis.vertical);
    v.position.jumpTo(v.position.maxScrollExtent);
    await t.pump(const Duration(milliseconds: 200));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    final cards =
        find.byWidgetPredicate((w) => '${w.runtimeType}' == '_DayCard');
    final last = t.getRect(cards.last);
    expect(last.bottom, lessThanOrEqualTo(dock.top),
        reason: 'آخر يوم لازم يسكرول لفوق الشريط');
    await t.pump(const Duration(seconds: 4));
  });
}
