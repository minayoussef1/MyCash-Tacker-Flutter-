// (456) ستيلز كارت الصوت على الرئيسية: عملية واحدة، عمليتين، خمس عمليات.
//   flutter test test/voice_card_still.dart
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

String _today() {
  final n = DateTime.now();
  return '${n.year.toString().padLeft(4, '0')}-'
      '${n.month.toString().padLeft(2, '0')}-'
      '${n.day.toString().padLeft(2, '0')}';
}

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      wallets: const [
        Wallet(id: 'w1', name: 'كاش', open: 4200),
        Wallet(id: 'w2', name: 'بنك', open: 900),
      ],
      rest: const {'lastW': 'w1'},
      // (465) صرف النهارده موجود، فالرئيسية اللي تحت الكارت حقيقية.
      tx: [
        Tx(id: 's1', type: 'expense', cat: 'أكل', amt: 120, note: 'فطار', date: _today(), w: 'w1'),
        Tx(id: 's2', type: 'expense', cat: 'بنزين', amt: 200, note: '', date: _today(), w: 'w1'),
      ],
    );

Widget _app(Widget home, {int? variant}) => ProviderScope(
      overrides: [
        appProvider.overrideWith((ref) => AppNotifier(_data())),
        if (variant != null) voiceCardVariant.overrideWith((ref) => variant),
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

/// خلفية بسيطة: كارت رصيد + سطرين، عشان يبان إن الكارت فوقها مش بدلها.
/// خلفية الرئيسية: كارت رصيد فوق، والكارت **مثبّت من تحت** فبيكبر لفوق.
Widget _homeBackdrop(Widget card) => Material(
      type: MaterialType.transparency,
      child: Stack(
      children: [
        Column(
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
                  style:
                      TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        Positioned(left: 12, right: 12, bottom: 16, child: card),
      ],
      ),
    );

/// محرك وهمي بيمشي على نفس مسار المايك الحقيقي.
/// بيقول جملة واحدة بس، أول ما المايك يفتح.
class _OneLine implements VoiceEngine {
  _OneLine(this.text);
  final String text;
  bool _sent = false;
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
    if (_sent) return;
    _sent = true;
    onResult(text, true);
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

class _Fake implements VoiceEngine {
  _Fake(this.text);
  final String text;
  bool _sent = false;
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
    if (!_sent && text.isNotEmpty) {
      _sent = true;
      onResult(text, true);
    }
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

const _five = 'اشتريت ب 1000 جنيه اكل وسلمت عمر صاحبي 300 جنيه ومسلفه عماد صاحبي '
    '500 جنيه ودفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب';
const _two = 'اشتريت ب 1000 جنيه اكل وقبضت 3000 جنيه مرتب';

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

  tearDown(() => VoiceComposer.debugRec = null);

  Future<void> shot(WidgetTester t, String said, String file,
      {int variant = 1,
      Future<void> Function(WidgetTester t)? tap}) async {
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
        key: key, child: _app(_homeBackdrop(VoiceCard(engine: _Fake(said), variant: variant)))));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    if (tap != null) {
      await tap(t);
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
    }
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/$file').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('CARDSTILL|$file|${b.size.width}x${b.size.height}');
  }

  testWidgets('458 ستيل ١: ترتيب قايمة بفواصل', (t) async {
    await shot(t, 'اشتريت ب 1000 جنيه اكل وسلمت صاحبي عمر 300 جنيه ومسلفة عماد '
        'صاحبي 500 جنيه ودفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب',
        'voice_card_461_v1.png', variant: 1);
  });

  testWidgets('458 ستيل ٢: قايمة من غير كبسولة', (t) async {
    await shot(t, 'اشتريت ب 1000 جنيه اكل وسلمت صاحبي عمر 300 جنيه ومسلفة عماد '
        'صاحبي 500 جنيه ودفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب',
        'voice_card_461_v2.png', variant: 2);
  });

  testWidgets('458 ستيل ٣: مجموعة iOS داخلية', (t) async {
    await shot(t, 'اشتريت ب 1000 جنيه اكل وسلمت صاحبي عمر 300 جنيه ومسلفة عماد '
        'صاحبي 500 جنيه ودفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب',
        'voice_card_461_v3.png', variant: 3);
  });

  testWidgets('456 ستيل صفر: فاضي والمايك شغال', (t) async {
    await shot(t, '', 'voice_card_456_empty.png');
  });

  testWidgets('456 ستيل أ: عملية واحدة', (t) async {
    await shot(t, 'سلفت عمر صاحبي 1000 جنيه', 'voice_card_456_one.png');
  });

  testWidgets('456 ستيل ب: عمليتين', (t) async {
    await shot(
        t,
        'اهو انا دوست على المايك سلفت عمر صاحبي 1000 جنيه ب 50 جنيه اكل',
        'voice_card_456_two.png');
  });

  // (463) ستة: بعد السقف، القايمة بتسكرول جوه الكارت والمايك ثابت.
  testWidgets('463 ستيل د: ست عمليات (سقف)', (t) async {
    await shot(
        t,
        'اشتريت ب 1000 جنيه اكل وسلمت عمر صاحبي 300 جنيه ومسلفه عماد صاحبي 500 '
        'جنيه ودفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب ودفعت 150 جنيه مواصلات',
        'voice_card_463_six.png', variant: 1);
  });

  testWidgets('463 ستيل و: ست عمليات ترتيب ٢ (سقف)', (t) async {
    await shot(
        t,
        'اشتريت ب 1000 جنيه اكل وسلمت عمر صاحبي 300 جنيه ومسلفه عماد صاحبي 500 '
        'جنيه ودفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب ودفعت 150 جنيه مواصلات',
        'voice_card_463_six_v2.png', variant: 2);
  });

  testWidgets('463 ستيل هـ: ست عمليات ترتيب ٣ (سقف)', (t) async {
    await shot(
        t,
        'اشتريت ب 1000 جنيه اكل وسلمت عمر صاحبي 300 جنيه ومسلفه عماد صاحبي 500 '
        'جنيه ودفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب ودفعت 150 جنيه مواصلات',
        'voice_card_463_six_v3.png', variant: 3);
  });

  // (464) الترتيب ٣، الصف لوحده: الرقم، الأيقونة، الكلمة، المبلغ.
  testWidgets('464 ستيل: الصف في الترتيب ٣', (t) async {
    await shot(t, _five, 'voice_card_464_row.png', variant: 3);
  });

  // (465) الصفوف اللي هو بيحكم عليها: أكل، مواصلات، بنزين، سلفة، دخل.
  testWidgets('465 ستيل: أيقونات الفئات', (t) async {
    await shot(
        t,
        'اشتريت ب 1000 جنيه اكل ودفعت 200 جنيه مواصلات ودفعت 200 جنيه بنزين '
        'وسلمت عمر صاحبي 300 جنيه وقبضت 3000 جنيه مرتب',
        'voice_card_465_icons.png',
        variant: 3);
  });

  // (465) نفس الصفوف على الرئيسية الحقيقية (مش خلفية الستيل) وفي الترتيب ٣.
  testWidgets('465 ستيل: الأيقونات على الرئيسية الحقيقية', (t) async {
    VoiceCard.debugEngine = _OneLine(
        'اشتريت ب 1000 جنيه اكل ودفعت 200 جنيه مواصلات ودفعت 200 جنيه بنزين '
        'وسلمت عمر صاحبي 300 جنيه وقبضت 3000 جنيه مرتب');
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
      child: _app(
        Scaffold(
          backgroundColor: Pal.light.page,
          resizeToAvoidBottomInset: false,
          body: HomeScreen(onGo: (_) {}),
        ),
        variant: 3,
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byIcon(CupertinoIcons.waveform).first);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 900));
    await t.pump(const Duration(milliseconds: 900));
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/voice_card_465_home_icons.png')
          .writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('CARDSTILL|voice_card_465_home_icons.png|${b.size.width}x${b.size.height}');
    VoiceCard.debugEngine = null;
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  });

  // (471) أسطح الكارت: الرمادي ورا، الخلايا بيضا، والجملة نص على السطح.
  testWidgets('471 ستيل: أسطح الكارت', (t) async {
    VoiceCard.debugEngine = _OneLine(
        'اشتريت ب 1000 جنيه اكل ودفعت 200 جنيه مواصلات ودفعت 200 جنيه بنزين '
        'وسلمت عمر صاحبي 300 جنيه وقبضت 3000 جنيه مرتب');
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
      child: _app(
        Scaffold(
          backgroundColor: Pal.light.page,
          resizeToAvoidBottomInset: false,
          body: HomeScreen(onGo: (_) {}),
        ),
        variant: 3,
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byIcon(CupertinoIcons.waveform).first);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 900));
    await t.pump(const Duration(milliseconds: 900));
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/voice_card_471_surfaces.png')
          .writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('CARDSTILL|voice_card_471_surfaces.png|${b.size.width}x${b.size.height}');
    VoiceCard.debugEngine = null;
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  });

  // (467) صف مفتوح للتحرير: المبلغ والاسم، والقايمة حواليه زي ما هي.
  testWidgets('467 ستيل: صف مفتوح للتحرير', (t) async {
    VoiceCard.debugEngine = _OneLine(
        'اشتريت ب 1000 جنيه اكل ودفعت 200 جنيه مواصلات ودفعت 200 جنيه بنزين '
        'وسلمت عمر صاحبي 300 جنيه وقبضت 3000 جنيه مرتب');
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
      child: _app(
        Scaffold(
          backgroundColor: Pal.light.page,
          resizeToAvoidBottomInset: false,
          body: HomeScreen(onGo: (_) {}),
        ),
        variant: 3,
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byIcon(CupertinoIcons.waveform).first);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 900));
    await t.pump(const Duration(milliseconds: 900));
    await t.tap(find.byKey(const ValueKey('voice-row-1')));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/voice_card_467_edit.png')
          .writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('CARDSTILL|voice_card_467_edit.png|${b.size.width}x${b.size.height}');
    VoiceCard.debugEngine = null;
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  });

  // (464) نفس الصف في الحالة اللي بيتظبط فيها: عملية واحدة.
  testWidgets('464 ستيل: صف واحد', (t) async {
    await shot(t, _two, 'voice_card_464_row2.png', variant: 3);
  });

  testWidgets('456 ستيل ج: خمس عمليات', (t) async {
    await shot(
        t,
        'اشتريت ب 1000 جنيه اكل وسلمت عمر صاحبي 300 جنيه ومسلفه عماد صاحبي 500 '
        'جنيه ودفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب',
        'voice_card_456_five.png');
  });
}
