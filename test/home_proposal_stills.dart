// (379) معاينة شكل الرئيسية: سطر هادي تحت الحركات، وكارت انتباه فوقها.
//   flutter test test/home_proposal_stills.dart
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
import 'package:mycash/ui/home_screen.dart';

AppData _data() {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  int ms(int h, int m) => DateTime(now.year, now.month, now.day, h, m)
      .millisecondsSinceEpoch;
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      Tx(
          id: 'a1',
          type: 'expense',
          cat: 'مواصلات',
          amt: 46,
          note: 'مواصلات الشغل',
          date: d(0),
          t: ms(11, 25),
          w: 'w1'),
      Tx(
          id: 'a2',
          type: 'expense',
          cat: 'أكل',
          amt: 50,
          note: 'أكل',
          date: d(0),
          t: ms(11, 26),
          w: 'w1'),
      Tx(
          id: 'a3',
          type: 'income',
          cat: 'مرتب',
          amt: 8500,
          note: 'مرتب',
          date: d(10),
          t: ms(9, 0),
          w: 'w2'),
      // (379) الموك لازم يكون أرقامه ممكنة مع بعض: قهوة ٨×٤٠ = ٣٢٠
      // جوه إجمالي الشهر، والتوتال = ٣٢٠ + ٩٦ + ١٠٠٤ = ١٤٢٠.
      for (var i = 0; i < 8; i++)
        Tx(
            id: 'c$i',
            type: 'expense',
            cat: 'قهوة',
            amt: 40,
            note: 'قهوة',
            date: d(2 + i),
            t: ms(8, 10),
            w: 'w1'),
      Tx(
          id: 'b1',
          type: 'expense',
          cat: 'بقالة',
          amt: 1004,
          note: 'بقالة الشهر',
          date: d(12),
          t: ms(19, 30),
          w: 'w2'),
    ],
    wallets: const [
      Wallet(id: 'w1', name: 'كاش', open: 1000),
      Wallet(id: 'w2', name: 'بنك', open: 5000)
    ],
    rest: {
      'tourDone': true,
      'rem': {'on': true, 'daily': true, 'due': true, 'time': '21:00'},
    },
  );
}

Widget _app(AppData d, GlobalKey key) => RepaintBoundary(
      key: key,
      child: ProviderScope(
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
            child: AppScope(
              pal: Pal.glassLight,
              tr: const Tr('ar'),
              perf: Perf.high,
              acc: const [Color(0xFF4F7CFF), Color(0xFF7C5CFF)],
              child: w!,
            ),
          ),
          home: const Scaffold(body: HomeScreen(onGo: _noop)),
        ),
      ),
    );

void _noop(int _) {}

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

  testWidgets('wallet_sheet', (t) async {
    const dpr = 3.0;
    t.view.devicePixelRatio = dpr;
    t.view.physicalSize = const Size(393, 852) * dpr;
    t.view.padding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
    t.view.viewPadding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
    addTearDown(t.view.reset);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'PingAR',
            brightness: Brightness.light,
            scaffoldBackgroundColor: const Color(0xFFF2F2F7)),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.glassLight,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [Color(0xFF4F7CFF), Color(0xFF7C5CFF)],
            child: w!,
          ),
        ),
        home: const Scaffold(
          backgroundColor: Color(0xFFF2F2F7),
          body: Align(
            alignment: Alignment.bottomCenter,
            child: WalletSheetMock(),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 2.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('/downloads/wallet_sheet.png').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('PROPOSAL|wallet_sheet|${b.size.width}x${b.size.height}');
  });

  for (final (name, mode) in <(String, int)>[
    ('proposal_rest', 1),
    ('proposal_card', 2),
    ('proposal_middle', 3),
    ('proposal_figure', 4),
    ('cards_all', 5),
    ('cards_one', 6),
    ('wallet_line', 10),
    ('wallet_chips', 11),
    ('wallet_chevron', 12),
    ('bar_pill', 20),
    ('bar_primary', 21),
    ('bar_toolbar', 22),
  ]) {
    testWidgets(name, (t) async {
      const dpr = 3.0;
      t.view.devicePixelRatio = dpr;
      t.view.physicalSize = const Size(393, 852) * dpr;
      t.view.padding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      t.view.viewPadding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      addTearDown(t.view.reset);
      homeProposalPreview = mode;
      addTearDown(() => homeProposalPreview = 0);
      final key = GlobalKey();
      await t.pumpWidget(_app(_data(), key));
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
        File('/downloads/$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
      });
      // ignore: avoid_print
      print('PROPOSAL|$name|${b.size.width}x${b.size.height}');
    });
  }
}
