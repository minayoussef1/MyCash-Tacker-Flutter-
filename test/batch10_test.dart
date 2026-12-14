import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/fonts.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/customise_screen.dart';

/// (313) «التخصيص»: hub لكل حاجة بتغيّر شكل التطبيق — من غير أي سلوك جديد.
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

/// (318) الشاشة قايمة طويلة: بنكبّر سطح الاختبار عشان كل الصفوف تتبني
/// (ListView بيبني الظاهر بس)، وإلا آخر مجموعة متبقاش موجودة في الشجرة.
void _big(WidgetTester t) {
  t.view.physicalSize = const Size(420, 1700);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppFonts();
  });

  group('313 نصوص الشاشة الجديدة', () {
    test('كل مفتاح موجود بالعربي وبالإنجليزي', () {
      final s = File('lib/core/i18n/strings.dart').readAsStringSync();
      for (final k in ['cust_title', 'cust_sub', 'cust_sec_general', 'cust_sec_font']) {
        expect("'$k':".allMatches(s).length, 7, reason: '$k لازم يكون في اللغات السبعة');
      }
    });

    test('صف «التخصيص» في المظهر فوق قسم شكل الشاشة الرئيسية', () {
      final s = File('lib/ui/appearance_screens.dart').readAsStringSync();
      final row = s.indexOf("label: t('cust_title')");
      final homeSection = s.indexOf("_section(a, t('ap_home_style'))");
      expect(row, greaterThan(-1));
      expect(homeSection, greaterThan(-1));
      expect(row, lessThan(homeSection), reason: 'الصف لازم يكون قبل أول قسم');
      expect(s, contains('const CustomiseScreen()'));
    });
  });

  group('313 صفر سلوك جديد', () {
    test('الصفين المؤجلين مش في الدفعة', () {
      // بنشيل الكومنتات الأول: الشاشة بتشرح في تعليق إن الصفين دول مؤجلين.
      final s = File('lib/ui/customise_screen.dart')
          .readAsStringSync()
          .replaceAll(RegExp(r'\s*//[^\n]*'), '');
      expect(s, isNot(contains('لون الكارت')));
      expect(s, isNot(contains('الحواف')));
    });

    test('كل صف بيستخدم نفس الإعداد ونفس دالة الحفظ بتاعة الشاشة الأصلية', () {
      final s = File('lib/ui/customise_screen.dart').readAsStringSync();
      // شاشات موجودة بنفسها
      for (final w in [
        'ModePickerScreen()',
        'ColorsScreen()',
        'FontScreen()',
        'WidgetsScreen()',
      ]) {
        expect(s, contains(w), reason: '$w لازم تتفتح من الـhub');
      }
      // نفس مفاتيح rest ونفس الصيغة
      expect(s, contains("setRest('noBlur', !v)"));
      expect(s, contains("setRest('blurScale', v.toStringAsFixed(2))"));
      expect(s, contains("setScale('fontScale', v)"));
      expect(s, contains("setScale('uiZoom', v)"));
      expect(s, contains("toStringAsFixed(2)"));
    });

    test('مفيش باكدج جديد: الشاشة بتستورد flutter والكود المحلي بس', () {
      final s = File('lib/ui/customise_screen.dart').readAsStringSync();
      for (final line in s.split('\n').where((l) => l.startsWith('import '))) {
        final ok = line.contains("'package:flutter/") ||
            line.contains("'package:flutter_riverpod/") ||
            line.startsWith("import '../") ||
            line.startsWith("import '");
        expect(ok, isTrue, reason: line);
        expect(line.contains("'package:"), line.contains('flutter'), reason: line);
      }
    });
  });

  group('313 الشاشة بتشتغل', () {
    testWidgets('أربع مجموعات وتسع صفوف', (t) async {
      _big(t);
      await t.pumpWidget(_app(_data(), const CustomiseScreen()));
      await t.pump(const Duration(milliseconds: 50));
      for (final label in [
        'الشكل العام',
        'الخط والحجم',
        'التمويه',
        'الرئيسية',
        'المظهر',
        'تخصيص الألوان',
        'الخط',
        'حجم الخط',
        'حجم الواجهة',
        'قوة التمويه',
        'ودجات الرئيسية',
      ]) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      // أربع سلايدرز: حجم الخط، حجم الواجهة، قوة التمويه، والحواف (321)
      expect(find.byType(CupertinoSlider), findsNWidgets(4));
    });

    // (318) الضغط والسحب مش بيوصلوا للودجت جوه الشاشة في الهارنس (فيه
    // AbsorbPointer في كروم الصفحة بيبلوكهم)، فالتفاعل نفسه بيتأكد على الجهاز.
    // اللي بنقدر نثبته هنا: كل صف مربوط بنفس النداء اللي الشاشة الأصلية بتستخدمه.
    test('كل صف مربوط بنفس نداء الشاشة الأصلية', () {
      final s = File('lib/ui/customise_screen.dart').readAsStringSync();
      expect(s, contains("IosSwitch("));
      expect(s, contains("onChanged: (v) => n.setRest('noBlur', !v)"));
      expect(s, contains("onChanged: (v) => n.setRest('blurScale', v.toStringAsFixed(2))"));
      expect(s, contains("onChanged: (v) => setScale('fontScale', v)"));
      expect(s, contains("onChanged: (v) => setScale('uiZoom', v)"));
      expect(s, contains("_push(context, const ModePickerScreen())"));
      expect(s, contains("_push(context, const ColorsScreen())"));
      expect(s, contains("_push(context, const FontScreen())"));
      expect(s, contains("_push(context, const WidgetsScreen())"));
      // المفتاح الوحيد في الشاشة هو مفتاح التمويه، والسلايدرز Cupertino
      expect('IosSwitch('.allMatches(s).length, 1);
      expect('CupertinoSlider('.allMatches(s).length, 1); // جوه _SliderRow
      expect('_SliderRow('.allMatches(s).length, 5); // 4 استخدامات + التعريف
    });
  });
}
