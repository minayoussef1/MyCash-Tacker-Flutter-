import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/voice_card.dart';
import 'package:mycash/ui/voice_composer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/core/util/format.dart';

class _One implements VoiceEngine {
  _One(this.text);
  final String text;
  bool _sent = false;
  @override
  Future<bool> init({required void Function(String) onError, required void Function(String) onStatus}) async => true;
  @override
  Future<void> listen({required void Function(String, bool) onResult, required void Function(double) onLevel, required String localeId}) async {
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('483 السحب بيرجع مكانه', (t) async {
    final loader = FontLoader('PingAR');
    for (final w in [400, 600, 700]) {
      loader.addFont(Future.value(ByteData.sublistView(File('test/fonts/Cairo-$w.ttf').readAsBytesSync())));
    }
    await loader.load();
    final ic = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(Future.value(ByteData.sublistView(File('test/fonts/CupertinoIcons.ttf').readAsBytesSync())));
    await ic.load();
    final mi = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(File('test/fonts/MaterialIcons-Regular.otf').readAsBytesSync())));
    await mi.load();
    VoiceCard.debugEngine = _One('دفعت 200 جنيه بنزين ودفعت 100 جنيه اكل');
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'), (c) async => null);
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(AppData(
        tx: const [],
        settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
        wallets: const [Wallet(id: 'w1', name: 'كاش', open: 4200)],
        rest: const {'lastW': 'w1'})))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => Directionality(textDirection: TextDirection.rtl,
          child: AppScope(pal: Pal.light, tr: const Tr('ar'), perf: Perf.high,
            acc: accentPair(const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1)),
            child: ColoredBox(color: Pal.light.page, child: w!))),
        home: Scaffold(backgroundColor: Pal.light.page, resizeToAvoidBottomInset: false,
          body: HomeScreen(onGo: (_) {})),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byIcon(CupertinoIcons.waveform).first);
    await t.pump(const Duration(milliseconds: 900));
    await t.pump(const Duration(milliseconds: 900));
    final row = find.byKey(const ValueKey('voice-row-1'));
    // سحب قصير ٣٠px وبعدين سيب
    await t.drag(row, const Offset(30, 0));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsNothing);
    expect(find.byKey(const ValueKey('voice-swipe-edit')), findsNothing);
    await t.drag(row, const Offset(120, 0));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsOneWidget);
    final g = await t.startGesture(t.getCenter(row));
    for (var i = 0; i < 8; i++) {
      await g.moveBy(const Offset(-10, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsNothing,
        reason: 'السحب المضاد لازم يقفل الصف');
    expect(find.byKey(const ValueKey('voice-swipe-edit')), findsNothing,
        reason: 'وما يقلبش على الناحية التانية');
    await t.drag(row, const Offset(120, 0));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(row);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('voice-swipe-delete')), findsNothing);
    VoiceCard.debugEngine = null;
    await t.pump(const Duration(milliseconds: 200));
  });
}
