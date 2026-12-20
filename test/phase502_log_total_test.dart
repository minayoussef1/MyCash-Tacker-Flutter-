import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/state/app_state.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/format.dart';
import 'package:mycash/ui/log_screen.dart';

/// (502) باند اليوم في السجل بيعرض إجمالي مصروف اليوم (موجب، رمادي) جنب عنوان
/// اليوم، مش صافي اليوم. يوم ملهوش مصروف مابيعرضش رقم.
void main() {
  const acc = Color(0xFF4F7CFF);

  AppData data() {
    final now = DateTime.now();
    String d(int back) => isoDay(now.subtract(Duration(days: back)));
    return AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: [
        Tx(id: 't1', type: 'expense', cat: 'مواصلات', amt: 125, note: 'تاكسي', date: d(0), t: 600, w: 'w1'),
        Tx(id: 't2', type: 'expense', cat: 'أكل', amt: 90, note: 'سوبر ماركت', date: d(0), t: 540, w: 'w1'),
        Tx(id: 't3', type: 'expense', cat: 'قهوة', amt: 140, note: 'كافيه', date: d(0), t: 480, w: 'w1'),
        Tx(id: 't4', type: 'income', cat: 'مرتب', amt: 500, note: 'دفعة شغل', date: d(0), t: 420, w: 'w2'),
        Tx(id: 'y1', type: 'expense', cat: 'أكل', amt: 264, note: 'مطعم', date: d(1), t: 700, w: 'w1'),
        Tx(id: 'y2', type: 'expense', cat: 'تسوق', amt: 1000, note: 'هدوم', date: d(1), t: 600, w: 'w1'),
      ],
      wallets: const [
        Wallet(id: 'w1', name: 'كاش', ico: '💵', open: 1000),
        Wallet(id: 'w2', name: 'بنك', ico: '🏦', open: 5000),
      ],
      rest: {'tourDone': true},
    );
  }

  Widget host(AppData d) => ProviderScope(
        overrides: [appProvider.overrideWith((_) => AppNotifier(d))],
        child: MaterialApp(
          locale: const Locale('ar'),
          builder: (c, w) => Directionality(
            textDirection: TextDirection.rtl,
            child: AppScope(
              pal: Pal.light,
              tr: const Tr('ar'),
              perf: Perf.high,
              acc: const [acc, acc],
              child: w!,
            ),
          ),
          home: const Material(child: LogScreen()),
        ),
      );

  testWidgets('502 باند اليوم = إجمالي المصروف مش الصافي', (t) async {
    t.view.physicalSize = const Size(1179, 2700);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(host(data()));
    await t.pump(const Duration(milliseconds: 800));
    await t.pumpAndSettle(const Duration(milliseconds: 50));

    // يومين، كل واحد له رقم على الباند.
    final totals = find.byKey(const ValueKey('day-total'));
    expect(totals, findsNWidgets(2));
    // النهارده: مصروف ٣٥٥ ودخل ٥٠٠. الباند بيقول ٣٥٥، مش الصافي ١٤٥.
    expect(find.text('355 ج.م'), findsOneWidget);
    expect(find.text('145 ج.م'), findsNothing);
    // إمبارح: ١٢٦٤ مصروف، والباند بيقوله موجب مش -١٢٦٤.
    expect(find.text('1,264 ج.م'), findsOneWidget);

    final band = t.widget<Text>(find.text('355 ج.م'));
    expect(band.style!.color, Pal.light.mut);
    expect(band.style!.fontWeight, FontWeight.w600);
  });

  testWidgets('502 يوم دخل بس مابيعرضش رقم على الباند', (t) async {
    t.view.physicalSize = const Size(1179, 2700);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    final d = data();
    final onlyIncome = AppData(
      settings: d.settings,
      tx: [
        Tx(id: 'i1', type: 'income', cat: 'مرتب', amt: 500, note: 'دفعة', date: isoDay(DateTime.now()), t: 600, w: 'w2'),
      ],
      wallets: d.wallets,
      rest: d.rest,
    );
    await t.pumpWidget(host(onlyIncome));
    await t.pump(const Duration(milliseconds: 800));
    await t.pumpAndSettle(const Duration(milliseconds: 50));

    // الباند نفسه مالوش رقم؛ «٠ ج.م» اللي في كارت الشهر حاجة تانية.
    expect(find.byKey(const ValueKey('day-total')), findsNothing);
  });
}
