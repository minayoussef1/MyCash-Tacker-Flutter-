// (456) نمو الكارت كحركة: المايك بيسمع جملة ورا جملة، والصفوف بتزيد
// والكارت بيكبر. فريمات حقيقية من الويدجت، بعدها بتتجمع mp4 بـffmpeg.
//   flutter test test/voice_card_grow_still.dart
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
import 'package:mycash/ui/voice_card.dart';
import 'package:mycash/ui/voice_composer.dart';
import 'shot.dart';

const _lines = [
  'سلفت عمر صاحبي 1000 جنيه',
  'ب 50 جنيه اكل',
  'ودفعت 200 جنيه بنزين',
  'ومسلفه عماد صاحبي 500 جنيه',
  'وقبضت 3000 جنيه مرتب',
];

class _Seq implements VoiceEngine {
  int _i = 0;
  @override
  Future<bool> init(
          {required void Function(String code) onError,
          required void Function(String status) onStatus}) async =>
      true;
  @override
  Future<void> listen(
      {required void Function(String text, bool isFinal) onResult,
      required void Function(double level) onLevel,
      required String localeId}) async {
    onLevel(0.6);
    if (_i >= _lines.length) return;
    final s = _lines[_i++];
    onResult(s, true);
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

AppData _data() => const AppData(
      settings: Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      wallets: [
        Wallet(id: 'w1', name: 'كاش', open: 4200),
        Wallet(id: 'w2', name: 'بنك', open: 900),
      ],
      rest: {'lastW': 'w1'},
      tx: [],
    );

Widget _app(Widget home) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(_data()))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        color: Pal.light.page,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(_data().settings),
            child: ColoredBox(
              color: Pal.light.page,
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                    fontFamily: 'PingAR',
                    color: Color(0xFF000000),
                    decoration: TextDecoration.none),
                child: w!,
              ),
            ),
          ),
        ),
        home: home,
      ),
    );

Widget _backdrop(Widget card) => Column(
      children: [
        const SizedBox(height: 70),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: 120,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
          ),
          alignment: Alignment.center,
          child: const Text('12,480 ج.م',
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 10),
        card,
        const Spacer(),
      ],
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

  testWidgets('456 نمو الكارت: 0 → 5 عمليات', (t) async {
    final dir = Directory('${shotDir().path}/card_grow_456');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);
    final key = GlobalKey();
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    await t.pumpWidget(RepaintBoundary(
        key: key, child: _app(_backdrop(VoiceCard(engine: _Seq())))));
    await t.pump(const Duration(milliseconds: 200));

    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    var n = 0;
    for (var i = 0; i < 150; i++) {
      await t.pump(const Duration(milliseconds: 40));
      if (i % 3 != 0) continue;
      n++;
      final idx = n;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1.5);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${shotDir().path}/card_grow_456/f${idx.toString().padLeft(3, '0')}.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
    }
    // ignore: avoid_print
    print('GROWFRAMES|$n');
  });
}
