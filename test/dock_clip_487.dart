// (487) كليب الدوك على ٢٣١: من الراحة → دوس على تاب تاني (السبرينج بيمشي)
// → ضغط مطوّل على تاب (الكبسولة بتكبر ٧٨/٥٦ والأيقونة ١٫١٢ → ١٫٢) → سيب.
//   flutter test test/dock_clip_487.dart
// فريمات حقيقية من Shell، مش من هارنس بخلفية مصطنعة.
// اللي مش بيتثبت هنا: شادر الانكسار والبلور (مش بيترسموا في الهارنس)
// والظل (بيترسم من غير blur).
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
import 'package:mycash/ui/shell.dart';
import 'package:mycash/ui/status_bar.dart';
import 'shot.dart';

const Tr _tr = Tr('ar');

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
        debugShowCheckedModeBanner: false,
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
    dir = Directory.systemTemp.createTempSync('mycash487clip');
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

  testWidgets('487 كليب الدوك', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);

    final key = GlobalKey();
    final out = Directory('${shotDir().path}/clip_487')
      ..createSync(recursive: true);
    for (final f in out.listSync()) {
      f.deleteSync();
    }
    await t.pumpWidget(RepaintBoundary(
        key: key,
        child: Container(color: Pal.light.page, child: _app(_data()))));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));

    var shot = 0;
    Future<void> grab() async {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2.0);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${out.path}/f${shot.toString().padLeft(3, '0')}.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
      shot++;
    }

    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await t.pump(const Duration(milliseconds: 16));
    await grab();
    shot = 0;

    for (var i = 0; i < 6; i++) {
      await grab();
      await t.pump(const Duration(milliseconds: 16));
    }
    await t.tap(find.text(_tr.t('nav_log')));
    for (var i = 0; i < 18; i++) {
      await t.pump(const Duration(milliseconds: 16));
      await grab();
    }
    await t.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 4; i++) {
      await grab();
      await t.pump(const Duration(milliseconds: 16));
    }
    final home = find.text(_tr.t('nav_home'));
    final g = await t.startGesture(t.getCenter(home));
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 16));
      await grab();
    }
    await g.up();
    for (var i = 0; i < 18; i++) {
      await t.pump(const Duration(milliseconds: 16));
      await grab();
    }
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    await grab();
    // ignore: avoid_print
    print('CLIP|clip_487|$shot frames|${out.path}');
  });
}
