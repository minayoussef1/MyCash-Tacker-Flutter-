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
import 'package:mycash/core/theme/tokens.dart';
import 'package:mycash/ui/customise_screen.dart';
import 'package:mycash/ui/ios_list.dart';

/// (321) «الحواف»: نصف قطر حافة الكارت بقى إعداد حقيقي.
AppData _data({Map<String, dynamic> rest = const {}}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
      rest: {'tourDone': true, ...rest},
    );

Widget _app(AppData d, Widget home, {Pal pal = Pal.light}) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: pal,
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

  group('321 الحواف', () {
    test('من غير قيمة: الحافة القياسية بتاعة التطبيق', () {
      expect(Pal.light.corner, isNull);
      expect(cardRadiusOf(Pal.light), Rd.l);
      expect(cardRadiusOf(Pal.dark), Rd.l);
    });

    test('القيمة بتوصل للحافة', () {
      expect(cardRadiusOf(Pal.light.withCorner(22)), 22);
      expect(cardRadiusOf(Pal.light.withCorner(0)), 0);
    });

    test('withCorner ما بيغيّرش أي لون ولا لون الكارت', () {
      final a = Pal.dark.withCard(hexColor('#EAF2FF'));
      final b = a.withCorner(22);
      expect(b.text, a.text);
      expect(b.page, a.page);
      expect(b.panel, a.panel);
      expect(b.card, a.card);
      expect(b.corner, 22);
    });

    test('withCard بيحافظ على الحواف', () {
      final a = Pal.light.withCorner(20);
      expect(a.withCard(hexColor('#FFF3E0')).corner, 20);
    });

    test('الكروت المشتركة بتقرا الحافة من الثيم', () {
      final s = File('lib/ui/ios_list.dart').readAsStringSync();
      // الاتنين (IosGroup وIosCard) بيمروا على نفس الدالة
      expect('BorderRadius.circular(cardRadiusOf(p))'.allMatches(s).length, 2);
      expect(s, contains('double cardRadiusOf(Pal p) => p.corner ?? Rd.l;'));
    });

    test('main.dart بيقرا cardCorner ويطبّقه', () {
      final s = File('lib/main.dart').readAsStringSync();
      expect(s, contains("d.rest['cardCorner']"));
      expect(s, contains('pal.withCorner(cornerRaw.clamp(0, 28).toDouble())'));
    });

    test('صف «الحواف» جوه نفس كارت لون الكارت وقبل قسم الخط', () {
      final s = File('lib/ui/customise_screen.dart').readAsStringSync();
      expect(s, contains("label: t('cust_corners')"));
      expect(s, contains("n.setRest('cardCorner', v.round().toString())"));
      final card = s.indexOf("label: t('cust_card_color')");
      final corners = s.indexOf("label: t('cust_corners')");
      final font = s.indexOf('cust_sec_font');
      expect(card, lessThan(corners));
      expect(corners, lessThan(font));
      // سلايدر مش زرار بيفتح شاشة، وبيقبل صفر
      expect(s, contains('valueText: d2a('));
      expect(s, contains('min: 0,\n                  max: 28,'));
    });

    test('المفتاح موجود في السبع لغات', () {
      const langs = ['ar', 'en', 'fr', 'de', 'it', 'zh', 'ja'];
      for (final l in langs) {
        expect(Tr(l).t('cust_corners').trim(), isNotEmpty, reason: l);
      }
      expect(Tr('ar').t('cust_corners'), 'الحواف');
    });
  });

  group('321 الشاشة', () {
    testWidgets('الهب بيعرض «الحواف» وقيمتها بالبكسل', (t) async {
      t.view.physicalSize = const Size(420, 1600);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(_data(), const CustomiseScreen()));
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('الحواف'), findsOneWidget);
      // الافتراضي 14 معروض كرقم مش كنسبة
      expect(find.text('14'), findsOneWidget);
      expect(find.byType(Slider), findsNothing); // مفيش Material slider
      expect(find.byType(CupertinoSlider), findsWidgets);
    });

    testWidgets('قيمة محفوظة بتظهر في الصف', (t) async {
      t.view.physicalSize = const Size(420, 1600);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(
          _app(_data(rest: {'cardCorner': '22'}), const CustomiseScreen()));
      await t.pump(const Duration(milliseconds: 50));
      expect(find.text('22'), findsOneWidget);
    });
  });
}
