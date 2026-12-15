import 'dart:io';
import 'dart:math' as math;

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
import 'package:mycash/ui/appearance_screens.dart';
import 'package:mycash/ui/kit.dart';

/// (320) سهم واحد لكل الاتجاهات + شبكة ألوان ٤×٤.
AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
      rest: {'tourDone': true},
    );

Widget _dir(TextDirection d, Widget child) => MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => ProviderScope(
          overrides: [appProvider.overrideWith((ref) => AppNotifier(_data()))],
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(const Settings(cur: 'ج.م', lang: 'ar', done: true)),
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
        // الاتجاه جوه MaterialApp: هو بيحط Directionality بتاعته من الـlocale
        home: Directionality(textDirection: d, child: child),
      );

/// شجرة Lab بسيطة لقياس بُعد الألوان عن بعضها.
List<double> _lab(Color c) {
  final r = c.r, g = c.g, b = c.b;
  double lin(double v) => v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  final rr = lin(r), gg = lin(g), bb = lin(b);
  final x = (rr * 0.4124 + gg * 0.3576 + bb * 0.1805) / 0.95047;
  final y = rr * 0.2126 + gg * 0.7152 + bb * 0.0722;
  final z = (rr * 0.0193 + gg * 0.1192 + bb * 0.9505) / 1.08883;
  double f(double t) => t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
  return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppFonts();
  });

  group('320 اتجاه السهم', () {
    testWidgets('عربي: الرجوع يمين، الصف شمال', (t) async {
      late BuildContext ctx;
      await t.pumpWidget(_dir(TextDirection.rtl, Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      })));
      expect(chevIconOf(ctx, start: true), CupertinoIcons.chevron_right);
      expect(chevIconOf(ctx, start: false), CupertinoIcons.chevron_left);
    });

    testWidgets('إنجليزي: الرجوع شمال، الصف يمين', (t) async {
      late BuildContext ctx;
      await t.pumpWidget(_dir(TextDirection.ltr, Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      })));
      expect(chevIconOf(ctx, start: true), CupertinoIcons.chevron_left);
      expect(chevIconOf(ctx, start: false), CupertinoIcons.chevron_right);
    });

    test('chev() بياخد قراره من نفس الدالة', () {
      final s = File('lib/ui/kit.dart').readAsStringSync();
      expect(s, contains('chevIconOf(c, start: false)'));
      expect(s, contains('IconData chevIconOf(BuildContext c, {required bool start})'));
      // مفيش قرار اتجاه تاني جوه chev()
      expect(s.contains('TextDirection.rtl'), isTrue); // القرار كله في مكان واحد
      expect('TextDirection.rtl'.allMatches(s).length, 1);
    });

    test('مفيش سهم اتجاهي متثبت بره الدالة', () {
      const files = [
        'lib/ui/add_screen.dart',
        'lib/ui/plan_screen.dart',
        'lib/ui/salary_screen.dart',
        'lib/ui/drive_backup_screen.dart',
        'lib/ui/consent_screen.dart',
        'lib/ui/crash_log_screen.dart',
        'lib/ui/onboarding_screen.dart',
      ];
      for (final f in files) {
        final s = File(f).readAsStringSync();
        expect(s.contains('CupertinoIcons.chevron_left'), isFalse, reason: f);
        expect(s.contains('CupertinoIcons.chevron_right'), isFalse, reason: f);
        expect(s.contains('CupertinoIcons.chevron_back'), isFalse, reason: f);
        expect(s.contains('CupertinoIcons.chevron_forward'), isFalse, reason: f);
      }
    });

    test('سهم الرجوع في الهيدر: مفيش لفة يدوية بتلغي تقلب الأيقونة', () {
      final s = File('lib/ui/ios_list.dart').readAsStringSync();
      expect(s, contains('CupertinoIcons.back'));
      expect(s.contains('Transform.flip'), isFalse);
      // الأيقونة نفسها بتتقلب لوحدها مع اتجاه القراءة
      expect(CupertinoIcons.back.matchTextDirection, isTrue);
    });

    test('شاشة التقارير بتتنقل بين الشهور في اتجاه LTR مقصود', () {
      final s = File('lib/ui/reports_screen.dart').readAsStringSync();
      // الاتنين جوه Directionality(textDirection: ltr) — سابق/تالي مش أسهم صفوف
      expect(s, contains('textDirection: TextDirection.ltr'));
    });
  });

  group('320 شبكة الألوان', () {
    test('١٥ لون، كلهم هيكس سليم ومفيش تكرار', () {
      final tints = CardColourScreen.tints;
      expect(tints.length, 15);
      for (final h in tints) {
        expect(RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(h), isTrue, reason: h);
      }
      expect(tints.toSet().length, 15);
    });

    test('كل لون بعيد عن اللي جنبه (فرق Lab >= 6.5)', () {
      final labs = CardColourScreen.tints.map((h) => _lab(hexColor(h))).toList();
      var worst = double.infinity;
      for (var i = 0; i < labs.length; i++) {
        for (var j = i + 1; j < labs.length; j++) {
          final d = math.sqrt(math.pow(labs[i][0] - labs[j][0], 2) +
              math.pow(labs[i][1] - labs[j][1], 2) +
              math.pow(labs[i][2] - labs[j][2], 2));
          if (d < worst) worst = d;
        }
      }
      expect(worst, greaterThanOrEqualTo(6.5));
    });

    test('التباين مع النص الغامق لسه عالي (>= 10:1)', () {
      final dark = const Color(0xFF1C1C1E);
      double lum(Color c) => c.computeLuminance();
      for (final h in CardColourScreen.tints) {
        final c = hexColor(h);
        final cr = (lum(c) + .05) / (lum(dark) + .05);
        expect(cr, greaterThanOrEqualTo(10.0), reason: h);
      }
    });

    testWidgets('الشبكة ٤×٤ بالظبط: ١٥ لون + الافتراضي', (t) async {
      t.view.physicalSize = const Size(420, 1200);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(_dir(
        TextDirection.rtl,
        const CardColourScreen(),
      ));
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('الافتراضي'), findsOneWidget);
      // الشبكة Wrap: ١٥ لون + الافتراضي = ١٦ مربع = ٤ صفوف × ٤
      final wrap = t.widget<Wrap>(find.byType(Wrap).first);
      expect(wrap.spacing, isNotNull);
      expect(wrap.children.length, 16);
      expect(wrap.children.length % 4, 0);
    });
  });
}
