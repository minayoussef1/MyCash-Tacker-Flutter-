// (484) ستيلات: شريط التراجع فوق الدوك، صفحة التحويل، رسالة الانتظار.
//   flutter test test/stills_484.dart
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
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/ios_feedback.dart';
import 'package:mycash/ui/shell.dart';
import 'package:mycash/core/storage/store.dart';
import 'package:mycash/ui/status_bar.dart';

const _tr = Tr('ar');

AppData _data() {
  final d0 = isoDay(DateTime.now());
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(id: 'a1', type: 'expense', cat: 'مواصلات', note: 'مواصلات الشغل', amt: 46, date: d0, t: 770, w: 'w1'),
      Tx(id: 'a2', type: 'expense', cat: 'أكل', note: 'أكل', amt: 50, date: d0, t: 771, w: 'w1'),
      Tx(id: 'a3', type: 'transfer', amt: 96, date: d0, t: 656, w: 'w1', w2: 'w2'),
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

  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('mycash484s');
    Store.resetForTest();
    Store.dirOverride = dir;
  });
  tearDown(() {
    Store.resetForTest();
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<GlobalKey> boot(WidgetTester t) async {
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

  testWidgets('484أ التراجع فوق الدوك', (t) async {
    final key = await boot(t);
    final c = ProviderScope.containerOf(t.element(find.byType(Shell)));
    c.read(appProvider.notifier).deleteTx('a1');
    await t.pump(const Duration(milliseconds: 800));
    await t.pump(const Duration(milliseconds: 200));
    await shoot(t, key, 'toast_484.png');
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('484ب صفحة التحويل', (t) async {
    final key = await boot(t);
    await t.tap(find.byKey(const ValueKey('today|a3')));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 400));
    await shoot(t, key, 'xfer_484.png');
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('484ج رسالة الانتظار', (t) async {
    final key = await boot(t);
    final ctx = t.element(find.byType(Shell));
    final h = showBusy(ctx, 'جاري الحفظ…');
    await t.pump(const Duration(milliseconds: 120));
    await t.pump(const Duration(milliseconds: 200));
    await shoot(t, key, 'hud_484.png');
    h.close();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  });
}
