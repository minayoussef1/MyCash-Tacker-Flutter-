// (384) معاينة الجانب السالب من كارت النهارده: تعدّي، صفر، وشهر بعجز.
//   flutter test test/card_negative_mock.dart
// معاينة بس — مفيش تغيير في التطبيق.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/theme/tokens.dart';
import 'shot.dart';

Widget _card(AppScope a, {required String label, required String big,
        required String sub}) =>
    Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: Sp.x16),
      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x14, Sp.x16, Sp.x12),
      decoration: BoxDecoration(
        color: a.acc[0],
        borderRadius: BorderRadius.circular(Rd.xxl),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: TextStyle(
                fontSize: Fs.p12_5, color: const Color(0xD9FFFFFF))),
        const SizedBox(height: 2),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Text(big,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                  fontSize: Fs.p44,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.0)),
          const SizedBox(width: 6),
          Text('ج.م',
              style: TextStyle(
                  fontSize: Fs.title,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
        ]),
        const SizedBox(height: 6),
        Text(sub,
            style: const TextStyle(
                fontSize: Fs.sub,
                fontWeight: FontWeight.w600,
                color: Colors.white)),
      ]),
    );

Widget _app(bool dark, GlobalKey key) => RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR',
            brightness: dark ? Brightness.dark : Brightness.light),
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
        home: Builder(builder: (c) {
          final a = AppScope.of(c);
          return Scaffold(
            backgroundColor: a.pal.page,
            body: Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x16, Sp.x16, 0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                // ١) تعدّي: الرقم هو الباقي بالسالب، ومفيش شريحة حمرا.
                _card(a,
                    label: 'تعدّيت ميزانية النهارده',
                    big: '-218',
                    sub: 'صرفت 695 من 477'),
                // ٢) صفر: خلصت ومفيش باقي.
                _card(a,
                    label: 'خلصت ميزانية النهارده',
                    big: '0',
                    sub: 'صرفت 695 من 477'),
                // ٣) الشهر نفسه بعجز: زي ما هو دلوقتي.
                _card(a,
                    label: 'المتاح',
                    big: '-650',
                    sub: 'صرفت النهارده 0 ج.م'),
              ]),
            ),
          );
        }),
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
  });
  for (final (name, dark) in <(String, bool)>[
    ('card_neg_light', false),
    ('card_neg_dark', true),
  ]) {
    testWidgets(name, (t) async {
      const dpr = 3.0;
      t.view.devicePixelRatio = dpr;
      t.view.physicalSize = const Size(393, 560) * dpr;
      addTearDown(t.view.reset);
      final key = GlobalKey();
      await t.pumpWidget(_app(dark, key));
      await t.pump(const Duration(milliseconds: 300));
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await b.toImage(pixelRatio: 2.0);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${shotDir().path}/$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
      });
    });
  }
}
