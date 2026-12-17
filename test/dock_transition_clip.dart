// (380) كليب تحويل التاب: ١٦ فريم حقيقي للدوك وانت بتنقل من تاب ١ لتاب ٢.
//   flutter test test/dock_transition_clip.dart
// الفريمات دي رندر حقيقي للهندسة الحقيقية. اللي مش بيتثبت هنا: البلور
// (BackdropFilter مش بيترسم في الهارنس) والظل (بيترسم من غير blur).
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

Widget _app(bool dark, GlobalKey key, ValueNotifier<int> idx) => RepaintBoundary(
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
          // نفس الـ State بالظبط: الرقم بيتغيّر من ValueNotifier جوه الشجرة،
          // مش بإعادة بناء الـ MaterialApp — إعادة البناء كانت بتعمل State
          // جديد فالكبسولة كانت بتظهر في مكانها الجديد فورًا من غير حركة.
          bottomNavigationBar: ValueListenableBuilder<int>(
            valueListenable: idx,
            builder: (c, i, _) => AppDock(
              index: i,
              // نفس مسار الصباع: الدوس بينادي onTap، والشل بيبني من جديد
              // بالتاب الجديد. من غير ده الكبسولة بتتحرك واللون بيفضل على
              // التاب القديم.
              onTap: (n) => idx.value = n,
              onFab: () {},
            ),
          ),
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
    ('light', false),
    ('dark', true),
  ]) {
    testWidgets('clip_$name', (t) async {
      const dpr = 3.0;
      t.view.devicePixelRatio = dpr;
      t.view.physicalSize = const Size(393, 852) * dpr;
      t.view.padding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      t.view.viewPadding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
      addTearDown(t.view.reset);
      final key = GlobalKey();
      final dir = Directory('/downloads/clip_$name')
        ..createSync(recursive: true);
      for (final f in dir.listSync()) {
        f.deleteSync();
      }
      final idx = ValueNotifier<int>(0);
      addTearDown(idx.dispose);
      await t.pumpWidget(_app(dark, key, idx));
      await t.pump(const Duration(milliseconds: 600));
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      // (380) فريم الاستقرار الأول: الدوك كامل قبل أي دوس، عشان الكليب ما
      // يفتحش على فريم ناقص الأيقونات.
      var shot = 0;
      Future<void> grab() async {
        final b =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        await t.runAsync(() async {
          final img = await b.toImage(pixelRatio: 2.0);
          final bd = await img.toByteData(format: ui.ImageByteFormat.png);
          File('${dir.path}/f${shot.toString().padLeft(2, '0')}.png')
              .writeAsBytesSync(bd!.buffer.asUint8List());
        });
        shot++;
      }

      // (380) لقطة تسخين بتترمي: أيقونتين في الدوك PNG وبيتفكّوا في أول
      // runAsync، فأول فريم حقيقي كان بيطلع ناقصهم.
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await t.pump(const Duration(milliseconds: 16));
      await grab();
      shot = 0;
      await grab();
      // الضغط على تاب تاني هو اللي بيشغّل _select → _slideTo → السبرينج.
      // تغيير index من بره بيتعامل كـ«التاب اتغيّر من بره» فالدوك بيحط
      // الكبسولة في مكانها على طول من غير حركة.
      await t.tapAt(const Offset(192, 787));
      await t.pump();
      // 16ms خطوة: السبرينج بيخلص في حوالي 250ms، فـ40ms كانت بتفوّت الحركة
      // كلها وتخلي الكليب ثابت.
      for (var i = 0; i < 24; i++) {
        await t.pump(const Duration(milliseconds: 16));
        await grab();
      }
      // ignore: avoid_print
      print('CLIP|$name|${dir.listSync().length} frames');
    });
  }
}
