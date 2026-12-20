import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/fonts.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/appearance_screens.dart';

/// (351) «التخصيص» اتشال نهائيًا. كل حاجة كانت فيه بقت في شاشة المظهر أو في
/// «ألوان متقدمة»، والشاشات الميتة اللي كانت بتكرر نفس الإعدادات اتشالت معاه.
/// الاختبارات دي بتحرس إن مفيش رجوع ولا وظيفة ضاعت.
AppData _data({Map<String, dynamic> rest = const {}}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
      rest: {'tourDone': true, ...rest},
    );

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

void _big(WidgetTester t) {
  t.view.physicalSize = const Size(420, 1700);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
  });

  group('351 التخصيص خرج من الشجرة', () {
    test('ملف customise_screen.dart مش موجود', () {
      expect(File('lib/ui/customise_screen.dart').existsSync(), isFalse);
    });

    test('مفيش ملف في lib بيستورده أو بينادي CustomiseScreen', () {
      for (final f in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final s = f.readAsStringSync();
        expect(s.contains('customise_screen.dart'), isFalse, reason: f.path);
        expect(s.contains('CustomiseScreen'), isFalse, reason: f.path);
      }
    });

    test('الشاشات الميتة التانية اتشالت كمان', () {
      final app = File('lib/ui/appearance_screens.dart').readAsStringSync();
      final look = File('lib/ui/look_widgets.dart').readAsStringSync();
      expect(app.contains('class ModePickerScreen'), isFalse);
      expect(app.contains('class _BlurScreen'), isFalse);
      expect(look.contains('class StackPicker'), isFalse);
    });
  });

  group('351 الوظايف اللي كانت في التخصيص ليها بيت واحد', () {
    test('المظهر فيه لون الكارت والحواف والتمويه والأرقام والودجات والخط', () {
      final s = File('lib/ui/appearance_screens.dart').readAsStringSync();
      expect(s, contains('const AdvancedColorsScreen()')); // لون الكارت + الحواف
      expect(s, contains("label: t('cust_card_color')"));
      expect(s, contains("n.setRest('cardCorner', v.round().toString())"));
      expect(s, contains("label: t('digits_title')"));
      expect(s, contains('const WidgetsScreen()'));
      // (507) شاشة اختيار الخط اتشالت: خط التطبيق ثابت في الثيم.
      expect(s, isNot(contains('const FontScreen()')));
      expect(s, contains("label: t('look_font_scale')"));
    });

    test('التمويه ليه كاتب واحد بس في التطبيق كله', () {
      for (final f in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final s = f.readAsStringSync();
        if (f.path.endsWith('app_state.dart')) continue; // setBlur نفسه
        expect(s.contains("setRest('noBlur'"), isFalse, reason: f.path);
        expect(s.contains("setRest('blurScale'"), isFalse, reason: f.path);
      }
      expect(File('lib/core/state/app_state.dart').readAsStringSync(),
          contains('void setBlur(String v)'));
    });

    test('حجم الواجهة رجع منفصل عن حجم الخط', () {
      final appearance = File('lib/ui/appearance_screens.dart').readAsStringSync();
      final main = File('lib/main.dart').readAsStringSync();
      expect(appearance, contains("label: t('look_font_scale')"));
      expect(appearance, contains("label: t('look_ui_zoom')"));
      expect(appearance, contains("setScale('uiZoom', 1.0)"));
      expect(main, contains("sc('uiZoom').clamp(0.85, 1.15)"));
      expect(main, contains('child: Transform.scale('));
    });

    test('مفاتيح الرئيسية بقت في المظهر، ومفيش شاشة رئيسية تانية', () {
      final app = File('lib/ui/appearance_screens.dart').readAsStringSync();
      for (final k in ['showVerdict', 'showForecast', 'showDebts', 'monthRep']) {
        expect(app, contains("setRest('$k'"), reason: k);
      }
      final set = File('lib/ui/settings_screen.dart').readAsStringSync();
      expect(set.contains('_HomePrefsScreen'), isFalse);
    });
  });

  group('351 الشاشات بتشتغل', () {
    testWidgets('المظهر بيعرض التمويه والأرقام ومفاتيح الرئيسية', (t) async {
      _big(t);
      await t.pumpWidget(_app(_data(), const AppearanceScreen()));
      await t.pump(const Duration(milliseconds: 50));
      for (final label in ['التمويه', 'شكل الأرقام', 'ودجات الرئيسية']) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      // سوّي مؤقتات ظهور الصفوف عشان مفيش pending timers
      await t.pump(const Duration(milliseconds: 600));
    });

    testWidgets('ألوان متقدمة فيها لون الكارت والحواف', (t) async {
      _big(t);
      await t.pumpWidget(_app(_data(), const AdvancedColorsScreen()));
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('لون الكارت'), findsOneWidget);
      expect(find.text('الحواف'), findsOneWidget);
      expect(find.text('14'), findsOneWidget); // الافتراضي بالبكسل
      await t.pump(const Duration(milliseconds: 600));
    });
  });
}
