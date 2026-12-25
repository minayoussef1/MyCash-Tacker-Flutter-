// (557) المفتاحين من الإعدادات للكارت، مش من الكارت لنفسه: التست بيبني
// الرئيسية بـ`rest` فيه المفتاح، وبيتأكد إن الكارت اتغيّر فعلاً — عشان
// «مفتاح مكتوب ومش مقروء» هو أسوأ شكل عند مينا.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/home_screen.dart';

String _d(int back) => isoDay(DateTime.now().subtract(Duration(days: back)));

/// ٣ مصروفات متغيّرة في الشهر الحالي → التوقع `ok` وله رقم، وفيه نصيحة.
AppData _data(Map<String, dynamic> rest) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: [
        Tx(
            id: 'a1',
            type: 'expense',
            cat: 'أكل',
            amt: 180,
            note: 'سوبر ماركت',
            date: _d(0),
            t: 720,
            w: 'w1'),
        Tx(
            id: 'a2',
            type: 'expense',
            cat: 'مواصلات',
            amt: 115,
            note: 'تاكسي',
            date: _d(1),
            t: 600,
            w: 'w1'),
        Tx(
            id: 'a3',
            type: 'expense',
            cat: 'أكل',
            amt: 240,
            note: 'غدا',
            date: _d(3),
            t: 800,
            w: 'w1'),
      ],
      wallets: const [Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 9000)],
      rest: {'tourDone': true, 'homeWidgets': {'subs': false}, ...rest},
    );

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: const [Color(0xFF007AFF), Color(0xFF5856D6)],
            child: w!,
          ),
        ),
        home: HomeScreen(onGo: (_) {}),
      ),
    );

Future<void> _boot(WidgetTester t, AppData d) async {
  t.view.physicalSize = const Size(393, 852);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(d));
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpAndSettle(const Duration(milliseconds: 50));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('557 المفتاحين مفتوحين: تابين', (t) async {
    await _boot(t, _data(const {}));
    expect(find.byKey(const ValueKey('fcSeg-track')), findsOneWidget);
    expect(find.text('توقع نهاية الشهر'), findsOneWidget);
    expect(find.text('نصيحة اليوم'), findsOneWidget);
  });

  testWidgets('557 showTip مقفول: الكارت توقع لوحده', (t) async {
    await _boot(t, _data(const {'showTip': false}));
    expect(find.byKey(const ValueKey('fcSeg-track')), findsNothing);
    expect(find.byKey(const ValueKey('fcBody')), findsOneWidget);
    expect(find.text('نصيحة اليوم'), findsNothing);
  });

  testWidgets('557 showForecast مقفول: الكارت نصيحة لوحده', (t) async {
    await _boot(t, _data(const {'showForecast': false}));
    expect(find.byKey(const ValueKey('fcSeg-track')), findsNothing);
    expect(find.byKey(const ValueKey('fcBody')), findsNothing);
    expect(find.text('توقع نهاية الشهر'), findsNothing);
    expect(find.text('نصيحة اليوم'), findsOneWidget);
  });

  testWidgets('557 الاتنين مقفولين: مفيش كارت', (t) async {
    await _boot(t, _data(const {'showForecast': false, 'showTip': false}));
    expect(find.byKey(const ValueKey('fcCardC')), findsNothing);
    expect(find.text('توقع نهاية الشهر'), findsNothing);
    expect(find.text('نصيحة اليوم'), findsNothing);
  });

  test('557 المفتاحين في نفس المجموعة في شاشة المظهر، مش متفرقين', () {
    // حارس على المصدر: الاتنين بين `IosGroup(header: t(\'ap_sec_home\')`
    // وبين نهاية المجموعة، وبعدهما مباشرة بعض.
    final src = File('lib/ui/appearance_screens.dart').readAsStringSync();
    final g = src.indexOf("IosGroup(header: t('ap_sec_home')");
    expect(g, greaterThan(-1));
    final fc = src.indexOf("t('tg_forecast')", g);
    final tip = src.indexOf("t('tip_title')", g);
    expect(fc, greaterThan(g), reason: 'مفتاح التوقع جوه مجموعة الرئيسية');
    expect(tip, greaterThan(fc), reason: 'ومفتاح النصيحة بعده في نفس المجموعة');
    // مفيش مجموعة تانية بينهم
    final between = src.substring(fc, tip);
    expect(between.contains('IosGroup('), isFalse);
    // والاتنين بيقروا نفس الحقل اللي الكارت بيقراه
    expect(src.contains("setRest('showTip'"), isTrue);
    expect(src.contains("setRest('showForecast'"), isTrue);
  });
}
