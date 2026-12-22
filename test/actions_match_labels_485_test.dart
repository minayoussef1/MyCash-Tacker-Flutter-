// (485) كل زرار بيعمل اللي مكتوب عليه: السحب في السجل، قايمة الصف، وصفحة
// التفاصيل. الزرار المقلوب كان بيدوس «تكرار» فيحذف والعكس.
//   flutter test test/actions_match_labels_485_test.dart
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
import 'package:mycash/ui/dock.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/shell.dart';
import 'package:mycash/ui/status_bar.dart';
import 'package:mycash/ui/tx_detail.dart';

const _tr = Tr('ar');

AppData _data() {
  final d0 = isoDay(DateTime.now());
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(id: 'a1', type: 'expense', cat: 'أكل', note: 'أكل', amt: 50, date: d0, t: 770, w: 'w1'),
    ],
    wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
    rest: const {'tourDone': true},
  );
}

Widget _app(Widget home, AppData d) => ProviderScope(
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
        home: home,
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('mycash485');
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
  }

  testWidgets('485 صفحة التفاصيل: «حذف العملية» بتحذف', (t) async {
    await boot(t);
    final d = _data();
    await t.pumpWidget(_app(TxDetailPage(tx: d.tx.first, cur: 'ج.م'), d));
    await t.pump(const Duration(milliseconds: 300));
    final c = ProviderScope.containerOf(t.element(find.byType(TxDetailPage)));
    await t.tap(find.text(_tr.t('tx_delete')));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text(_tr.t('delete')).last);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 800));
    expect(c.read(appProvider).tx.length, 0, reason: 'الصف لازم يتشال');
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('485 قايمة الصف: «تكرار» بتكرر و«حذف» بتحذف', (t) async {
    await boot(t);
    final d = _data();
    await t.pumpWidget(_app(const Shell(), d));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    final c = ProviderScope.containerOf(t.element(find.byType(Shell)));
    // التاب التالت = السجل
    await t.tap(find.descendant(of: find.byType(AppDock), matching: find.bySemanticsLabel(_tr.t('nav_log'))));
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle(const Duration(milliseconds: 50));

    final row = find.text('أكل').first;
    await t.longPress(row);
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    expect(find.text(_tr.t('duplicate')), findsWidgets);
    await t.tap(find.text(_tr.t('duplicate')).last);
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 800));
    expect(c.read(appProvider).tx.length, 2,
        reason: '«تكرار» بتضيف نسخة وماتمسحش الأصل');
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('485 السحب في السجل: البلاطة الشمال «تكرار» بتكرر', (t) async {
    await boot(t);
    final d = _data();
    await t.pumpWidget(_app(const Shell(), d));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    final c = ProviderScope.containerOf(t.element(find.byType(Shell)));
    await t.tap(find.descendant(of: find.byType(AppDock), matching: find.bySemanticsLabel(_tr.t('nav_log'))));
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle(const Duration(milliseconds: 50));

    final row = find.text('أكل').first;
    final rect = t.getRect(row);
    await t.drag(row, const Offset(150, 0));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 200));
    // ignore: avoid_print
    print('TILES|${t.widgetList(find.text(_tr.t('duplicate'))).length} '
        '|rect=${rect.left},${rect.center.dy}');
    // البلاطة الشمال (أول ٨٨ نقطة من الشريط) = «تكرار» في RTL
    await t.tapAt(Offset(56, rect.center.dy));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 800));
    expect(c.read(appProvider).tx.length, 2,
        reason: 'دوس «تكرار» بيعمل نسخة، مش حذف');
    await t.pump(const Duration(seconds: 6));
  });
}
