import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/legal/legal.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/fonts.dart';
import 'package:mycash/main.dart';
import 'package:mycash/ui/add_screen.dart';
import 'package:mycash/ui/cat_picker.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/reports_screen.dart';
import 'package:mycash/ui/appearance_screens.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/today_card.dart';
import 'package:mycash/ui/settings_screen.dart';

class _TestApp extends AppNotifier {
  _TestApp(double zoom)
      : super(AppData(
          settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
          tx: const [
            Tx(
                id: 'test',
                type: 'expense',
                cat: 'أكل',
                amt: 180,
                date: '2026-12-01',
                w: 'cash')
          ],
          wallets: const [Wallet(id: 'cash', name: 'كاش', open: 1000)],
          rest: {
            'tourDone': true,
            'noBlur': true,
            'noAnim': true,
            'uiZoom': '$zoom',
            'font': 'PingAR'
          },
        ));

  Object? scale(String key) => state.rest[key];

  @override
  void setRest(String key, dynamic value) {
    state = state.copyWith(rest: {...state.rest, key: value});
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('PingAR');
    for (final weight in [400, 600, 700]) {
      loader.addFont(Future.value(
        ByteData.sublistView(
            File('test/fonts/Cairo-$weight.ttf').readAsBytesSync()),
      ));
    }
    await loader.load();
    loadedFonts.add('PingAR');
  });
  tearDownAll(() => loadedFonts.remove('PingAR'));
  const tr = Tr('ar');
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  const record = MethodChannel('com.llfbandit.record/messages');

  Future<_TestApp> start(WidgetTester t, Size size, double zoom) async {
    const dpr = 3.0;
    t.view.devicePixelRatio = dpr;
    t.view.physicalSize = size * dpr;
    t.view.viewPadding = const FakeViewPadding(top: 132, bottom: 102);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    final dir = Directory.systemTemp.createTempSync('mycash-zoom-test');
    File('${dir.path}/legal.json').writeAsStringSync('{"v":"$legalVersion"}');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathProvider, (_) async => dir.path);
    messenger.setMockMethodCallHandler(record, (_) async => null);
    addTearDown(() {
      messenger.setMockMethodCallHandler(pathProvider, null);
      messenger.setMockMethodCallHandler(record, null);
      dir.deleteSync(recursive: true);
    });
    final app = _TestApp(zoom);
    await t.runAsync(() async {
      await t.pumpWidget(ProviderScope(
        overrides: [appProvider.overrideWith((_) => app)],
        child: const MyCashApp(),
      ));
      final deadline = DateTime.now().add(const Duration(seconds: 3));
      while (find.byType(HomeScreen).evaluate().isEmpty &&
          DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await t.pump();
      }
    });
    expect(find.byType(HomeScreen), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    return app;
  }

  void checkGeometry(WidgetTester t, Finder screen, Size size, double zoom) {
    expect(screen, findsOneWidget);
    final ctx = t.element(screen);
    final actual = MediaQuery.of(ctx);
    expect(actual.size.width, closeTo(size.width / zoom, .01));
    expect(actual.size.height, closeTo(size.height / zoom, .01));
    expect(actual.devicePixelRatio, closeTo(3 * zoom, .01));
    // (379) كان بيقرا الـMediaQuery من RepaintBoundary اللقطة، واللقطة اتشالت
    // مع بقايا البلور المتجمّد. بدالها: أعلى نقطة جوه الزوم (AppScope) — قبل
    // ما أي شاشة تستهلك الإنست بـ SafeArea، فالقيم هي إنست الجهاز ÷ الزوم.
    final root = MediaQuery.of(t.element(find.byType(AppScope).first));
    expect(root.viewPadding.top * zoom, closeTo(44, .01));
    expect(root.viewPadding.bottom * zoom, closeTo(34, .01));
    expect(t.takeException(), isNull);
  }

  testWidgets(
      '115% on Home, Log, Reports, Settings and Appearance; slider reaches 85%',
      (t) async {
    const size = Size(393, 852);
    final app = await start(t, size, 1.15);
    checkGeometry(t, find.byType(HomeScreen), size, 1.15);
    // (379) الكارت بقى كارت النهارده، وبياخد طوله من محتواه: على ١١٥٪
    // المحتوى محتاج أكتر فالكارت بيطول بدل ما يعمل overflow.
    final cardH = t.getSize(find.byType(TodayCard)).height;
    // (379) كارت الحساب اللي مالوش متاح بيقصر (مفيش سطر «المتاح»)، فالمدى
    // بقى أوسع — المهم إنه بيطول مع المحتوى ومفيش overflow.
    expect(cardH, greaterThan(100));
    expect(cardH, lessThan(260));
    expect(t.takeException(), isNull);
    await t.tap(find.bySemanticsLabel(tr.t('nav_log')));
    await t.pumpAndSettle();
    checkGeometry(t, find.byType(LogScreen), size, 1.15);
    await t.tap(find.bySemanticsLabel(tr.t('nav_reports')));
    await t.pumpAndSettle();
    checkGeometry(t, find.byType(ReportsScreen), size, 1.15);
    await t.tap(find.bySemanticsLabel(tr.t('nav_settings')));
    await t.pumpAndSettle();
    checkGeometry(t, find.byType(SettingsScreen), size, 1.15);
    final appearance = find.text(tr.t('set_look')).last;
    await t.ensureVisible(appearance);
    await t.tap(appearance);
    await t.pumpAndSettle();
    checkGeometry(t, find.byType(AppearanceScreen), size, 1.15);

    final zoom =
        find.byWidgetPredicate((w) => w is CupertinoSlider && w.max == 1.15);
    await t.ensureVisible(zoom);
    final slider = t.widget<CupertinoSlider>(zoom);
    expect(slider.value, 1.15);
    expect(slider.min, .85);
    slider.onChanged!(.85);
    await t.pumpAndSettle();
    expect(app.scale('uiZoom'), '0.85');
    expect(app.scale('fontScale'), isNull);
    checkGeometry(t, find.byType(AppearanceScreen), size, .85);
  });

  testWidgets('115% on a narrow Home and the Add sheet with keyboard insets',
      (t) async {
    const size = Size(360, 800);
    await start(t, size, 1.15);
    final home = find.byType(HomeScreen);
    checkGeometry(t, home, size, 1.15);
    openAddScreen(t.element(home));
    await t.pumpAndSettle();
    final add = find.byType(AddScreen);
    expect(add, findsOneWidget);
    expect(t.takeException(), isNull);
    final category = find.text(tr.t('category')).first;
    await t.ensureVisible(category);
    await t.tap(category);
    await t.pumpAndSettle();
    final picker = find.byType(CatPickerSheet);
    expect(picker, findsOneWidget);
    expect(t.takeException(), isNull);
    Navigator.of(t.element(picker)).pop();
    await t.pumpAndSettle();
    t.view.viewInsets = const FakeViewPadding(bottom: 870);
    t.view.padding = const FakeViewPadding(top: 132);
    await t.pumpAndSettle();
    final sheetMQ = MediaQuery.of(t.element(add));
    expect(sheetMQ.viewInsets.bottom * 1.15, closeTo(290, .01));
    expect(t.takeException(), isNull);
  });
}
