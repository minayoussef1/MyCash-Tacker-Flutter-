// (418) ستيلز لسحب صف السجل على طريقة iOS: الأكشن مكشوف، والحذف وهو طالع.
//   flutter test test/log_swipe_stills.dart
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
import 'package:mycash/ui/log_screen.dart';
import 'shot.dart';

AppData _data() => const AppData(
      settings: Settings(lang: 'ar', weekStart: 1),
      wallets: [],
      rest: {},
      tx: [
        Tx(id: '1', type: 'expense', amt: 25, note: 'مخبز', date: '2026-12-03'),
        Tx(id: '2', type: 'income', amt: 300, note: 'مرتب', date: '2026-12-03'),
        Tx(id: '3', type: 'expense', amt: 60, note: 'تاكسي', date: '2026-12-02'),
      ],
    );

Widget _app() {
  final data = _data();
  return ProviderScope(
    overrides: [appProvider.overrideWith((_) => AppNotifier(data))],
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
      builder: (_, child) => AppScope(
          pal: Pal.light,
          acc: accentPair(data.settings),
          tr: const Tr('ar'),
          perf: Perf.high,
          child: child!),
      home: Scaffold(body: LogScreen(clock: () => DateTime(2026, 12, 3))),
    ),
  );
}

Future<void> _shoot(WidgetTester t, GlobalKey key, String name,
    {bool settle = true}) async {
  if (settle) await t.pumpAndSettle(const Duration(milliseconds: 50));
  final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2.0);
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    File('${shotDir().path}/sw_$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('SWIPESTILL|$name|${b.size.width}x${b.size.height}');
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
  });

  testWidgets('418 سحب: الأكشن مكشوف', (t) async {
    t.view.physicalSize = const Size(400, 1150);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(key: key, child: _app()));
    await t.pumpAndSettle();
    await t.drag(find.text('مخبز'), const Offset(130, 0));
    await _shoot(t, key, 'open');
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('418 سحب: الحذف وهو طالع', (t) async {
    t.view.physicalSize = const Size(400, 1150);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(key: key, child: _app()));
    await t.pumpAndSettle();
    await t.drag(find.text('مخبز'), const Offset(260, 0));
    await t.pump(const Duration(milliseconds: 110));
    await _shoot(t, key, 'deleting', settle: false);
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 4));
  });
}
