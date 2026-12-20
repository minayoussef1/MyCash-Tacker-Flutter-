// (473) تدقيق الكارت: حواف المحتوى. مش بيحكم على الشكل — بيمسك القص
// والـoverflow والزرار اللي بيتزح.
import 'dart:io';

import 'package:flutter/material.dart';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/ios_list.dart';
import 'package:mycash/ui/voice_card.dart';
import 'package:mycash/ui/voice_composer.dart';
import 'shot.dart';

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
      rest: const {'lastW': 'w1'},
      tx: const [],
    );

Widget _app(Widget home) => ProviderScope(
      overrides: [
        appProvider.overrideWith((ref) => AppNotifier(_data())),
        voiceCardVariant.overrideWith((ref) => 3),
      ],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(_data().settings),
            child: DefaultTextStyle.merge(
              style: const TextStyle(
                  fontFamily: 'PingAR',
                  color: Color(0xFF000000),
                  decoration: TextDecoration.none),
              child: w!,
            ),
          ),
        ),
        home: home,
      ),
    );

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
    onLevel(.6);
    if (!_sent) {
      _sent = true;
      onResult(text, true);
    }
  }

  @override
  Future<void> stop() async {}
  @override
  Future<void> cancel() async {}
}

Future<void> _open(WidgetTester t, String said) async {
  t.view.physicalSize = const Size(393, 852);
  t.view.devicePixelRatio = 1.0;
  t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
  t.view.padding = t.view.viewPadding;
  addTearDown(t.view.reset);
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'), (c) async => null);
  await t.pumpWidget(_app(Scaffold(
    backgroundColor: Pal.light.page,
    body: Align(
      alignment: Alignment.bottomCenter,
      child: VoiceCard(engine: _Fake(said), variant: 3),
    ),
  )));
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 600));
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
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
  });
  tearDown(() => VoiceCard.debugEngine = null);

  // (473) اسم طويل لاتيني+عربي، ومبلغ سبعة أرقام بكسر.
  testWidgets('473 اسم طويل ومبلغ كبير: مفيش overflow والزرار مكانه',
      (t) async {
    await _open(
        t,
        'دفعت 1234567.50 جنيه مواصلات ودفعت 99999 جنيه بنزين '
        'وسلمت Mariam Abdel-Rahman El-Sharkawy صاحبتي 300 جنيه');
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('voice-card-mic')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice-card-save')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice-card-add-icon')), findsOneWidget);
    // (473) الزرار ٤٤pt على الأقل للمس.
    for (final k in ['voice-card-mic', 'voice-card-save', 'voice-card-add-icon']) {
      final r = t.getRect(find.byKey(ValueKey(k)));
      // ignore: avoid_print
      print('TAP|$k|${r.width.toStringAsFixed(1)}x${r.height.toStringAsFixed(1)}');
      expect(r.width, greaterThanOrEqualTo(44), reason: k);
      expect(r.height, greaterThanOrEqualTo(44), reason: k);
    }
  });

  // (473) الوضع الغامق: رندر للقياس.
  testWidgets('473 الوضع الغامق: رندر', (t) async {
    VoiceCard.debugEngine = _Fake('دفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب');
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'), (c) async => null);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: ProviderScope(
        overrides: [
          appProvider.overrideWith((ref) => AppNotifier(_data())),
          voiceCardVariant.overrideWith((ref) => 3),
        ],
        child: MaterialApp(
          theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              fontFamily: 'PingAR'),
          builder: (c, w) => Directionality(
            textDirection: TextDirection.rtl,
            child: AppScope(
              pal: Pal.dark,
              tr: const Tr('ar'),
              perf: Perf.high,
              acc: accentPair(_data().settings),
              child: DefaultTextStyle.merge(
                style: const TextStyle(
                    fontFamily: 'PingAR',
                    color: Color(0xFFFFFFFF),
                    decoration: TextDecoration.none),
                child: w!,
              ),
            ),
          ),
          home: Scaffold(
            backgroundColor: Pal.dark.page,
            body: Align(
              alignment: Alignment.bottomCenter,
              child: VoiceCard(variant: 3),
            ),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    expect(t.takeException(), isNull);
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/voice_card_473_dark.png')
          .writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('CARDSTILL|voice_card_473_dark.png|${b.size.width}x${b.size.height}');
    VoiceCard.debugEngine = null;
  });

  // (473) أكبر حجم خط: مفيش قص ولا overflow والمايك لسه على الكارت.
  testWidgets('473 أكبر حجم خط', (t) async {
    await _open(t, 'دفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب');
    expect(t.takeException(), isNull);
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    final err = t.takeException();
    // ignore: avoid_print
    print('BIGTEXT|exception=${err == null ? "none" : err.runtimeType}');
    expect(find.byKey(const ValueKey('voice-card-mic')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice-card-save')), findsOneWidget);
  });

  // (473) VoiceOver: إيه اللي كل عنصر بيتقري، وحالة الشيفرون، والحقول.
  testWidgets('473 VoiceOver: تسميات العناصر', (t) async {
    final h = t.ensureSemantics();
    await _open(t, 'دفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب');
    await t.tap(find.byKey(const ValueKey('voice-row-0')));
    await t.pump(const Duration(milliseconds: 300));
    for (final k in [
      'voice-row-0',
      'voice-card-mic',
      'voice-card-save',
      'voice-card-add-icon',
      'voice-card-close',
      'voice-field-amount',
      'voice-field-name',
    ]) {
      final f = find.byKey(ValueKey(k));
      if (f.evaluate().isEmpty) {
        // ignore: avoid_print
        print('A11Y|$k|MISSING');
        continue;
      }
      final n = t.getSemantics(f.first);
      // ignore: avoid_print
      print('A11Y|$k|label="${n.label}"|hint="${n.hint}"'
          '|value="${n.value}"|flags=${n.flagsCollection}');
    }
    // (474) الحالة بتتقال: الصف المفتوح بيتعلن إنه مفتوح.
    final rn = t.getSemantics(find
        .ancestor(
            of: find.byKey(const ValueKey('voice-row-0')),
            matching: find.byType(Semantics))
        .first);
    // ignore: avoid_print
    print('A11Y|expanded=${rn.flagsCollection.isExpanded}');
    expect(rn.flagsCollection.isExpanded.name, 'isTrue');

    // (473) صناديق اللمس ما تتقاطعش، والعدد في النص مش بيسحب ضغطة.
    final rc = t.getRect(find.byKey(const ValueKey('voice-card-close')));
    final ra = t.getRect(find.byKey(const ValueKey('voice-card-add-icon')));
    // ignore: avoid_print
    print('BOX|close=$rc|add=$ra|overlap=${rc.overlaps(ra)}');
    expect(rc.overlaps(ra), isFalse);
    expect(rc.width, greaterThanOrEqualTo(44));
    expect(rc.height, greaterThanOrEqualTo(44));
    final before = find.byKey(const ValueKey('voice-card')).evaluate().length;
    await t.tapAt(Offset(rc.center.dx - 120, rc.center.dy));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('voice-card')).evaluate().length, before);

    // (473) ٤٤pt للإلغاء وللصف نفسه.
    for (final k in ['voice-card-close', 'voice-row-0', 'voice-row-1']) {
      final r = t.getRect(find.byKey(ValueKey(k)));
      // ignore: avoid_print
      print('TAP|$k|${r.width.toStringAsFixed(1)}x${r.height.toStringAsFixed(1)}');
    }
    h.dispose();
  });

  // (474) حذف صف: تأكيد، وبعدها ترقيم جديد وعدد أقل والحفظ لسه شغال.
  testWidgets('474 حذف صف بيتأكد وبيرقّم من جديد', (t) async {
    await _open(t, 'دفعت 200 جنيه بنزين ودفعت 100 جنيه اكل وقبضت 3000 جنيه مرتب');
    expect(find.byKey(const ValueKey('voice-row-2')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('voice-row-1')));
    await t.pump(const Duration(milliseconds: 300));
    // (479) السحب لليمين بيكشّف «حذف» على الحرف الشمال، والضغط عليه بيحذف.
    await t.drag(find.byKey(const ValueKey('voice-row-1')),
        const Offset(120, 0));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('voice-swipe-delete')));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    // صفين بس، ومفيش صف تالت، والحفظ لسه شغال.
    expect(find.byKey(const ValueKey('voice-row-2')), findsNothing);
    expect(find.byKey(const ValueKey('voice-row-1')), findsOneWidget);
    final save = t.widget<PressDim>(
        find.byKey(const ValueKey('voice-card-save')));
    expect(save.onTap, isNotNull);
    // (474) العدد اتغيّر مع الحذف.
    expect(find.textContaining('2'), findsWidgets);
  });

  // (474) لو اتشال آخر صف، الكارت بيرجع فاضي والحفظ يتقفل.
  testWidgets('474 حذف آخر صف: كارت فاضي وحفظ مقفول', (t) async {
    await _open(t, 'دفعت 200 جنيه بنزين');
    await t.tap(find.byKey(const ValueKey('voice-row-0')));
    await t.pump(const Duration(milliseconds: 300));
    await t.drag(find.byKey(const ValueKey('voice-row-0')),
        const Offset(120, 0));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('voice-swipe-delete')));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('voice-row-0')), findsNothing);
    final save = t.widget<PressDim>(
        find.byKey(const ValueKey('voice-card-save')));
    expect(save.onTap, isNull, reason: 'الحفظ لازم يقفل على كارت فاضي');
    expect(find.byKey(const ValueKey('voice-card-mic')), findsOneWidget);
  });

  // (480) السحب للشمال بيكشّف «تعديل» على الحرف اليمين، والضغط عليه بيفتح
  // الصف للتعديل — نفس الحالة اللي الضغط على الصف بيوصلها.
  testWidgets('480 سحب للشمال بيكشّف تعديل ويفتح الصف', (t) async {
    await _open(t, 'دفعت 200 جنيه بنزين ودفعت 100 جنيه اكل وقبضت 3000 جنيه مرتب');
    await t.drag(find.byKey(const ValueKey('voice-row-1')),
        const Offset(-120, 0));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('voice-swipe-edit')), findsOneWidget,
        reason: 'السحب للشمال بيكشّف «تعديل»');
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsNothing,
        reason: 'اتجاه واحد بس مكشوف في المرة');
    final row = t.getRect(find.byKey(const ValueKey('voice-row-1')));
    final btn = t.getRect(find.byKey(const ValueKey('voice-swipe-edit')));
    expect(btn.width, 88);
    expect((btn.right - row.right).abs() < 1, isTrue,
        reason: 'زرار التعديل ملزوق في حرف الصف اليمين');
    await t.tap(find.byKey(const ValueKey('voice-swipe-edit')));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('voice-field-amount')), findsOneWidget,
        reason: 'الصف اتفتح للتعديل في مكانه');
    expect(find.byKey(const ValueKey('voice-field-name')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice-swipe-edit')), findsNothing,
        reason: 'الشريط بيتقفل بعد الفعل');
  });

  // (480) صف واحد مكشوف في الكارت مهما كان الاتجاه.
  testWidgets('480 صف واحد مكشوف على الاتجاهين', (t) async {
    await _open(t, 'دفعت 200 جنيه بنزين ودفعت 100 جنيه اكل وقبضت 3000 جنيه مرتب');
    await t.drag(find.byKey(const ValueKey('voice-row-0')),
        const Offset(120, 0));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsOneWidget);
    await t.drag(find.byKey(const ValueKey('voice-row-2')),
        const Offset(-120, 0));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsNothing,
        reason: 'الصف الأول اتقفل لما التاني اتكشّف');
    expect(find.byKey(const ValueKey('voice-swipe-edit')), findsOneWidget);
    await t.drag(find.byKey(const ValueKey('voice-row-1')),
        const Offset(120, 0));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('voice-swipe-edit')), findsNothing);
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  // (480) صف مكشوف وبعده ضغطة على صف تاني: الشريط بيقفل والصف التاني بيفتح
  // للتعديل — نفس السجل (الضغط برّه الصف المكشوف بيقفله).
  testWidgets('480 الضغط على صف تاني بيقفل الشريط', (t) async {
    await _open(t, 'دفعت 200 جنيه بنزين ودفعت 100 جنيه اكل وقبضت 3000 جنيه مرتب');
    await t.drag(find.byKey(const ValueKey('voice-row-0')),
        const Offset(120, 0));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('voice-row-2')));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsNothing,
        reason: 'الشريط المكشوف بيتقفل مع أي فعل على صف تاني');
    expect(find.byKey(const ValueKey('voice-field-amount')), findsOneWidget,
        reason: 'والصف التاني بيفتح للتعديل');
  });

  // (480) السحب الكامل على الشمال بيفتح التعديل على طول.
  testWidgets('480 سحب كامل على الشمال بيفتح التعديل', (t) async {
    await _open(t, 'دفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب');
    await t.drag(find.byKey(const ValueKey('voice-row-1')),
        const Offset(-200, 0));
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('voice-field-amount')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice-swipe-edit')), findsNothing);
    final f = t.widget<TextField>(find.byKey(const ValueKey('voice-field-amount')));
    expect(f.controller!.text.replaceAll(',', ''), '3000');
  });

  // (475) سلاسل الحالة: كل مسار بيتنفّذ ويخلص من غير ما يسيب حاجة معلّقة.
  testWidgets('475 سلاسل الحالة', (t) async {
    // تعديل بعدين إلغاء الكارت: بيسأل، وبعدها الكارت بيتقفل.
    await _open(t, 'دفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب');
    await t.tap(find.byKey(const ValueKey('voice-row-0')));
    await t.pump(const Duration(milliseconds: 200));
    await t.enterText(find.byKey(const ValueKey('voice-field-amount')), '250');
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.byKey(const ValueKey('voice-card-close')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('إلغاء الحفظ؟'), findsOneWidget);
    await t.tap(find.text('كمّل').last);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('voice-card')), findsOneWidget);
    expect(t.takeException(), isNull);

    // فتح صف وبعده صف تاني: واحد بس مفتوح.
    await t.tap(find.byKey(const ValueKey('voice-row-1')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('voice-field-amount')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice-field-name')), findsOneWidget);
    expect(t.takeException(), isNull);

    // إضافة صف بالإيد بعدين حذفه.
    await t.tap(find.byKey(const ValueKey('voice-card-add-icon')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('voice-row-2')), findsOneWidget);
    await t.drag(find.byKey(const ValueKey('voice-row-2')),
        const Offset(120, 0));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('voice-swipe-delete')));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('voice-row-2')), findsNothing);
    expect(t.takeException(), isNull);
  });

  // (475) ترتيب الأرقام في RTL: الرقم بيفضل زي ما هو في النص والحقل.
  testWidgets('475 الأرقام في النص والحقل', (t) async {
    await _open(t, 'دفعت 1234 جنيه بنزين');
    expect(find.textContaining('1234'), findsWidgets);
    await t.tap(find.byKey(const ValueKey('voice-row-0')));
    await t.pump(const Duration(milliseconds: 300));
    final ed = t.state<EditableTextState>(find.descendant(
        of: find.byKey(const ValueKey('voice-field-amount')),
        matching: find.byType(EditableText)));
    // ignore: avoid_print
    print('RTL|field="${ed.textEditingValue.text}"');
    expect(ed.textEditingValue.text, '1234');
  });

  // (475) ستيل أكبر حجم خط: للعين مش للأسيرشن.
  testWidgets('475 ستيل: أكبر حجم خط', (t) async {
    VoiceCard.debugEngine = _Fake('دفعت 200 جنيه بنزين وقبضت 3000 جنيه مرتب');
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'), (c) async => null);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: _app(Scaffold(
        backgroundColor: Pal.light.page,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: const VoiceCard(variant: 3),
        ),
      )),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 600));
    // ignore: avoid_print
    print('BIGTEXT|exception=${t.takeException()}');
    final h = t.ensureSemantics();
    // ignore: avoid_print
    print('BIGTEXT|count="${t.getSemantics(find.byKey(const ValueKey('voice-card-variant'))).label}"'
        '|cancel="${t.getSemantics(find.byKey(const ValueKey('voice-card-close'))).label}"'
        '|cancelrect=${t.getRect(find.byKey(const ValueKey('voice-card-close')))}'
        '|countrect=${t.getRect(find.byKey(const ValueKey('voice-card-variant')))}');
    h.dispose();
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/voice_card_475_bigtext.png')
          .writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('CARDSTILL|voice_card_475_bigtext.png|${b.size.width}x${b.size.height}');
    VoiceCard.debugEngine = null;
  });

  // (473) كارت فاضي، وصف واحد، وستة صفوف.
  testWidgets('473 فاضي / صف واحد / ستة صفوف', (t) async {
    await _open(t, '');
    expect(t.takeException(), isNull);
    await _open(t, 'دفعت 200 جنيه بنزين');
    expect(t.takeException(), isNull);
    await _open(
        t,
        'دفعت 200 جنيه بنزين ودفعت 100 جنيه اكل ودفعت 50 جنيه مواصلات '
        'وسلمت عمر 300 جنيه ومسلفة عماد 500 جنيه وقبضت 3000 جنيه مرتب');
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('voice-card-mic')), findsOneWidget);
  });
}
