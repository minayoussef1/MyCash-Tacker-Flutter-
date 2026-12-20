// (493) قايمة آبل: ملزوقة في الزرار اللي فتحتها، ومن غير تعتيم للخلفية.
//
// المصدر: HIG «Menus» — «Prefer displaying a menu near the content it
// controls.»؛ WWDC20 «iOS Pickers, Menus, and Actions» — «the menu appears
// right next to where you tapped» و«it doesn't dim the background».
//
// التِست بيحرس القاعدة مش البكسل: القايمة تحت الزرار وبهامش ٨، وحرفها
// متحاذي مع حرف الزرار، والحاجز شفاف.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/kit.dart';
import 'package:mycash/ui/reports_screen.dart';

AppData _data() => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', startDay: 1, done: true),
      tx: const [],
      wallets: const [],
      rest: const {'tourDone': true},
    );

void main() {
  testWidgets('493 قايمة الفلاتر ملزوقة في زرارها ومن غير تعتيم', (t) async {
    final d = _data();
    await t.pumpWidget(ProviderScope(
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
            child: w!,
          ),
        ),
        home: Scaffold(body: ReportsScreen(onGo: (_) {})),
      ),
    ));
    await t.pumpAndSettle();

    await t.tap(find.byIcon(CupertinoIcons.slider_horizontal_3));
    await t.pumpAndSettle();

    expect(find.byKey(const ValueKey('app-menu-body')), findsOneWidget);
    final menu = t.getRect(find.byKey(const ValueKey('app-menu-body')));
    // الزرار نفسه (٤٤ مش الأيقونة اللي جواه): القايمة بتتلزق في حده.
    final btn = t.getRect(find
        .ancestor(
            of: find.byIcon(CupertinoIcons.slider_horizontal_3),
            matching: find.byType(RoundBtn))
        .first);

    // ١) تحت الزرار وبهامش ٨
    expect(menu.top, closeTo(btn.bottom + 8, 1.5));
    // ٢) حرفها متحاذي مع حرف الزرار (مش في نص الشاشة)
    expect(menu.left <= btn.left + 1.5, isTrue);
    expect(menu.right >= btn.right - 1.5, isTrue);
    // ٣) جوه حدود الشاشة بهامش ٨
    expect(menu.left, greaterThanOrEqualTo(7.5));
    expect(menu.right, lessThanOrEqualTo(393 - 7.5));

    // ٤) مفيش تعتيم: الحاجز شفاف
    final barriers = t.widgetList<ModalBarrier>(find.byType(ModalBarrier));
    expect(barriers, isNotEmpty);
    for (final b in barriers) {
      final c = b.color;
      expect(c == null || c.a == 0, isTrue,
          reason: 'القايمة مش بتعتّم اللي وراها');
    }
  });
}
