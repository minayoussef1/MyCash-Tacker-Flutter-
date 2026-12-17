import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/legal/legal.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/debts_screen.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/ios_feedback.dart';
import 'package:mycash/ui/plan_screen.dart';
import 'package:mycash/ui/reports_screen.dart';
import 'package:mycash/ui/sms_screen.dart';
import 'package:mycash/ui/wallets_screen.dart';

/// (376) الحالات الفاضية: العنوان والسطر والإجراء، على حساب فاضي بالظبط.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const tr = Tr('ar');

  void drain(WidgetTester t) {
    for (var i = 0; i < 40; i++) {
      if (t.takeException() == null) return;
    }
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 14; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    drain(t);
  }

  Future<void> pump(WidgetTester t, Widget screen,
      {List<Tx> tx = const []}) async {
    t.view.devicePixelRatio = 2.0;
    t.view.physicalSize = const Size(786, 1556);
    t.view.viewPadding = const FakeViewPadding(top: 118, bottom: 68);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    const record = MethodChannel('com.llfbandit.record/messages');
    final dir = Directory.systemTemp.createTempSync('mycash-376');
    File('${dir.path}/legal.json').writeAsStringSync('{"v":"$legalVersion"}');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(pathProvider, (_) async => dir.path);
    messenger.setMockMethodCallHandler(record, (_) async => null);
    addTearDown(() {
      messenger.setMockMethodCallHandler(pathProvider, null);
      messenger.setMockMethodCallHandler(record, null);
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    final d = AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: tx,
      wallets: const [],
      rest: {'tourDone': true, 'noAnim': true, 'noBlur': true},
    );
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(d))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: tr,
            perf: Perf.high,
            acc: const [Color(0xFF306B60), Color(0xFF25574E)],
            child: w!,
          ),
        ),
        home: screen,
      ),
    ));
    await t.pump(const Duration(milliseconds: 500));
    await settle(t);
  }

  testWidgets('376 wallets فاضية: عنوان وسطر وزر إضافة شغّال', (t) async {
    await pump(t, const WalletsScreen());
    final es = find.byType(EmptyState);
    expect(es, findsOneWidget);
    expect(find.text(tr.t('wal_empty')), findsOneWidget);
    expect(find.text(tr.t('wal_empty_sub')), findsOneWidget);
    expect(find.text(tr.t('wal_empty_btn')), findsOneWidget);
    // الزر بيفتح الفورم فعلًا.
    await t.tap(find.text(tr.t('wal_empty_btn')));
    await settle(t);
    expect(find.byType(TextField), findsWidgets,
        reason: 'الزر مافتحش فورم المحفظة');
  });

  testWidgets('376 plan مفيهاش فواتير: عنوان وسطر وزر', (t) async {
    await pump(t, const PlanScreen());
    expect(find.text(tr.t('fixed_empty')), findsOneWidget);
    expect(find.text(tr.t('fixed_empty_sub')), findsOneWidget);
    expect(find.text(tr.t('fixed_empty_btn')), findsOneWidget);
  });

  testWidgets('376 debts فاضية: عنوان وسطر ومن غير إجراء', (t) async {
    await pump(t, const DebtsScreen());
    expect(find.text(tr.t('no_debts_yet')), findsOneWidget);
    expect(find.text(tr.t('no_debts_sub')), findsOneWidget);
    // القاعدة: مفيش إجراء على الحالة دي، فمفيش زرار.
    expect(
        find.descendant(
            of: find.byType(EmptyState), matching: find.byType(GestureDetector)),
        findsNothing);
  });

  testWidgets('376 sms مفيهاش رسايل: عنوان وسطر', (t) async {
    await pump(t, const BankSmsScreen());
    // الكارت تحت الطية في الهارنس، فبننزل له.
    await t.drag(find.byType(CustomScrollView).first, const Offset(0, -300));
    await settle(t);
    expect(find.text(tr.t('sms_none')), findsOneWidget);
    expect(find.text(tr.t('sms_none_sub')), findsOneWidget);
  });

  testWidgets('376 reports فاضية: إجراء تسجيل حركة ومفيش تصدير', (t) async {
    await pump(t, ReportsScreen(onGo: (_) {}));
    expect(find.text(tr.t('rep_empty')), findsOneWidget);
    expect(find.text(tr.t('rep_empty_sub')), findsOneWidget);
    expect(find.text(tr.t('add_tx')), findsOneWidget);
    expect(find.text(tr.t('export_pdf')), findsNothing,
        reason: 'التصدير لسه معروض على فترة فاضية');
  });

  testWidgets('376 home على حساب فاضي: كارت النهارده وسطر فاضي بس', (t) async {
    await pump(t, HomeScreen(onGo: (_) {}));
    // (379) الحساب الفاضي بقى سطر «لسه مسجّلتش» جوه بلوك النهارده.
    expect(find.text(tr.t('today_empty')), findsOneWidget);
    // البلوكات اللي مالهاش معنى على حساب فاضي اختفت.
    for (final k in [
      'home_debts_title',
      'wk_title',
      'up_title',
      'fc_title',
      'spent_month',
    ]) {
      expect(find.text(tr.t(k)), findsNothing, reason: '$k لسه ظاهر');
    }
    // ومفيش سطر شهر من غير دخل.
    expect(find.text(tr.t('today_month')), findsNothing);
  });
}
