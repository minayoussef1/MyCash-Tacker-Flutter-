// (467) إيه اللي بيحصل للكارت لما الكيبورد تطلع: بيطلع، ولا القايمة بتصغر،
// والصف المفتوح بيفضل فوق الكيبورد؟ نفس ترتيب الشل الحقيقي:
// Scaffold (resizeToAvoidBottomInset الافتراضي) > SafeArea > HomeScreen.
//   flutter test test/voice_card_keyboard_test.dart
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
      tx: [
        Tx(id: 's1', type: 'expense', cat: 'أكل', amt: 120, note: 'فطار', date: _today(), w: 'w1'),
      ],
    );

Widget _app(Widget home) => ProviderScope(
      overrides: [
        appProvider.overrideWith((ref) => AppNotifier(_data())),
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

const _five = 'اشتريت ب 1000 جنيه اكل ودفعت 200 جنيه مواصلات ودفعت 200 جنيه بنزين '
    'وسلمت عمر صاحبي 300 جنيه وقبضت 3000 جنيه مرتب';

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

  testWidgets('467 الكيبورد: الكارت بيطلع والصف المفتوح بيفضل باين', (t) async {
    VoiceCard.debugEngine = _OneLine(_five);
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
          body: SafeArea(child: HomeScreen(onGo: (_) {})),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byIcon(CupertinoIcons.waveform).first);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 900));
    await t.pump(const Duration(milliseconds: 900));

    Rect r(String k) => t.getRect(find.byKey(ValueKey(k)));
    final card0 = r('voice-card');
    final rows0 = r('voice-card-rows');
    // ignore: avoid_print
    print('KB|before|card=${card0.top.toStringAsFixed(1)}..${card0.bottom.toStringAsFixed(1)}'
        '|rows=${rows0.height.toStringAsFixed(1)}');

    // (467) الصف بيتفتح، وبعدها الكيبورد بتطلع (٣٣٦ = كيبورد عربي على ٨٥٢).
    await t.tap(find.byKey(const ValueKey('voice-row-1')));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    t.view.viewInsets = const FakeViewPadding(bottom: 336);
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }

    final card1 = r('voice-card');
    final rows1 = r('voice-card-rows');
    final amt = r('voice-field-amount');
    // ignore: avoid_print
    print('KB|after|card=${card1.top.toStringAsFixed(1)}..${card1.bottom.toStringAsFixed(1)}'
        '|rows=${rows1.height.toStringAsFixed(1)}'
        '|amount=${amt.top.toStringAsFixed(1)}..${amt.bottom.toStringAsFixed(1)}'
        '|kbTop=${(852 - 336).toStringAsFixed(1)}');

    // (469) الكاريت: بيتحسب على الحقل نفسه، لازم يقع في النص اليمين.
    await t.tap(find.byKey(const ValueKey('voice-field-amount')));
    await t.pump(const Duration(milliseconds: 200));
    final ed = t.state<EditableTextState>(find.descendant(
        of: find.byKey(const ValueKey('voice-field-amount')),
        matching: find.byType(EditableText)));
    final re = ed.renderEditable;
    final origin = re.localToGlobal(Offset.zero);
    final caret = re.getLocalRectForCaret(TextPosition(
        offset: ed.textEditingValue.text.length));
    final caretX = origin.dx + caret.left;
    // ignore: avoid_print
    print('CARET|x=${caretX.toStringAsFixed(1)}'
        '|field=${amt.left.toStringAsFixed(1)}..${amt.right.toStringAsFixed(1)}'
        '|mid=${amt.center.dx.toStringAsFixed(1)}'
        '|text=${ed.textEditingValue.text}');
    expect(caretX, greaterThan(amt.center.dx),
        reason: 'الكاريت لازم يبقى في النص اليمين من الحقل في RTL');

    final sc = t.state<ScrollableState>(find.descendant(
        of: find.byKey(const ValueKey('voice-card-rows')),
        matching: find.byType(Scrollable)).first);
    // ignore: avoid_print
    print('SCROLL|pixels=${sc.position.pixels.toStringAsFixed(1)}'
        '|max=${sc.position.maxScrollExtent.toStringAsFixed(1)}'
        '|viewport=${sc.position.viewportDimension.toStringAsFixed(1)}');
    for (var i = 0; i < 5; i++) {
      final r = t.getRect(find.byKey(ValueKey('voice-row-$i')));
      // ignore: avoid_print
      print('ROW$i|${r.top.toStringAsFixed(1)}..${r.bottom.toStringAsFixed(1)}');
    }

    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/voice_card_470_keyboard_whole.png')
          .writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('CARDSTILL|voice_card_470_keyboard_whole.png|${b.size.width}x${b.size.height}');
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  });
}
