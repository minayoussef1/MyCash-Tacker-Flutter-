// (425) ستيل الرئيسية بحجم الجهاز: كارت المحافظ الجديد، والسجل تحته.
//   flutter test test/home_wallets_still.dart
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
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/home_screen.dart';
import 'shot.dart';

AppData _data() {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      for (var i = 0; i < 6; i++)
        Tx(
            id: 'e$i',
            type: i == 2 ? 'income' : 'expense',
            cat: i.isEven ? 'أكل' : 'مواصلات',
            amt: 90 + i * 35,
            note: i.isEven ? 'سوبر ماركت' : 'تاكسي',
            date: i < 3 ? d(0) : d(i),
            t: 700 + i * 40,
            w: 'w1'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 1000),
      Wallet(id: 'w2', name: 'بنك', ico: '🏦', open: 9000),
      Wallet(id: 'w3', name: 'فودافون كاش', ico: '📱', open: 3080),
    ],
    rest: const {'tourDone': true},
  );
}

Widget _app(AppData d, {Pal pal = Pal.light}) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        color: pal.page,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: pal,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            // زي جذر التطبيق بالحرف: main.dart بيحط لون النص من البالِت.
            child: ColoredBox(
              color: pal.page,
              child: DefaultTextStyle.merge(
              style: TextStyle(
                  fontFamily: 'PingAR',
                  color: pal.text,
                  decoration: TextDecoration.none),
                child: w!,
              ),
            ),
          ),
        ),
        home: HomeScreen(onGo: (_) {}),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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

  Future<void> shoot(WidgetTester t, Pal pal, String file) async {
    final key = GlobalKey();
    // (425) الصفحة لازم تترسم: من غير خلفية صريحة الـPNG بيطلع شفاف
    // وباين أسود، والنص الغامق عليه يختفي — ده كان عيب في الهارنس مش في التطبيق.
    await t.pumpWidget(RepaintBoundary(
        key: key,
        child: Container(color: pal.page, child: _app(_data(), pal: pal))));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/$file').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('HOMESTILL|$file|${b.size.width}x${b.size.height}');
  }

  testWidgets('425 الرئيسية: كارت المحافظ والسجل (فاتح وغامق)', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    await shoot(t, Pal.light, 'home_425.png');
    await shoot(t, Pal.dark, 'home_425_dark.png');
  });

  testWidgets('unused', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(key: key, child: _app(_data())));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/home_425.png').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // كم صف سجل ظاهر في أول شاشة؟
    final rows = find.text('سوبر ماركت');
    // ignore: avoid_print
    print('HOMESTILL|${b.size.width}x${b.size.height}|logRows=${rows.evaluate().length}');
  });
}
