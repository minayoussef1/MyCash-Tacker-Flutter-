// (485) ستيلات: آخر القايمة في الرئيسية، آخر القايمة في السجل، وصف السجل
// مفتوح بالبلاطتين.
//   flutter test test/stills_485.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/shell.dart';
import 'package:mycash/ui/status_bar.dart';

const _tr = Tr('ar');

AppData _data() {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      for (var i = 0; i < 8; i++)
        Tx(
            id: 'a$i',
            type: 'expense',
            cat: i.isEven ? 'أكل' : 'مواصلات',
            note: i.isEven ? 'أكل' : 'مواصلات الشغل',
            amt: 40 + i * 7,
            date: d(i ~/ 3),
            t: 700 + i * 30,
            w: 'w1'),
      Tx(id: 'x1', type: 'transfer', amt: 96, date: d(0), t: 656, w: 'w1', w2: 'w2'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'Cash', open: 4200),
      Wallet(id: 'w2', name: 'Bank', open: 2000),
    ],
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
    dir = Directory.systemTemp.createTempSync('mycash485s');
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

  Future<GlobalKey> boot(WidgetTester t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
        key: key, child: Container(color: Pal.light.page, child: _app(_data()))));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    return key;
  }

  Future<void> shoot(WidgetTester t, GlobalKey key, String file) async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/$file').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('STILL|$file|${b.size.width}x${b.size.height}');
  }

  Future<void> toBottom(WidgetTester t, Finder list) async {
    for (var i = 0; i < 6; i++) {
      await t.drag(list, const Offset(0, -320));
      await t.pump(const Duration(milliseconds: 120));
    }
    await t.pumpAndSettle(const Duration(milliseconds: 60));
  }

  testWidgets('485أ آخر قايمة الرئيسية', (t) async {
    final key = await boot(t);
    final list = find.descendant(
        of: find.byType(HomeScreen), matching: find.byType(CustomScrollView));
    await toBottom(t, list.first);
    await shoot(t, key, 'home_end_485.png');
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('485ب آخر قايمة السجل', (t) async {
    final key = await boot(t);
    await t.tap(find.text(_tr.t('nav_log')).last);
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    final list = find.byType(CustomScrollView).last;
    await toBottom(t, list);
    await shoot(t, key, 'log_end_485.png');
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('485ج صف السجل مفتوح', (t) async {
    final key = await boot(t);
    await t.tap(find.text(_tr.t('nav_log')).last);
    await t.pump(const Duration(milliseconds: 400));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    // صف عملية مفردة، مش عنوان مجموعة
    final row = find.textContaining('47.00').first;
    final rect = t.getRect(row);
    await t.drag(row, const Offset(150, 0));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 200));
    // ignore: avoid_print
    print('ROW|${rect.center.dy}');
    await shoot(t, key, 'log_swipe_485.png');
    await t.pump(const Duration(seconds: 4));
  });
}
