// (562) الدوك بالزجاج البسيط: تعبئة شفافة + حرف + لمعة + ظل داخلي، من غير
// انكسار. التست بيحرس الطبقات: الظل الداخلي موجود، ومفيش أكتر من فلتر واحد
// (البلور) لما يبقى مفتوح، وصفر فلتر لما يتقفل.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart' as dp;
import 'package:mycash/core/theme/fonts.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/theme/tokens.dart';
import 'package:mycash/ui/dock.dart';

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, accent: 'red'),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 9000)],
      rest: {'tourDone': true},
    );

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: kAppFontFamily),
        builder: (c, w) => DefaultTextStyle(
          style: const TextStyle(
              fontFamily: kAppFontFamily,
              fontFamilyFallback: <String>[...kAppFontFallback],
              fontSize: Fs.body,
              color: Color(0xFF000000),
              decoration: TextDecoration.none),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: AppScope(
              pal: Pal.light,
              tr: const Tr('ar'),
              perf: Perf.high,
              acc: accentPair(d.settings),
              child: w!,
            ),
          ),
        ),
        home: Scaffold(
          body: Stack(children: [
            Positioned.fill(
              child: ListView.builder(
                itemCount: 40,
                itemBuilder: (c, i) => SizedBox(
                    height: 64,
                    child: ColoredBox(
                        color: Colors.primaries[i % 18].shade100)),
              ),
            ),
            Positioned(
              left: Sp.x16,
              right: Sp.x16,
              bottom: Sp.x24,
              child: AppDock(index: 0, onTap: (_) {}),
            ),
          ]),
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    Future<void> fam(String name, List<String> paths) async {
      final l = FontLoader(name);
      for (final p in paths) {
        l.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
      }
      await l.load();
    }

    await fam('Geist', [
      'assets/fonts/Geist-400.ttf',
      'assets/fonts/Geist-500.ttf',
      'assets/fonts/Geist-600.ttf',
    ]);
    await fam('IBMPlexSansArabic', [
      'assets/fonts/IBMPlexSansArabic-Regular.ttf',
      'assets/fonts/IBMPlexSansArabic-Medium.ttf',
      'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    ]);
  });

  tearDown(() {
    dp.blurScale = 1;
    dp.liquidGlass = true;
  });

  testWidgets('562 الظل الداخلي موجود في الشريط', (t) async {
    dp.liquidGlass = true;
    dp.blurScale = 0;
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('dock-inner-shadow')), findsOneWidget);
  });

  testWidgets('562 البلور مقفول: صفر فلتر في الشريط', (t) async {
    dp.liquidGlass = true;
    dp.blurScale = 0;
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.descendant(
        of: find.byKey(const ValueKey('dock-bar')),
        matching: find.byType(BackdropFilter)), findsNothing);
  });

  testWidgets('562 البلور مفتوح: فلتر واحد بس', (t) async {
    dp.liquidGlass = true;
    dp.blurScale = 1;
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.descendant(
        of: find.byKey(const ValueKey('dock-bar')),
        matching: find.byType(BackdropFilter)), findsOneWidget);
  });

  testWidgets('562 مفيش شادر انكسار في الشريط', (t) async {
    dp.liquidGlass = true;
    dp.blurScale = 1;
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.descendant(
        of: find.byKey(const ValueKey('dock-bar')),
        matching: find.byType(ShaderMask)), findsNothing);
  });
}
