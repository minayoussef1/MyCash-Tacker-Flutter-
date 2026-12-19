// (402) ستيلز للشاشات اللي اتشال منها الحد: السجل، التقارير، الضبط، وشيت
// مفتوح. نفس مدرسة home_real_stills: AppData مزروع، RepaintBoundary، PNG.
//   flutter test test/screens_stills.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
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
import 'package:mycash/ui/add_sheet.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/reports_screen.dart';
import 'package:mycash/ui/settings_screen.dart';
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
            type: 'expense',
            cat: i.isEven ? 'أكل' : 'مواصلات',
            amt: 90 + i * 35,
            note: i.isEven ? 'سوبر ماركت' : 'تاكسي',
            date: d(i ~/ 2),
            t: 700 + i * 40,
            w: 'w1'),
      Tx(
          id: 'inc',
          type: 'income',
          cat: 'مرتب',
          amt: 8500,
          note: 'مرتب',
          date: d(10),
          t: 600,
          w: 'w2'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 1000),
      Wallet(id: 'w2', name: 'بنك', ico: '🏦', open: 5000),
    ],
    rest: {
      'tourDone': true,
      'bills': [
        {'id': 'b1', 'name': 'إنترنت وكهرباء', 'amt': 650, 'day': 18},
      ],
    },
  );
}

Widget _app(AppData d, Widget home) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'PingAR',
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFF2F2F7)),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: CupertinoTheme(
            data: const CupertinoThemeData(
              brightness: Brightness.light,
              textTheme: CupertinoTextThemeData(
                textStyle: TextStyle(fontFamily: 'PingAR', fontSize: 14),
              ),
            ),
            child: DefaultTextStyle(
              style: const TextStyle(
                  fontFamily: 'PingAR',
                  fontSize: 14,
                  color: Color(0xFF000000),
                  decoration: TextDecoration.none),
              child: AppScope(
                pal: Pal.light,
                tr: const Tr('ar'),
                perf: Perf.high,
                acc: accentPair(d.settings),
                child: w!,
              ),
            ),
          ),
        ),
        home: home,
      ),
    );

Future<void> _shoot(WidgetTester t, String name) async {
  final key = GlobalKey();
  await t.pumpWidget(RepaintBoundary(key: key, child: const SizedBox()));
  await t.pumpWidget(RepaintBoundary(key: key, child: _pending!));
  await t.pump(const Duration(milliseconds: 700));
  await t.pumpAndSettle(const Duration(milliseconds: 50));
  await t.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
  });
  await t.pump();
  final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2.0);
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    File('${shotDir().path}/s_$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('SCREENSTILL|$name|${b.size.width}x${b.size.height}');
}

Widget? _pending;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('PingAR');
    for (final w in [400, 600, 700]) {
      loader.addFont(Future.value(ByteData.sublistView(
          File('test/fonts/Cairo-$w.ttf').readAsBytesSync())));
    }
    await loader.load();
    try {
      final data = await rootBundle
          .load('packages/cupertino_icons/assets/CupertinoIcons.ttf');
      for (final fam in [
        'CupertinoIcons',
        'packages/cupertino_icons/CupertinoIcons',
      ]) {
        final ci = FontLoader(fam)..addFont(Future.value(data));
        await ci.load();
      }
    } catch (e) {
      // ignore: avoid_print
      print('NOICONS|$e');
    }
  });

  Future<void> setup(WidgetTester t) async {
    const dpr = 3.0;
    t.view.devicePixelRatio = dpr;
    t.view.physicalSize = const Size(393, 852) * dpr;
    t.view.padding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
    t.view.viewPadding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
    addTearDown(t.view.reset);
  }

  testWidgets('screens still log', (t) async {
    await setup(t);
    _pending = _app(_data(), Scaffold(body: LogScreen(clock: () => DateTime.now())));
    await _shoot(t, 'log');
  });

  testWidgets('screens still reports', (t) async {
    await setup(t);
    _pending = _app(_data(), Scaffold(body: ReportsScreen(onGo: (_) {})));
    await _shoot(t, 'reports');
  });

  testWidgets('screens still settings', (t) async {
    await setup(t);
    _pending = _app(_data(), const SettingsScreen());
    await _shoot(t, 'settings');
  });

  testWidgets('screens still sheet', (t) async {
    await setup(t);
    _pending = _app(
      _data(),
      Scaffold(
        body: Builder(
          builder: (c) => Center(
            child: GestureDetector(
              onTap: () => showAddSheet(c),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(key: key, child: const SizedBox()));
    await t.pumpWidget(RepaintBoundary(key: key, child: _pending!));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('open'));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await t.pump();
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/s_sheet.png').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('SCREENSTILL|sheet|${b.size.width}x${b.size.height}');
  });
}
