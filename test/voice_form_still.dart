// (437) ستيلز فورم الصوت: (أ) وهو بيتكلم، (ب) بعد ✓ والفورم مسكرول لآخره.
//   flutter test test/voice_form_still.dart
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
import 'package:mycash/ui/add_screen.dart';
import 'package:mycash/ui/voice_composer.dart';
import 'shot.dart';

const _said = 'قهوة ٤٠ جنيه من سوبر ماركت';

AppData _data() {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      for (var i = 0; i < 3; i++)
        Tx(
            id: 'e$i',
            type: 'expense',
            cat: 'أكل',
            amt: 90 + i * 35,
            note: 'سوبر ماركت',
            date: d(i),
            t: 700 + i * 40,
            w: 'w1'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'كاش', open: 4200),
      Wallet(id: 'w2', name: 'بنك', open: 900),
    ],
    rest: const {'tourDone': true},
  );
}

Widget _app(AppData d, Widget home) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        color: Pal.light.page,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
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

List<double> _levels() => [
      for (var i = 0; i < kVoiceSlots; i++)
        i < 3 || i > kVoiceSlots - 4
            ? 0.0
            : (0.3 + 0.7 * (i % 7) / 7) * (i % 5 == 0 ? .5 : 1.0),
    ];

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

  setUp(() {
    VoiceComposer.debugRec = (wave: _levels(), clock: '00:03.40', text: _said);
  });
  tearDown(() => VoiceComposer.debugRec = null);

  Future<void> shot(WidgetTester t, Widget body, String file) async {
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
        key: key,
        child: ColoredBox(color: Pal.light.page, child: _app(_data(), body))));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/$file').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('FORMSTILL|$file|${b.size.width}x${b.size.height}');
  }

  testWidgets('437 ستيل أ: بيتكلم والفورم وراه', (t) async {
    await shot(t, const AddScreen(voice: true), 'voice_form_a.png');
  });

  testWidgets('437 ستيل ب: بعد ✓ والفورم لآخره', (t) async {
    final key = GlobalKey();
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    await t.pumpWidget(RepaintBoundary(
        key: key,
        child: ColoredBox(
            color: Pal.light.page,
            child: _app(_data(), const AddScreen(voice: true)))));
    await t.pump(const Duration(milliseconds: 400));

    await t.tap(find.descendant(
        of: find.byType(VoiceComposer),
        matching: find.byIcon(CupertinoIcons.checkmark)));
    await t.pump(const Duration(milliseconds: 400));

    // الفورم لآخره: آخر صف لازم يبان كامل فوق الشريط.
    final scroll = find.byKey(const Key('addFormScroll'));
    for (var i = 0; i < 8; i++) {
      await t.drag(scroll, const Offset(0, -320));
      await t.pump(const Duration(milliseconds: 120));
    }
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));

    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/voice_form_b.png').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('FORMSTILL|voice_form_b.png|${b.size.width}x${b.size.height}');
  });
}
