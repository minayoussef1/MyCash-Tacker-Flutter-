// (435) المحفظة تحت الصفر: الرقم أحمر، وإجراء واحد مُعبّى يغطي العجز.
//   flutter test test/neg_wallet_435_test.dart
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

AppData _d(List<Wallet> ws) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: ws,
      rest: const {'tourDone': true},
    );

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'PingAR'),
        color: Pal.light.page,
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(d.settings),
            child: DefaultTextStyle.merge(
              style: const TextStyle(
                  fontFamily: 'PingAR',
                  color: Color(0xFF000000),
                  decoration: TextDecoration.none),
              child: w!,
            ),
          ),
        ),
        home: HomeScreen(onGo: (_) {}),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('435 محفظة سالبة: الرقم أحمر وإجراء التغطية ظاهر', (t) async {
    t.view.physicalSize = const Size(393, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_d(const [
      Wallet(id: 'w1', name: 'كاش', open: -134),
      Wallet(id: 'w2', name: 'بنك', open: 3241.81),
    ])));
    await t.pump(const Duration(milliseconds: 300));

    // الرقم نفسه بأحمر المصروف.
    final neg = find.text(amtText(-134, 'ج.م'));
    expect(neg, findsWidgets);
    final txt = t.widgetList<Text>(neg).first;
    expect(txt.style?.color, expText(Pal.light));
    // (488) أوزان صف الحسابات اتعادت مع رندر الصف اللي مينا وافق عليه:
    // الرصيد العادي w600 والسالب w700 (أتقل من جاره، مش w800 القديم).
    expect(txt.style?.fontWeight, FontWeight.w700);

    // (492) إجراء التغطية خرج من كارت الحسابات: مينا شافه بيكرّر نفس
    // المبلغ في نفس الصف وبيطوّل الصف عن إخوته. مكانه بقى شاشة المحافظ،
    // والصف على الرئيسية اسم + مبلغ + سهم بس.
    final cover = const Tr('ar')
        .t('neg_cover')
        .replaceFirst('{a}', amtText(134, 'ج.م'))
        .replaceFirst('{w}', 'بنك');
    expect(find.text(cover), findsNothing);
    expect(find.text(amtText(-134, 'ج.م')), findsOneWidget);
  });

  testWidgets('435 مفيش محفظة واحدة تكفي: مفيش إجراء، وفيه سطر بيقول كده',
      (t) async {
    t.view.physicalSize = const Size(393, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_d(const [
      Wallet(id: 'w1', name: 'كاش', open: -5000),
      Wallet(id: 'w2', name: 'بنك', open: 100),
    ])));
    await t.pump(const Duration(milliseconds: 300));
    // (492) سطر «مفيش محفظة واحدة تكفي» مكانه شاشة المحافظ كمان، فالكارت
    // على الرئيسية مالوش أي سطر إجراء — لا اسم بنك ولا «مفيش».
    expect(find.text(const Tr('ar').t('neg_no_cover')), findsNothing);
    expect(find.textContaining(const Tr('ar').t('neg_cover').split('{')[0]),
        findsNothing);
  });

  testWidgets('435 المحفظة الموجبة مش حمرا ومفيش إجراء', (t) async {
    t.view.physicalSize = const Size(393, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_d(const [
      Wallet(id: 'w1', name: 'كاش', open: 120),
      Wallet(id: 'w2', name: 'بنك', open: 3241.81),
    ])));
    await t.pump(const Duration(milliseconds: 300));
    final txt = t.widgetList<Text>(find.text(amtText(120, 'ج.م'))).first;
    expect(txt.style?.color, Pal.light.text);
    expect(find.text(const Tr('ar').t('neg_no_cover')), findsNothing);
  });
}
