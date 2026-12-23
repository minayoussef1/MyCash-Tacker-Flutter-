import 'package:mycash/ui/stack_menu.dart' show AppleSpring;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/wallet_accounts.dart';
import 'package:mycash/ui/wallets_screen.dart';

/// (356) المحافظ على التصميم (أ): عنوان كبير + إجمالي فوق، الكروت بنفس
/// الحركة، وتحتهم 3 صفوف إجراءات مكتوبة — من غير قايمة مكررة ولا سطور
/// تعليمات ولا زرار أزرق بعرض الشاشة.
const _wallets = [
  Wallet(id: 'w1', name: 'Cash', ico: '💵', open: 58, extra: {'kind': 'cash'}),
  Wallet(
      id: 'w2',
      name: 'فودافون كاش',
      ico: '📱',
      open: 42,
      extra: {'kind': 'wallet', 'sub': 'vodafone'}),
  Wallet(
      id: 'w3', name: 'Bank', ico: '🏦', open: 3542, extra: {'kind': 'bank'}),
];

AppData _data(List<Wallet> ws) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: ws,
      rest: const {'tourDone': true},
    );

Widget _app(AppData d) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: const Tr('ar'),
            perf: Perf.low,
            acc: const [Color(0xFF4F7CFF), Color(0xFF3B5BFF)],
            child: w!,
          ),
        ),
        home: const WalletsScreen(),
      ),
    );

void main() {
  setUp(() {
    noAnim = false;
    glassShaderOk = false;
  });

  testWidgets('356ay the stack keeps the same motion: 280ms Apple spring',
      (t) async {
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = const Size(1179, 2556);
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(_data(_wallets)));
    await t.pumpAndSettle();

    final layers =
        t.widgetList<AnimatedPositioned>(find.byType(AnimatedPositioned));
    expect(layers.length, 3);
    for (final l in layers) {
      expect(l.duration, const Duration(milliseconds: 280));
      // (531ay) نفس المدة، بس على سبرينج آبل بدل easeOutCubic.
      expect(l.curve, isA<AppleSpring>());
      expect((l.curve as AppleSpring).response,
          const Duration(milliseconds: 280));
    }

    // الضغط على شريط ورا بيطلعه قدام بالحركة، مش على طول
    final start = t.getTopLeft(find.text('Bank')).dy;
    await t.tap(find.text('Bank'));
    await t.pump(const Duration(milliseconds: 90));
    final mid = t.getTopLeft(find.text('Bank')).dy;
    await t.pumpAndSettle();
    final end = t.getTopLeft(find.text('Bank')).dy;
    expect(mid, lessThan(start));
    expect(end, lessThan(mid));
    // اللي قدام بقى Bank، والضغطة التانية بتفتح التعديل
    expect(find.text(const Tr('ar').t('acc_balance')), findsNothing);
    await t.tap(find.text('Bank'));
    await t.pumpAndSettle();
    expect(find.text(const Tr('ar').t('acc_balance')), findsOneWidget);
  });

  testWidgets('356 three labelled action rows replace the blue button',
      (t) async {
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = const Size(1179, 2556);
    addTearDown(t.view.reset);
    const tr = Tr('ar');
    await t.pumpWidget(_app(_data(_wallets)));
    await t.pumpAndSettle();

    expect(find.text(tr.t('wal_add')), findsOneWidget);
    expect(find.text(tr.t('wal_transfer')), findsOneWidget);
    expect(find.text(tr.t('fx_title')), findsOneWidget);
    // الرموز بقت Cupertino، والإيموجي مش موجود
    expect(find.textContaining('➕'), findsNothing);
    expect(find.textContaining('✏️'), findsNothing);
    expect(find.byIcon(CupertinoIcons.plus), findsOneWidget);
    // (529f) قلم الكارت اتشال: الكارت نفسه بيفتح شيت التعديل، والقلم
    // كان إشارة تانية لنفس الباب. آبل مش بتحط جليف تعديل على كارت بيتداس.
    expect(find.byIcon(CupertinoIcons.pencil), findsNothing);
    // مفيش قايمة بتكرر نفس المحافظ، ومفيش سطور تعليمات
    for (final w in _wallets) {
      expect(find.text(accLabel(w)), findsOneWidget);
    }
    expect(find.text(tr.t('wal_stack_hint')), findsNothing);
    expect(find.textContaining('اسحب'), findsNothing);
    expect(find.text(tr.t('wal_mine')), findsNothing);

    // صف التحويل بيفتح شيت التحويل
    await t.tap(find.text(tr.t('wal_transfer')));
    await t.pumpAndSettle();
    expect(find.text(tr.t('from')), findsWidgets);
    expect(find.text(tr.t('to')), findsWidgets);
    expect(find.text(tr.t('transfer')), findsWidgets);
  });

  testWidgets('356 with one wallet the transfer row is inert and says why',
      (t) async {
    t.view.devicePixelRatio = 3;
    t.view.physicalSize = const Size(1179, 2556);
    addTearDown(t.view.reset);
    const tr = Tr('ar');
    await t.pumpWidget(_app(_data([_wallets.first])));
    await t.pumpAndSettle();

    expect(find.text(tr.t('wal_transfer')), findsOneWidget);
    expect(find.text(tr.t('wal_transfer_need2')), findsOneWidget);
    // النقط مش بتظهر لمحفظة واحدة
    expect(find.byType(AnimatedPositioned), findsOneWidget);
    await t.tap(find.text(tr.t('wal_transfer')));
    await t.pumpAndSettle();
    expect(find.text(tr.t('from')), findsNothing);
  });
}
