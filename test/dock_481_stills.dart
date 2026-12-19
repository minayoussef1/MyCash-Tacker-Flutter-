// (481) الدوك: ستيل لكل تاب والكبسولة في نصّه، وكليب بيسحب الكبسولة على
// التابات الأربعة وبيقف على كل واحد.
//
// تحذير لازم يتقال مع أي صورة من هنا: شادر العدسة مش بيشتغل في بيئة
// الاختبار (ImageFilter.isShaderFilterSupported = false)، فالصور دي بتوري
// الهندسة — الشريط، الكبسولة، الأسماء مرة واحدة، البلور — ومش بتوري
// الانكسار نفسه.
//   flutter test test/dock_481_stills.dart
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
import 'package:mycash/ui/shell.dart';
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
    wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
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
        home: const Shell(),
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

  Future<void> shoot(WidgetTester t, GlobalKey key, String file) async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/$file').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('DOCKSTILL|$file|${b.size.width}x${b.size.height}');
  }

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

  // ستيل لكل تاب والكبسولة في نصّه.
  testWidgets('481 ستيل لكل تاب', (t) async {
    final key = await boot(t);
    const keys = ['nav_home', 'nav_reports', 'nav_log', 'nav_settings'];
    for (var i = 0; i < keys.length; i++) {
      await t.tap(find.text(const Tr('ar').t(keys[i])));
      await t.pump(const Duration(milliseconds: 700));
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      await shoot(t, key, 'dock_481_tab${i + 1}.png');
    }
  });

  // كليب: سحب الكبسولة على التابات الأربعة، وقفة على كل واحد.
  testWidgets('481 كليب السحب', (t) async {
    final key = await boot(t);
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    var n = 0;
    Future<void> grab() async {
      n++;
      final idx = n;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1.5);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${shotDir().path}/clip_481/f${idx.toString().padLeft(4, '0')}.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
    }

    const step = Duration(milliseconds: 33);
    // سحب واحد متواصل من التاب اليمين للشمال، ووقفة على كل تاب.
    final c0 = t.getCenter(find.byKey(const ValueKey('dock-slot-0')));
    final g = await t.startGesture(c0);
    for (var i = 0; i < 14; i++) {
      await grab();
      await t.pump(step);
    }
    for (var i = 1; i < 4; i++) {
      final c = t.getCenter(find.byKey(ValueKey('dock-slot-$i')));
      final from = t.getCenter(find.byKey(ValueKey('dock-slot-${i - 1}')));
      final dx = c.dx - from.dx;
      for (var k = 0; k < 6; k++) {
        await g.moveBy(Offset(dx / 6, 0));
        await grab();
        await t.pump(step);
      }
      for (var k = 0; k < 12; k++) {
        await grab();
        await t.pump(step);
      }
    }
    await g.up();
    for (var i = 0; i < 12; i++) {
      await grab();
      await t.pump(step);
    }
    // ignore: avoid_print
    print('CLIP|frames=$n');
  });
}
