// (530) منتقي الفئة خطوة جوّه شيت الإضافة: رأس واحد بس («الفئة» + سهم
// الرجوع)، والسهم بيرجّع الفورم، والاختيار بيرجّع الفورم بالقيمة الجديدة.
//   flutter test test/cat_step_530_test.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/add_screen.dart';
import 'package:mycash/ui/cat_picker.dart';
import 'package:mycash/ui/home_screen.dart';
import 'package:mycash/ui/stack_menu.dart';

void main() {
  const tr = Tr('ar');

  Future<void> open(WidgetTester t) async {
    const dpr = 3.0;
    t.view.physicalSize = const Size(393, 852) * dpr;
    t.view.devicePixelRatio = dpr;
    t.view.viewPadding = const FakeViewPadding(top: 47 * dpr, bottom: 34 * dpr);
    t.view.padding = t.view.viewPadding;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    final data = AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
      rest: const {'tourDone': true, 'noAnim': true},
    );
    await t.pumpWidget(ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(data))],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: true),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.light,
            tr: tr,
            perf: Perf.high,
            acc: accentPair(data.settings),
            child: w!,
          ),
        ),
        home: Scaffold(body: SafeArea(bottom: false, child: HomeScreen(onGo: (_) {}))),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpAndSettle();
    openAddScreen(t.element(find.byType(HomeScreen)));
    await t.pumpAndSettle();
  }

  testWidgets('530 الفئة خطوة: عنوان واحد وسهم رجوع', (t) async {
    await open(t);
    await t.tap(find.text(tr.t('category')).first);
    await t.pumpAndSettle();
    // الرأس من الشيت: عنوان «الفئة» مرة واحدة، والمنتقي مش بيرسم عنوان.
    expect(find.byType(SheetStepHeader), findsOneWidget);
    expect(find.text(tr.t('category')), findsOneWidget);
    expect(find.byType(IosPickerSheet), findsOneWidget);
    // السهم بيرجّع الفورم.
    await t.tap(find.byIcon(CupertinoIcons.chevron_right));
    await t.pumpAndSettle();
    expect(find.byType(SheetStepHeader), findsNothing);
    expect(find.byType(IosPickerSheet), findsNothing);
    expect(find.byKey(const ValueKey('add-amount-row')), findsOneWidget);
  });

  testWidgets('530 الفئة خطوة: الاختيار بيرجّع الفورم بالقيمة', (t) async {
    await open(t);
    await t.tap(find.text(tr.t('category')).first);
    await t.pumpAndSettle();
    await t.tap(find.text('فواتير').first);
    await t.pumpAndSettle();
    expect(find.byType(SheetStepHeader), findsNothing);
    expect(find.byType(AddScreen), findsOneWidget);
    // الصف بقى بيعرض «فواتير» بعد الرجوع.
    expect(find.text('فواتير'), findsWidgets);
  });
}
