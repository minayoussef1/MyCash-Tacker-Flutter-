// (379) ستيلز للشاشة المبنية نفسها (مش موك): الرئيسية الحقيقية بـ AppData
// مزروع، بتترسم في RepaintBoundary وبتتكتب PNG.
//   flutter test test/home_real_stills.dart
// ١ = يوم عادي، ٢ = يوم فاضي، ٣ = يوم تعدّى.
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

AppData _data({int extra = 0, bool empty = false, bool thin = false}) {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      if (!empty)
        Tx(
            id: 'a1',
            type: 'expense',
            cat: 'أكل',
            amt: 180,
            note: 'سوبر ماركت',
            date: d(0),
            t: 720,
            w: 'w1'),
      if (!empty)
        Tx(
            id: 'a2',
            type: 'expense',
            cat: 'مواصلات',
            amt: 115,
            note: 'تاكسي',
            date: d(0),
            t: 1000,
            w: 'w1'),
      // (386) عملية تالتة متغيرة قبل النهارده: التوقع محتاج ٣ عمليات
      // متغيرة على الأقل و٢ يوم على الأقل، ومن غيرها كارت الشهر مش بيظهر
      // أصلاً (kind = need).
      if (!empty)
        Tx(
            id: 'a0',
            type: 'expense',
            cat: 'أكل',
            amt: 240,
            note: 'غدا',
            date: d(5),
            t: 800,
            w: 'w1'),
      if (extra > 0)
        Tx(
            id: 'zz',
            type: 'expense',
            cat: 'أكل',
            amt: extra,
            note: 'عزومة',
            date: d(0),
            t: 1100,
            w: 'w1'),
      // صرف عالي في آخر أسبوع → متوسط يومي عالي → المتاح يكفي أيام قليلة
      // صرف ٧٠٠ كل يوم على آخر ١٠ أيام → متوسط يومي ~٢٤٣، والمتاح ~٥٥٥:
      // المدة تبقى يومين، فالسطر بيقولها.
      if (thin) ...[
        for (var i = 1; i <= 10; i++)
          Tx(
              id: 'th$i',
              type: 'expense',
              cat: 'أكل',
              amt: 700,
              note: 'مصاريف',
              date: d(i),
              t: 800,
              w: 'w1'),
      ],
      if (!empty)
        Tx(
            id: 'a3',
            type: 'income',
            cat: 'مرتب',
            amt: 8500,
            note: 'مرتب',
            date: d(10),
            t: 600,
            w: 'w2'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 1000),
      Wallet(id: 'w2', name: 'بنك', ico: '🏦', open: 5000)
    ],
    rest: {
      'tourDone': true,
      'rem': {'on': true, 'daily': true, 'due': true, 'time': '21:00'},
      'bills': [
        {'id': 'b1', 'name': 'إنترنت وكهرباء', 'amt': 650, 'day': 18},
      ],
    },
  );
}

Widget _app(AppData d, {bool dark = false}) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'PingAR',
            brightness: dark ? Brightness.dark : Brightness.light,
            scaffoldBackgroundColor:
                dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7)),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: dark ? Pal.dark : Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: w!,
          ),
        ),
        home: Scaffold(body: HomeScreen(onGo: (_) {})),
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
    try {
      // (384) الأيقونات بتتحل من اسم الحزمة كامل: IconData.fontPackage =
      // cupertino_icons، فالعيلة المطلوبة هي packages/cupertino_icons/CupertinoIcons.
      final data = await rootBundle
          .load('packages/cupertino_icons/assets/CupertinoIcons.ttf');
      for (final fam in [
        'CupertinoIcons',
        'packages/cupertino_icons/CupertinoIcons',
      ]) {
        final ci = FontLoader(fam)..addFont(Future.value(data));
        await ci.load();
      }
    } catch (e) {
      // ignore: avoid_print
      print('NOICONS|$e');
    }
  });

  final variants = <(int, String, AppData)>[
    (1, 'عادي', _data()),
    (2, 'فاضي', _data(empty: true)),
    (3, 'تعدّي', _data(extra: 400)),
    (4, 'المدة قصيرة', _data(thin: true)),
  ];

  for (final (v, name, data) in variants) {
    testWidgets('real still $v', (t) async {
      const dpr = 3.0;
      t.view.devicePixelRatio = dpr;
      t.view.physicalSize = const Size(393, 852) * dpr;
      // (522) نفس inset الآيفون الحقيقي في الفاتح والغامق: قرار layout
      // بيتقرأ من صورة لازم يتحسب على ٤٧ فوق و٣٤ تحت، مش على صفر.
      t.view.padding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      t.view.viewPadding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(key: key, child: const SizedBox()));
      await t.pumpWidget(RepaintBoundary(key: key, child: _app(data)));
      await t.pump(const Duration(milliseconds: 600));
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      // أيقونات PNG بتتحل بعد أول فريم: بنسيب الـIO الحقيقي يشتغل قبل اللقطة.
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2.0);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${shotDir().path}/home_real_v$v.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
      // ignore: avoid_print
      print('REALSTILL|$v|$name|${b.size.width}x${b.size.height}');
    });
  }

  testWidgets('real still dark', (t) async {
    const dpr = 3.0;
    t.view.devicePixelRatio = dpr;
    t.view.physicalSize = const Size(393, 852) * dpr;
    t.view.padding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
    t.view.viewPadding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
    addTearDown(t.view.reset);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(key: key, child: const SizedBox()));
    await t.pumpWidget(RepaintBoundary(key: key, child: _app(_data(), dark: true)));
    await t.pump(const Duration(milliseconds: 1200));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await t.pump();
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/home_real_dark.png')
          .writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('DARKSTILL|${b.size.width}x${b.size.height}');
  });
}
