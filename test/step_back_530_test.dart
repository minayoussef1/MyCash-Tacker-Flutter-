// (530) سهم الرجوع في الشيت: مثبّت فوق السكرول، وبيستجيب للضغط حتى بعد
// ما المحتوى يتسكرول. كان جوّه الـSingleChildScrollView، فضغطته كانت
// بتتنافس مع سحب السكرول.
//   flutter test test/step_back_530_test.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/ios_select.dart';
import 'package:mycash/ui/stack_menu.dart';

void main() {
  testWidgets('530 سهم الرجوع مثبّت وبيستجيب بعد السكرول', (t) async {
    t.view.physicalSize = const Size(393, 852);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final data = AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [],
      rest: const {'tourDone': true, 'noAnim': true},
    );
    const tr = Tr('ar');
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
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Center(
              child: TextButton(
                onPressed: () => showAppSheet(
                  ctx,
                  Builder(
                    builder: (inner) => Column(children: [
                      TextButton(
                        onPressed: () => showIosSelect<int>(
                          inner,
                          title: 'اختيار',
                          items: const [
                            IosSelectItem(1, 'واحد'),
                            IosSelectItem(2, 'اثنين'),
                          ],
                        ),
                        child: const Text('اختر'),
                      ),
                      const SizedBox(height: 1400),
                    ]),
                  ),
                  startFull: true,
                  sheetTitle: 'الرجوع',
                ),
                child: const Text('افتح'),
              ),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    await t.tap(find.text('افتح'));
    await t.pumpAndSettle();
    await t.tap(find.text('اختر'));
    await t.pumpAndSettle();
    expect(find.byType(SheetStepHeader), findsOneWidget);
    final before = t.getTopLeft(find.byType(SheetStepHeader));
    // سكرول المحتوى لتحت.
    await t.drag(find.byType(Scrollable).first, const Offset(0, -260));
    await t.pumpAndSettle();
    final after = t.getTopLeft(find.byType(SheetStepHeader));
    expect(after, before);
    // السهم بيفتح الرجوع للفورم.
    await t.tap(find.byIcon(CupertinoIcons.chevron_right));
    await t.pumpAndSettle();
    expect(find.byType(SheetStepHeader), findsNothing);
    expect(find.text('اختر'), findsOneWidget);
  });
}
