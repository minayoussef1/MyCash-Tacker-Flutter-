import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/add_screen.dart';
import 'package:mycash/ui/amount_keypad.dart';

Widget _host(AppData data) => ProviderScope(
      overrides: [appProvider.overrideWith((ref) => AppNotifier(data))],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
        darkTheme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
        builder: (c, w) => Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: Pal.resolve('glass', Brightness.dark),
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(const Settings(cur: 'ج.م', lang: 'ar', done: true)),
            child: w!,
          ),
        ),
        home: Material(
          child: Builder(
            builder: (ctx) => Center(
              child: GestureDetector(
                onTap: () => openAddScreen(ctx),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [Wallet(id: 'w1', name: 'كاش', open: 1000)],
      rest: const {},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
  });

  testWidgets('a typed entry is not thrown away by a stray tap', (tester) async {
    tester.view.physicalSize = const Size(393, 850);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(_host(_data()));
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    // (324) المبلغ بقى صف بيتفتح للكتابة: دوس عليه الأول
    // (530) الشيت بيفتح على نص الشاشة، والمبلغ بيفتح كيبورد التطبيق
    // (مش كيبورد الجهاز)، فالسكرول مطلوب قبل الدوس.
    await tester.ensureVisible(find.byKey(const ValueKey('add-amount-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-amount-row')), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(AmountKeypad), findsOneWidget);
    for (final k in ['2', '5', '0']) {
      await tester.tap(find.text(k).last);
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.tap(find.text('تمام'));
    await tester.pumpAndSettle();
    expect(find.byType(AmountKeypad), findsNothing);

    // لمسة على الحاجز فوق الشيت
    await tester.tapAt(const Offset(200, 8));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('تسيب العملية دي؟'), findsOneWidget,
        reason: 'the sheet must ask before dropping a typed amount');

    // كمّل: الشيت بيفضل مفتوح والمبلغ زي ما هو
    await tester.tap(find.text('كمّل'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('تسيب العملية دي؟'), findsNothing);
    expect(find.byType(AddScreen), findsOneWidget);

    // سيبها: الشيت بيقفل
    await tester.tapAt(const Offset(200, 8));
    // (414) مدة الشيت بقت 420ms، فالاختبار بيستنى الحركة تخلص بدل ما
    // يفترض رقم. القاعدة: الشرط، مش البكسل ولا المدة.
    await tester.pumpAndSettle();
    await tester.tap(find.text('سيبها'));
    await tester.pumpAndSettle();
    expect(find.byType(AddScreen), findsNothing);
  });

  testWidgets('an untouched sheet still closes on a tap', (tester) async {
    tester.view.physicalSize = const Size(393, 850);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(_host(_data()));
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AddScreen), findsOneWidget);

    await tester.tapAt(const Offset(200, 8));
    await tester.pumpAndSettle();
    expect(find.text('تسيب العملية دي؟'), findsNothing);
    expect(find.byType(AddScreen), findsNothing);
  });
}
