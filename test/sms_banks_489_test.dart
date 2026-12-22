// (489) شاشة رسائل البنك بالشكل الجديد: صف واحد لكل محفظة (٤٤، اسم المحفظة
// والبنك المربوط جنبه، سهم)، والضغط بيفتح ليستة بنوك فيها اختيار واحد ✓،
// وآخر صف «بنك مش في القائمة».
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/sms_screen.dart';

AppData _data({Map<String, dynamic> rest = const {}}) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [
        Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 1000),
        Wallet(id: 'w2', name: 'بنك', ico: '🏦', open: 5000),
      ],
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
  });

  testWidgets('489 صف لكل محفظة: ٤٤، والبنك المربوط جنبه، ومفيش شرائح',
      (t) async {
    t.view.physicalSize = const Size(393, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(
        _data(rest: {
          'walletSrc': {'w1': 'alexbank'}
        }),
        const BankSmsScreen()));
    await t.pump(const Duration(milliseconds: 400));

    // «مش متابعة» ما بقتش خيار في الشاشة
    expect(find.text(const Tr('ar').t('sms_src_none')), findsNothing);
    // المحفظة المربوطة بتقول اسم البنك، واللي مش مربوطة بتقول من غير بنك
    expect(find.text('ALEXBANK'), findsOneWidget);
    expect(find.text(const Tr('ar').t('sms_no_bank')), findsOneWidget);
    // ٤٤ لكل صف
    for (final id in ['w1', 'w2']) {
      expect(t.getSize(find.byKey(ValueKey('smsWallet-$id'))).height,
          closeTo(44, .5),
          reason: id);
    }
  });

  testWidgets('489 الضغط على صف محفظة بيفتح ليستة البنوك', (t) async {
    t.view.physicalSize = const Size(393, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data(), const BankSmsScreen()));
    await t.pump(const Duration(milliseconds: 400));

    await t.tap(find.byKey(const ValueKey('smsWallet-w1')));
    await t.pumpAndSettle();
    expect(find.byType(SmsBanksScreen), findsOneWidget);
    // الشاشة الفرعية بتعرض صفوف البنوك وآخرها «بنك مش في القائمة»
    expect(find.text('ALEXBANK'), findsOneWidget);
    expect(find.text(const Tr('ar').t('sms_bank_new')), findsOneWidget);
  });

  testWidgets('489 اختيار بنك بيتحفظ على طول وال✓ بتظهر عليه', (t) async {
    t.view.physicalSize = const Size(393, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data(), const SmsBanksScreen(walletId: 'w1')));
    await t.pump(const Duration(milliseconds: 400));

    expect(find.byIcon(CupertinoIcons.checkmark), findsNothing);
    await t.tap(find.byKey(const ValueKey('smsBank-ALEXBANK')));
    // الحفظ بيكتب على القرص وبيرتّب التذكيرات: بنسيب تايمراتهم تخلص قبل ما
    // التست يقفل، وإلا بيفشل بتايمرات معلّقة مش بعيب في الشاشة.
    await t.pump(const Duration(seconds: 4));

    final c = ProviderScope.containerOf(t.element(find.byType(SmsBanksScreen)));
    final saved = c.read(appProvider).rest['walletSrc'] as Map;
    expect(saved['w1'], 'alexbank');
    expect(find.byIcon(CupertinoIcons.checkmark), findsOneWidget,
        reason: 'ال✓ لازم تظهر على المختار');
    // نفس هندسة الصف: ٤٤
    expect(t.getSize(find.byKey(const ValueKey('smsBank-ALEXBANK'))).height,
        closeTo(44, .5));
  });

  testWidgets('489 آخر صف «بنك مش في القائمة» بيفتح إضافة محفظة نوعها بنك',
      (t) async {
    t.view.physicalSize = const Size(393, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data(), const SmsBanksScreen(walletId: 'w1')));
    await t.pump(const Duration(milliseconds: 400));

    final row = find.byKey(const ValueKey('smsBankNew'));
    expect(row, findsOneWidget);
    expect(t.getSize(row).height, closeTo(44, .5));
    // (526) قايمة البنوك بقت ٤٠ مصدر، فالصف الأخير بقى تحت الشاشة —
    // لازم نسكرول له قبل الدوس.
    await t.ensureVisible(row);
    await t.pumpAndSettle();
    await t.tap(row);
    await t.pumpAndSettle();
    // شيت إضافة المحفظة اللي عندنا (مش شاشة جديدة) — زرار الإضافة ظاهر
    expect(find.text(const Tr('ar').t('acc_add')), findsOneWidget);
  });
}
