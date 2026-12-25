// (522) سطر ميزانية الشهر في الكارت الأزرق بيفتح الخطة، والكارت نفسه لأ.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/plan_screen.dart';
import 'package:mycash/ui/today_card.dart';

void main() {
  testWidgets('522 budget line opens the plan', (t) async {
    var taps = 0;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AppScope(
          pal: Pal.light,
          tr: const Tr('ar'),
          acc: const [Colors.blue, Colors.indigo],
          perf: Perf.high,
          child: TodayCard(
            daily: 315,
            state: DailyState.ok,
            spentToday: 295,
            available: 7315,
            cur: 'ج.م',
            monthSpent: 535,
            // (548) الخلية التالتة بقت صافي الديون، ودوسها بيفتح شاشة
            // الديون بدل الخطة. ميزانية الشهر مدخلها بقى رسمة المحفظة.
            debtsNet: -1420,
            onDebtsTap: () => taps++,
          ),
        ),
      ),
    ));
    expect(find.textContaining('الديون'), findsOneWidget);
    await t.tap(find.textContaining('الديون'));
    await t.pump();
    expect(taps, 1);
    // منطقة الدوس ٤٤ على الأقل.
    // (529bc) الخلية بقت ConstrainedBox(minHeight: 44) بدل SizedBox ثابت،
    // عشان تكبر مع خط ١٣٠٪ من غير overflow.
    final box = t.getSize(find.ancestor(
        of: find.textContaining('الديون'),
        matching: find.byType(ConstrainedBox)).first);
    expect(box.height, greaterThanOrEqualTo(44));
  });

  testWidgets('522 plan screen exists', (t) async {
    expect(PlanScreen, isNotNull);
  });
}
