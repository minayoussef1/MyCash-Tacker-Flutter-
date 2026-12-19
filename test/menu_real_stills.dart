// (379) ستيلز لقايمة الضغط المطوّل مفتوحة فوق الرئيسية، فاتح وداكن.
//   flutter test test/menu_real_stills.dart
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
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/stack_menu.dart';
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
          amt: 180,
          note: 'سوبر ماركت',
          date: d(0),
          t: 720,
          w: 'w1'),
      Tx(
          id: 'a3',
          type: 'income',
          cat: 'مرتب',
          amt: 8500,
          note: 'مرتب',
          date: d(10),
          t: 600,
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

class _Opener extends StatefulWidget {
  const _Opener();
  @override
  State<_Opener> createState() => _OpenerState();
}

class _OpenerState extends State<_Opener> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await showMenuDialog(
        context,
        Container(
          decoration: BoxDecoration(
              color: const Color(0xFF3B6EF6),
              borderRadius: BorderRadius.circular(18)),
          alignment: Alignment.center,
          child: const Text('كارت تجريبي',
              style: TextStyle(color: Colors.white, fontSize: 15)),
        ),
        [
          MenuRow('تعديل "أكل"', CupertinoIcons.info_circle, () {}),
          MenuRow('إخفاء "أكل"', CupertinoIcons.minus_circle, () {}),
          null,
          MenuRow('حذف', CupertinoIcons.trash, () {}, red: true),
        ],
        header: 'أكل',
      );
    });
  }

  @override
  Widget build(BuildContext context) => const HomeScreen(onGo: _noop);
}

void _noop(int _) {}

Widget _app(AppData d, bool dark) => ProviderScope(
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
            acc: accentPair(d.settings),
            child: w!,
          ),
        ),
        home: Scaffold(body: const _Opener()),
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

  final cases = <(String, bool)>[
    ('menu_light', false),
    ('menu_dark', true),
  ];
  for (final (name, dark) in cases) {
    testWidgets('menu $name', (t) async {
      const dpr = 3.0;
      t.view.devicePixelRatio = dpr;
      t.view.physicalSize = const Size(393, 852) * dpr;
      t.view.padding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      t.view.viewPadding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(RepaintBoundary(key: key, child: const SizedBox()));
      await t.pumpWidget(RepaintBoundary(key: key, child: _app(_data(), dark)));
      await t.pump(const Duration(milliseconds: 600));
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await t.pump();
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2.0);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${shotDir().path}/menu_$name.png')
            .writeAsBytesSync(bd!.buffer.asUint8List());
      });
      // ignore: avoid_print
      print('MENUSTILL|$name|${b.size.width}x${b.size.height}');
    });
  }
}
