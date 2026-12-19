// (379) ستيلز لشريط الأيام في السجل، فاتح وداكن، لقياس الهوامش بالبكسل.
//   flutter test test/ledger_stills.dart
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
import 'package:mycash/ui/log_screen.dart';
import 'shot.dart';

AppData _data() {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(
          id: 'a1',
          type: 'expense',
          cat: 'أكل',
          amt: 500,
          note: 'سوبر ماركت',
          date: d(0),
          t: DateTime.now().millisecondsSinceEpoch,
          w: 'w1'),
      Tx(
          id: 'a2',
          type: 'income',
          cat: 'مرتب',
          amt: 8500,
          note: 'مرتب',
          date: d(1),
          t: DateTime.now().subtract(const Duration(days: 1)).millisecondsSinceEpoch,
          w: 'w2'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'كاش', open: 1000),
      Wallet(id: 'w2', name: 'بنك', open: 5000)
    ],
    rest: {'tourDone': true},
  );
}

Widget _app(AppData d, bool dark, GlobalKey key) => RepaintBoundary(
      key: key,
      child: ProviderScope(
        overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
              useMaterial3: true,
              fontFamily: 'PingAR',
              brightness: dark ? Brightness.dark : Brightness.light,
              scaffoldBackgroundColor:
                  dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7)),
          builder: (c, w) => Directionality(
            textDirection: TextDirection.rtl,
            child: AppScope(
              pal: dark ? Pal.dark : Pal.light,
              tr: const Tr('ar'),
              perf: Perf.high,
              acc: const [Color(0xFF4F7CFF), Color(0xFF7C5CFF)],
              child: w!,
            ),
          ),
          home: const Scaffold(body: LogScreen()),
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final l = FontLoader('PingAR');
    for (final w in [400, 600, 700]) {
      l.addFont(Future.value(ByteData.sublistView(
          File('test/fonts/Cairo-$w.ttf').readAsBytesSync())));
    }
    await l.load();
    try {
      final data = await rootBundle
          .load('packages/cupertino_icons/assets/CupertinoIcons.ttf');
      for (final fam in [
        'CupertinoIcons',
        'packages/cupertino_icons/CupertinoIcons',
      ]) {
        final l2 = FontLoader(fam)..addFont(Future.value(data));
        await l2.load();
      }
    } catch (_) {}
  });

  for (final (name, dark) in <(String, bool)>[
    ('ledger_light', false),
    ('ledger_dark', true),
  ]) {
    testWidgets('ledger $name', (t) async {
      const dpr = 3.0;
      t.view.devicePixelRatio = dpr;
      t.view.physicalSize = const Size(393, 852) * dpr;
      t.view.padding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      t.view.viewPadding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(_app(_data(), dark, key));
      await t.pump(const Duration(milliseconds: 600));
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await t.pump();
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2.0);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${shotDir().path}/$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
      });
      // ignore: avoid_print
      print('LEDGERSTILL|$name|${b.size.width}x${b.size.height}');
    });
  }
}
