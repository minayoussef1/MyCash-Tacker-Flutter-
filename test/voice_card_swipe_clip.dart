// (472) كليب التعتيم: الرئيسية الحقيقية وفيها صرف النهارده، بعدين الكارت بيطلع
// ويكبر مع كل جملة (سلفة، مواصلات، دخل)، وبعدين الحفظ بيقفل الكارت والعمليات
// بتنزل في قايمة الرئيسية. فريمات حقيقية من الويدجت، بتتجمع mp4 بـffmpeg.
//   flutter test test/voice_card_motion_clip.dart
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
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/voice_card.dart';
import 'package:mycash/ui/voice_composer.dart';
import 'shot.dart';

String _day(DateTime x) =>
    '${x.year.toString().padLeft(4, '0')}-'
    '${x.month.toString().padLeft(2, '0')}-'
    '${x.day.toString().padLeft(2, '0')}';

/// الجمل اللي بتتقال: سلفة، بعدين مواصلات، بعدين دخل.
const _lines = [
  'اشتريت ب 1000 جنيه اكل ودفعت 200 جنيه مواصلات ودفعت 200 جنيه بنزين '
      'وسلمت عمر صاحبي 300 جنيه وقبضت 3000 جنيه مرتب',
];

/// محرك مكتوب: بيقول جملة واحدة كل ما المايك يفتح، بعد وقفة قصيرة.
class _Scripted implements VoiceEngine {
  _Scripted(this.gap);
  final Duration gap;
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
    onLevel(0.7);
    if (_i >= _lines.length) return;
    final said = _lines[_i++];
    await Future<void>.delayed(gap);
    onLevel(0.9);
    onResult(said, true);
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

AppData _data() {
  final now = DateTime.now();
  final d = _day(now);
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    wallets: const [
      Wallet(id: 'w1', name: 'كاش', open: 4200),
      Wallet(id: 'w2', name: 'بنك', open: 900),
    ],
    rest: const {'lastW': 'w1'},
    // (465) صرف النهارده الحقيقي: الرئيسية مش فاضية قبل ما الكارت يطلع.
    tx: [
      Tx(id: 'h1', type: 'expense', cat: 'أكل', amt: 120, note: 'فطار', date: d, w: 'w1'),
      Tx(id: 'h2', type: 'expense', cat: 'بنزين', amt: 200, note: '', date: d, w: 'w1'),
    ],
  );
}

Widget _app(Widget home) => ProviderScope(
      overrides: [
        appProvider.overrideWith((ref) => AppNotifier(_data())),
        // (465) الكليب بالترتيب اللي هو اختاره: ٣.
        voiceCardVariant.overrideWith((ref) => 3),
      ],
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

  tearDown(() => VoiceCard.debugEngine = null);

  testWidgets('478 كليب: سحب الصف وحذفه', (t) async {
    final dir = Directory('${shotDir().path}/clip_478');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    dir.createSync(recursive: true);

    VoiceCard.debugEngine = _Scripted(const Duration(milliseconds: 80));
    VoiceComposer.debugRec = null;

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
      child: _app(Scaffold(
        backgroundColor: Pal.light.page,
        resizeToAvoidBottomInset: false,
        body: HomeScreen(onGo: (_) {}),
      )),
    ));
    await t.pump(const Duration(milliseconds: 300));

    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    var n = 0;
    Future<void> grab() async {
      n++;
      final idx = n;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1.5);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${shotDir().path}/clip_480/f${idx.toString().padLeft(4, '0')}.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
    }

    const step = Duration(milliseconds: 33);
    // الكارت بيفتح ويتستقر.
    await t.tap(find.byIcon(CupertinoIcons.waveform).first);
    for (var i = 0; i < 30; i++) {
      await grab();
      await t.pump(step);
    }
    // السحب للشمال، حركة يد حقيقية خطوة بخطوة.
    final row = find.byKey(const ValueKey('voice-row-1'));
    final c = t.getCenter(row);
    final g = await t.startGesture(c);
    for (var i = 0; i < 16; i++) {
      await g.moveBy(const Offset(7, 0));
      await grab();
      await t.pump(step);
    }
    await g.up();
    for (var i = 0; i < 12; i++) {
      await grab();
      await t.pump(step);
    }
    // الضغط على «حذف» المكشوف، وبعدها النتيجة كاملة في نفس اللقطة.
    await t.tap(find.byKey(const ValueKey('voice-swipe-delete')));
    for (var i = 0; i < 40; i++) {
      await grab();
      await t.pump(step);
    }
    // (480) وبعدها السحب على الاتجاه التاني: «تعديل» على الحرف اليمين،
    // والضغط عليه بيفتح الصف للتعديل — نفس اللقطة، من غير قطع.
    final row2 = find.byKey(const ValueKey('voice-row-1'));
    final c2 = t.getCenter(row2);
    final g2 = await t.startGesture(c2);
    for (var i = 0; i < 16; i++) {
      await g2.moveBy(const Offset(-7, 0));
      await grab();
      await t.pump(step);
    }
    await g2.up();
    for (var i = 0; i < 14; i++) {
      await grab();
      await t.pump(step);
    }
    await t.tap(find.byKey(const ValueKey('voice-swipe-edit')));
    for (var i = 0; i < 34; i++) {
      await grab();
      await t.pump(step);
    }
    // ignore: avoid_print
    print('CLIP|frames=$n');
    VoiceCard.debugEngine = null;
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  });
}
