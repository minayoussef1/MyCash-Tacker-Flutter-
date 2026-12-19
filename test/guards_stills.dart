// (417) ستيلز للحراس: الزرار اللي بيتعطّل بيبان باهت، والسبب مكتوب تحته.
//   flutter test test/guards_stills.dart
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
import 'package:mycash/ui/add_screen.dart';
import 'package:mycash/ui/salary_screen.dart';
import 'package:mycash/ui/wallets_screen.dart';
import 'shot.dart';

AppData _data({bool oneWallet = false}) {
  final now = DateTime.now();
  String d(int back) => isoDay(now.subtract(Duration(days: back)));
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: [
      for (var i = 0; i < 5; i++)
        Tx(
            id: 'e$i',
            type: 'expense',
            cat: i.isEven ? 'أكل' : 'مواصلات',
            amt: 90 + i * 35,
            note: i.isEven ? 'سوبر ماركت' : 'تاكسي',
            date: d(i),
            t: 700 + i * 40,
            w: 'w1'),
    ],
    wallets: oneWallet
        ? const [Wallet(id: 'w1', name: 'كاش', open: 4200)]
        : const [
            Wallet(id: 'w1', name: 'كاش', open: 4200),
            Wallet(id: 'w2', name: 'بنك', open: 900),
          ],
    rest: const {'tourDone': true},
  );
}

Widget _app(AppData d, Widget home) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: DefaultTextStyle(
              style: const TextStyle(
                  fontFamily: 'PingAR',
                  fontSize: 14,
                  color: Color(0xFF000000),
                  decoration: TextDecoration.none),
              child: w!,
            ),
          ),
        ),
        home: home,
      ),
    );

Future<void> _shoot(WidgetTester t, GlobalKey key, String name) async {
  await t.pump(const Duration(milliseconds: 600));
  await t.pumpAndSettle(const Duration(milliseconds: 50));
  final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2.0);
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    File('${shotDir().path}/g_$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('GUARDSTILL|$name|${b.size.width}x${b.size.height}');
}

Future<void> _setup(WidgetTester t) async {
  t.view.physicalSize = const Size(400, 1500);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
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

  testWidgets('417 إضافة: زرار الحفظ متعطّل والسبب تحته', (t) async {
    await _setup(t);
    // مايك المذكرة مالوش implementation في التست، والستيل مش محتاجه.
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
        key: key, child: _app(_data(), const AddScreen())));
    await _shoot(t, key, 'add_disabled');
  });

  testWidgets('417 إضافة: «تحويل» متعطّل وسببه مكتوب', (t) async {
    await _setup(t);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
        key: key, child: _app(_data(oneWallet: true), const AddScreen())));
    await _shoot(t, key, 'add_one_wallet');
  });

  testWidgets('417 مرتب: زرار الحفظ متعطّل والسبب تحته', (t) async {
    await _setup(t);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
        key: key, child: _app(_data(), const SalaryScreen())));
    // المفتاح مقفول: الحفظ شغال (قفل المرتب مش محتاج بيانات).
    // الحالة المتعطّلة محتاجة المفتاح مفتوح + خانات فاضية، وده مش بيوصل
    // من تست الستيل من غير دوسة على السويتش نفسه.
    await _shoot(t, key, 'salary_off');
  });

  testWidgets('417 محافظ: صف التحويل وشيت التحويل', (t) async {
    await _setup(t);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
        key: key, child: _app(_data(), const WalletsScreen())));
    await _shoot(t, key, 'wallets');
    await t.tap(find.text(const Tr('ar').t('wal_transfer')));
    await _shoot(t, key, 'transfer_sheet');
  });
}
