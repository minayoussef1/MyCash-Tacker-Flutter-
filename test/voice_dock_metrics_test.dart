// (483) قياس: كارت الصوت جوه الشل الحقيقي مع الدوك — المسافة بين آخر
// حاجة في الكارت وحرف الدوك. الشل الحقيقي مش سكافولد عادي، لأن الدوك
// bottomNavigationBar وبيغطي جسم الشاشة (extendBody).
//   flutter test test/voice_dock_metrics_test.dart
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


class _One implements VoiceEngine {
  _One(this.text);
  final String text;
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

  Future<void> boot(WidgetTester t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    t.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
  }

  testWidgets('483 الكارت فوق الدوك', (t) async {
    VoiceCard.debugEngine = _One('دفعت 200 جنيه بنزين ودفعت 100 جنيه اكل');
    await boot(t);
    await t.tap(find.byIcon(CupertinoIcons.waveform).first);
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    final dock = t.getRect(find.byType(AppDock));
    final card = t.getRect(find.byKey(const ValueKey('voice-card')));
    final mic = t.getRect(find.byKey(const ValueKey('voice-card-mic')));
    final save = t.getRect(find.byKey(const ValueKey('voice-card-save')));
    expect(dock.top - card.bottom, greaterThanOrEqualTo(12),
        reason: 'الكارت لازم يسيب فجوة فوق الدوك');
    expect(mic.bottom, lessThan(dock.top), reason: 'المايك فوق الدوك');
    expect(save.bottom, lessThan(dock.top), reason: 'الحفظ فوق الدوك');
    expect(mic.bottom, lessThanOrEqualTo(card.bottom),
        reason: 'المايك جوه الكارت مش طالع منه');
    // والحالة التانية: الكيبورد مفتوح
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await t.pump(const Duration(milliseconds: 400));
    final dock2 = t.getRect(find.byType(AppDock));
    final card2 = t.getRect(find.byKey(const ValueKey('voice-card')));
    expect(card2.bottom, lessThanOrEqualTo(852 - 300 + 1),
        reason: 'الكارت لازم يقف فوق الكيبورد');
    VoiceCard.debugEngine = null;
    await t.pump(const Duration(milliseconds: 200));
  });
}
