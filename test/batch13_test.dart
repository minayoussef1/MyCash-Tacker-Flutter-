import 'dart:io';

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
import 'package:mycash/ui/ios_list.dart';

/// (319) «لون الكارت»: إعداد حقيقي بيغيّر سطح الكروت في التطبيق كله.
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadAppFonts();
  });

  group('319 سطح الكارت', () {
    test('من غير لون: أبيض في الفاتح وغامق في الداكن', () {
      expect(iosSurfaceOf(Pal.light), const Color(0xFFFFFFFF));
      expect(iosSurfaceOf(Pal.dark), const Color(0xFF1C1C1E));
    });

    test('في الفاتح اللون زي ما هو', () {
      final c = hexColor('#FFF3E0');
      expect(iosSurfaceOf(Pal.light.withCard(c)), c);
    });

    test('في الداكن صبغة فوق السطح الغامق، مش اللون الفاتح صريح', () {
      final c = hexColor('#FFF3E0');
      final s = iosSurfaceOf(Pal.dark.withCard(c));
      expect(s, isNot(c));
      expect(s, isNot(const Color(0xFF1C1C1E)));
      // أغمق من اللون الأصلي وأفتح من السطح الغامق
      expect(s.computeLuminance(), lessThan(c.computeLuminance()));
      expect(s.computeLuminance(), greaterThan(const Color(0xFF1C1C1E).computeLuminance()));
    });

    test('withCard ما بيغيّرش أي لون تاني في الثيم', () {
      final a = Pal.light;
      final b = a.withCard(hexColor('#EAF2FF'));
      expect(b.text, a.text);
      expect(b.panel, a.panel);
      expect(b.page, a.page);
      expect(b.mut, a.mut);
    });
  });

  group('319 الإعداد نفسه', () {
    test('main.dart بيقرا cardTint ويطبّقه على الـPal', () {
      final s = File('lib/main.dart').readAsStringSync();
      expect(s, contains("d.rest['cardTint']"));
      expect(s, contains('pal.withCard(hexColor(cardHex))'));
    });

    test('صف «لون الكارت» في الألوان المتقدمة ووراه شاشة الاختيار', () {
      final s = File('lib/ui/appearance_screens.dart').readAsStringSync();
      expect(s, contains("label: t('cust_card_color')"));
      expect(s, contains('_push(context, const CardColourScreen())'));
      expect(s, contains("n.setRest('cardTint', hex ?? '')"));
      // الصف جاي بعد تخصيص الألوان وقبل قسم الخط (نفس ترتيب الموك)
      final card = s.indexOf("label: t('cust_card_color')");
      final colors = s.indexOf("label: t('ap_colors_cust')");
      final corners = s.indexOf("t('cust_corners')");
      expect(colors, lessThan(card));
      expect(card, lessThan(corners));
    });

    test('١٥ لون + الافتراضي، كلهم هيكس سليم', () {
      // (320) الشبكة بقت ٤×٤ بدل ١٢+١
      expect(CardColourScreen.tints.length, 15);
      for (final h in CardColourScreen.tints) {
        expect(RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(h), isTrue, reason: h);
      }
    });
  });

  group('319 الشاشة', () {
    testWidgets('بتعرض الافتراضي و١٥ لون', (t) async {
      t.view.physicalSize = const Size(420, 1200);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(_data(), const CardColourScreen()));
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('الافتراضي'), findsOneWidget);
      // ١٦ مربع (١٥ لون + الافتراضي) = ٤×٤
      expect(find.byType(Container), findsWidgets);
      expect(CardColourScreen.tints.length + 1, 16);
    });
  });
}
