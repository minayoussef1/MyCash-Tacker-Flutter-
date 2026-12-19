// (430) ستيلز الدوك: الكبسولة فوق ليستة إعدادات مسكرولّة، بحجم الجهاز.
//   flutter test test/dock_stills.dart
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
import 'package:mycash/ui/shell.dart';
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

  Future<void> shoot(WidgetTester t, GlobalKey key, String file) async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await t.runAsync(() async {
      final img = await b.toImage(pixelRatio: 3.0);
      final bd = await img.toByteData(format: ui.ImageByteFormat.png);
      File('${shotDir().path}/$file').writeAsBytesSync(bd!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('DOCKSTILL|$file|${b.size.width}x${b.size.height}');
  }

  testWidgets('430 دوك فوق ليستة الإعدادات', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(
        key: key, child: Container(color: Pal.light.page, child: _app(_data()))));
    await t.pump(const Duration(milliseconds: 600));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    // افتح تاب الإعدادات من الدوك نفسه.
    await t.tap(find.text(const Tr('ar').t('nav_settings')));
    await t.pump(const Duration(milliseconds: 700));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    // سكرول الليستة لحد ما الصفوف الملوّنة تيجي ورا الشريط.
    await t.dragFrom(const Offset(196, 500), const Offset(0, -260));
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle(const Duration(milliseconds: 50));
    await shoot(t, key, 'dock_430.png');
  });
}
