// (422) ستيلز مواقع التحكم الستة بعد تبديل الإيموجي برموز Cupertino:
// رمز القسم، أيقونة صف القايمة، أيقونة صف العملية، عملة المحفظة، كارت المبلغ،
// رمز قسم الخطة.  flutter test test/emoji_stills.dart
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
import 'package:mycash/ui/cat_picker.dart';
import 'package:mycash/ui/log_screen.dart';
import 'package:mycash/ui/plan_screen.dart';
import 'package:mycash/ui/wallets_screen.dart';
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
            date: d(i),
            t: 700 + i * 40,
            w: 'w1'),
    ],
    wallets: const [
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
        home: Material(color: const Color(0xFFFFFFFF), child: home),
      ),
    );

Future<void> _shoot(WidgetTester t, GlobalKey key, String name) async {
  await t.pump(const Duration(milliseconds: 600));
  await t.pumpAndSettle(const Duration(milliseconds: 50));
  final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2.0);
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    File('${shotDir().path}/e_$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
  });
  // ignore: avoid_print
  print('EMOJISTILL|$name|${b.size.width}x${b.size.height}');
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
    // رموز iOS وMaterial لازم يتحمّلوا وإلا كل أيقونة تطلع مربع فاضي في الستيل.
    final ic = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(Future.value(ByteData.sublistView(File('test/fonts/CupertinoIcons.ttf')
          .readAsBytesSync())));
    await ic.load();
    final mi = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(File('test/fonts/MaterialIcons-Regular.otf')
          .readAsBytesSync())));
    await mi.load();
  });
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('com.llfbandit.record/messages'),
            (call) async => null);
  });

  testWidgets('422 قايمة الأقسام: رمز القسم وأيقونة الصف', (t) async {
    await _setup(t);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
        key: key,
        child: _app(_data(),
            CatPickerSheet(current: 'أكل', income: false, onPick: (_) {}))));
    await _shoot(t, key, 'picker');
  });

  testWidgets('422 إضافة: كارت المبلغ', (t) async {
    await _setup(t);
    final key = GlobalKey();
    await t.pumpWidget(
        RepaintBoundary(key: key, child: _app(_data(), const AddScreen())));
    await _shoot(t, key, 'add');
  });

  testWidgets('422 محافظ: رمز المحفظة وعملتها', (t) async {
    await _setup(t);
    final key = GlobalKey();
    await t.pumpWidget(
        RepaintBoundary(key: key, child: _app(_data(), const WalletsScreen())));
    await _shoot(t, key, 'wallets');
  });

  testWidgets('422 سجل: أيقونة صف العملية', (t) async {
    await _setup(t);
    final key = GlobalKey();
    await t.pumpWidget(
        RepaintBoundary(key: key, child: _app(_data(), const LogScreen())));
    await _shoot(t, key, 'log');
  });

  testWidgets('422 خطة: رمز قسم الخطة', (t) async {
    await _setup(t);
    final key = GlobalKey();
    await t.pumpWidget(
        RepaintBoundary(key: key, child: _app(_data(), const PlanScreen())));
    await _shoot(t, key, 'plan');
  });
}
