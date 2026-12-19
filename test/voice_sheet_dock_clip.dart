// (483) كليب وستيلز: شيت الصوت جوه الشل الحقيقي مع الدوك.
//   flutter test test/voice_sheet_dock_clip.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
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
import 'package:mycash/ui/dock.dart';
import 'package:mycash/ui/voice_card.dart';
import 'package:mycash/ui/voice_composer.dart';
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


class _Slow implements VoiceEngine {
  _Slow(this.text, this.gap);
  final String text;
  final Duration gap;
  bool _sent = false;
  @override
  Future<bool> init(
          {required void Function(String) onError,
          required void Function(String) onStatus}) async =>
      true;
  @override
  Future<void> listen(
      {required void Function(String, bool) onResult,
      required void Function(double) onLevel,
      required String localeId}) async {
    onLevel(0.7);
    if (_sent) return;
    _sent = true;
    await Future<void>.delayed(gap);
    onLevel(0.9);
    onResult(text, true);
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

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

  Future<GlobalKey> boot(WidgetTester t, String said, Duration gap) async {
    VoiceCard.debugEngine = _Slow(said, gap);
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

  testWidgets('483أ التسجيل فوق الدوك', (t) async {
    final key = await boot(
        t, 'دفعت 200 جنيه بنزين ودفعت 100 جنيه اكل', const Duration(seconds: 3));
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    var n = 0;
    Future<void> grab() async {
      n++;
      final idx = n;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1.5);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/clip_483a/f${idx.toString().padLeft(4, '0')}.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
    }

    const step = Duration(milliseconds: 33);
    await t.tap(find.byIcon(CupertinoIcons.waveform).first);
    for (var i = 0; i < 110; i++) {
      await grab();
      await t.pump(step);
    }
    await shoot(t, key, 'voice_sheet_483_recording.png');
    // ignore: avoid_print
    print('CLIPA|frames=$n');
    await t.pump(const Duration(seconds: 4));
    VoiceCard.debugEngine = null;
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  });

  testWidgets('483ب السحب والرجوع', (t) async {
    final key = await boot(
        t, 'دفعت 200 جنيه بنزين ودفعت 100 جنيه اكل', Duration.zero);
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    var n = 0;
    Future<void> grab() async {
      n++;
      final idx = n;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1.5);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/clip_483b/f${idx.toString().padLeft(4, '0')}.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
    }

    const step = Duration(milliseconds: 33);
    await t.tap(find.byIcon(CupertinoIcons.waveform).first);
    for (var i = 0; i < 40; i++) {
      await grab();
      await t.pump(step);
    }
    final row = find.byKey(const ValueKey('voice-row-1'));
    final g = await t.startGesture(t.getCenter(row));
    for (var i = 0; i < 8; i++) {
      await g.moveBy(const Offset(12, 0));
      await grab();
      await t.pump(step);
    }
    await g.up();
    for (var i = 0; i < 10; i++) {
      await grab();
      await t.pump(step);
    }
    await shoot(t, key, 'voice_sheet_483_parsed_open.png');
    final g2 = await t.startGesture(t.getCenter(row));
    for (var i = 0; i < 10; i++) {
      await g2.moveBy(const Offset(-10, 0));
      await grab();
      await t.pump(step);
    }
    await g2.up();
    for (var i = 0; i < 20; i++) {
      await grab();
      await t.pump(step);
    }
    await t.tapAt(const Offset(196, 300));
    for (var i = 0; i < 15; i++) {
      await grab();
      await t.pump(step);
    }
    // ignore: avoid_print
    print('CLIP|frames=$n');
    VoiceCard.debugEngine = null;
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  });
}
