// (563/564) عدسة ٢١٩ على دوك ٥٦٢، بأرقام 564: الشريط بقى شادر انكسار بيحنـي اللي وراه، والكبسولة
// والأيقونات والحركة بتاعة ٥٦٢ زي ما هي. التست بيحرس حاجتين: البوابة (الشادر +
// المفتاح + التمويه + الأداء) بأرقام ٢١٩، وإن العدسة لما تقف بيرجع زجاج ٥٦٢
// بالظبط من غير رمي.
import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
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

Widget _lens({required bool dark}) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            height: 58,
            child: DockLens(radius: 24, dark: dark),
          ),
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

  test('563 بوابة العدسة: كل الشروط لازمة', () {
    bool on({
      bool glass = true,
      bool blur = true,
      bool shaderLoaded = true,
      bool filterOk = true,
      Perf perf = Perf.high,
    }) =>
        dockLensOn(
            glass: glass,
            blur: blur,
            shaderLoaded: shaderLoaded,
            filterOk: filterOk,
            perf: perf);

    expect(on(), isTrue);
    expect(on(glass: false), isFalse, reason: 'مفتاح الزجاج مقفول');
    expect(on(blur: false), isFalse, reason: 'التمويه مقفول');
    expect(on(shaderLoaded: false), isFalse, reason: 'الشادر ما اتحمّلش');
    expect(on(filterOk: false), isFalse, reason: 'الجهاز مش بيدعم شادر فلتر');
    expect(on(perf: Perf.low), isFalse, reason: 'أداء منخفض');
  });

  testWidgets('563 العدسة بأرقامها (565: blur 0.4، باند 12، index 1.06)', (t) async {
    await t.pumpWidget(_lens(dark: true));
    await t.pump(const Duration(milliseconds: 100));

    final lens = t.widget<LiquidGlassLens>(find.byType(LiquidGlassLens));
    final s = lens.style;
    // (565) الأرقام بقت ثوابت في dock.dart: blur 0.4، باند 12، index 1.06.
    // التست بيربطها بالثوابت عشان أي تعديل يبان هنا.
    expect(s.refractionIndex, 1.06);
    expect(s.refractionWidth, 12);
    expect(s.blur, .4);
    expect(s.saturation, 1.12);
    expect(s.dispersion, 0);
    expect(s.color, const Color(0x140C0C10));
    expect(s.specular!.thickness, 2.0);
    expect(s.specular!.sharpness, .55);
    expect(s.specular!.angle, 39);
    expect(s.specular!.spread, .95);
    expect(s.specular!.intensity, 1.6);
    expect(s.glow!.thickness, 12);
    expect(s.glow!.angle, 90);
    expect(s.glow!.spread, .55);
    expect(s.glow!.intensity, .6);
    expect(find.byKey(const ValueKey('dock-lens')), findsOneWidget);
  });

  testWidgets('563 الحرف الواضح: أبيض ٢٢٪ داكن، أسود ٧٪ فاتح', (t) async {
    Future<Color> rimOf(bool dark) async {
      await t.pumpWidget(_lens(dark: dark));
      await t.pump(const Duration(milliseconds: 50));
      final boxes = t.widgetList<DecoratedBox>(find.descendant(
          of: find.byType(DockLens), matching: find.byType(DecoratedBox)));
      final b = boxes
          .map((w) => w.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.border != null);
      return (b.border! as Border).top.color;
    }

    expect(await rimOf(true), Colors.white.withValues(alpha: .22));
    expect(await rimOf(false), Colors.black.withValues(alpha: .07));
  });

  // (565) حالتين بس للشريط: عدسة، أو سطح مصمت ٨٦٪. الحالة اللي بينهم (زجاج
  // ٤٠٪ من غير بلور) اتشالت.
  Future<void> expectSolid(WidgetTester t) async {
    expect(find.byType(LiquidGlassLens), findsNothing);
    expect(find.byKey(const ValueKey('dock-inner-shadow')), findsNothing);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('dock-bar')),
            matching: find.byType(BackdropFilter)),
        findsNothing);
    final box = t.widget<ColoredBox>(find
        .descendant(
            of: find.byKey(const ValueKey('dock-bar')),
            matching: find.byType(ColoredBox))
        .first);
    expect(box.color, const Color(0xDBFFFFFF));
  }

  testWidgets('565 الزجاج مقفول: الشريط مصمت ٨٦٪ من غير عدسة ولا بلور',
      (t) async {
    dp.liquidGlass = false;
    dp.blurScale = 1;
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 300));
    await expectSolid(t);
  });

  testWidgets('565 التمويه مقفول لوحده: الشريط مصمت برضه', (t) async {
    dp.liquidGlass = true;
    dp.blurScale = 0;
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 300));
    await expectSolid(t);
  });

  test('565 قفل الزجاج بيقفل التمويه معاه', () {
    final n = AppNotifier(_data());
    expect(n.state.rest['noBlur'], isNot(true));
    n.setRest('liquidGlass', false);
    expect(n.state.rest['noBlur'], isTrue,
        reason: 'المفتاحين بقوا متزامنين');
    n.setRest('liquidGlass', true);
    expect(n.state.rest['noBlur'], isTrue,
        reason: 'فتح الزجاج مش بيرجّع التمويه لوحده');
  });

  testWidgets('565 مفيش شادر فلتر في بيئة الاختبار: الشريط بيرجع مصمت',
      (t) async {
    // البوابة بتشترط دعم شادر الفلتر (زي ٢١٩)، وده مش متاح في بيئة الاختبار،
    // فاللي بيترسم هنا هو الـfallback بالظبط — نفس اللي بيحصل على جهاز من
    // غير Impeller: سطح مصمت، مش عدسة ومش ٤٠٪.
    expect(ImageFilter.isShaderFilterSupported, isFalse);
    dp.liquidGlass = true;
    dp.blurScale = 1;
    await t.pumpWidget(_app(_data()));
    await t.pump(const Duration(milliseconds: 300));
    await expectSolid(t);
  });

  test('565 العدسة تحت الأيقونات والكبسولة (حرس على المصدر)', () {
    // الأيقونات والكبسولة مش جوه مسار العدسة: العدسة أول طبقة في الستاك،
    // وبعدها الأيقونات، وبعدها الكبسولة. فالانكسار بياخد اللي ورا الشريط بس.
    final src = File('lib/ui/dock.dart').readAsStringSync();
    final lens = src.indexOf('DockLens(radius: Rd.xxl, dark: dark)');
    final icons = src.indexOf('_dockIcon(i, false, idle)');
    final cap = src.indexOf("ValueKey('dock-capsule')");
    expect(lens > 0 && icons > lens && cap > icons, isTrue,
        reason: 'الترتيب لازم يكون: عدسة ← أيقونات ← كبسولة');
    expect(src.contains('ShaderMask'), isFalse,
        reason: 'مفيش أي شادر بيتطبق على الأيقونات');
  });

  test('565 الدوك: عدسة أو مصمت، مفيش مادة تالتة (حرس على المصدر)', () {
    final src = File('lib/ui/dock.dart').readAsStringSync();
    expect(src.contains('final lensOn = dockLensOn('), isTrue,
        reason: 'البوابة لازم تتندّه من الدوك');
    final i = src.indexOf('child: lensOn');
    final j = src.indexOf('ColoredBox(color: surface)', i);
    expect(i > 0 && j > i, isTrue, reason: 'اختيار الشريط لازم يبدأ بالعدسة');
    final branch = src.substring(i, j);
    expect(branch.contains('DockLens('), isTrue);
    expect(branch.contains('_GlassBar'), isFalse,
        reason: 'زجاج ٤٠٪ اتشال في ٥٦٥ — حالتين بس');
  });
}
