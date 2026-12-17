// (379) ستيلز للدوك: الكبسولة المصنفرة فوق الشريط، فاتح وداكن.
//   flutter test test/dock_stills.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';

Widget _app(bool dark, GlobalKey key) => RepaintBoundary(
      key: key,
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
            pal: dark ? Pal.glass_ : Pal.glassLight,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [Color(0xFF4F7CFF), Color(0xFF7C5CFF)],
            child: w!,
          ),
        ),
        home: Scaffold(
          backgroundColor:
              dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7),
          body: const SizedBox.expand(),
          bottomNavigationBar: AppDock(
            index: 0,
            onTap: _noop,
            onFab: () {},
          ),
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

  for (final (name, dark) in <(String, bool)>[
    ('dock_light', false),
    ('dock_dark', true),
  ]) {
    testWidgets(name, (t) async {
      const dpr = 3.0;
      t.view.devicePixelRatio = dpr;
      t.view.physicalSize = const Size(393, 852) * dpr;
      t.view.padding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      t.view.viewPadding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(_app(dark, key));
      await t.pump(const Duration(milliseconds: 700));
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2.0);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('/downloads/$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
      });
      // ignore: avoid_print
      print('DOCKSTILL|$name|${b.size.width}x${b.size.height}');
    });
  }
}
