import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';

/// (339) الدوك: شكل 217 (أربع تابات وأسماء تحتها، وكبسولة اختيار حوالين
/// الأيقونة والاسم، و+ دايرة لوحدها بره الشريط في الهامش) + قطرة 234.
///
/// الملف ده كان بيحرس دوك 335: خمس خانات، + في النص بين تابين، واسم تحت
/// الدايرة. الشكل ده اتشال بقرار من مينا، فالملف اتحدّث ومش اتشال: النيّات
/// اللي لسه صح (عدد التبويبات، مفيش ديون، الترتيب والانعكاس في العربي،
/// والحالة بتفضل مع تغيير التاب) زي ما هي، واللي بقى غلط اتكتب من جديد
/// (مكان + ومقاسه، ومفيش اسم ليه).
Widget _dock({
  int index = 0,
  String lang = 'en',
  ValueChanged<int>? onTap,
  Pal pal = Pal.light,
  TextDirection dir = TextDirection.ltr,
  Perf perf = Perf.high,
}) =>
    MaterialApp(
      builder: (_, child) => Directionality(
        textDirection: dir,
        child: AppScope(
          pal: pal,
          acc: const [Color(0xFF306B60), Color(0xFF25574E)],
          tr: Tr(lang),
          perf: perf,
          child: child!,
        ),
      ),
      home: Scaffold(
        bottomNavigationBar: AppDock(
          index: index,
          onTap: onTap ?? (_) {},
        ),
      ),
    );

/// الشريط والكبسولة بقوا بمفاتيح.
Finder get _bar => find.byKey(const ValueKey('dock-bar'));

void main() {
  setUp(() {
    liquidGlass = true;
    glassShaderOk = false;
  });
  tearDown(() {
    liquidGlass = true;
    glassShaderOk = false;
  });

  testWidgets('339 the dock has four tabs and no Debts tab', (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    for (final label in ['Home', 'Reports', 'Log', 'Settings']) {
      expect(find.bySemanticsLabel(label), findsOneWidget,
          reason: '$label is a tab');
    }
    expect(find.text('Debts'), findsNothing);
    expect(find.bySemanticsLabel('Debts'), findsNothing);
  });

  testWidgets('339 the tabs run in one unbroken row', (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    final home = tester.getRect(find.bySemanticsLabel('Home'));
    final reports = tester.getRect(find.bySemanticsLabel('Reports'));
    final log = tester.getRect(find.bySemanticsLabel('Log'));
    final settings = tester.getRect(find.bySemanticsLabel('Settings'));
    // LTR: home, reports, log, settings — مفيش حاجة بتقعد بينهم
    expect(home.center.dx, lessThan(reports.center.dx));
    expect(reports.center.dx, lessThan(log.center.dx));
    expect(log.center.dx, lessThan(settings.center.dx));
    // (531) ونفس الخط الرأسي. المختار بيتكبّر ١٫٠٥ في مكانه، فمركزه
    // بيختلف بأقل من بكسل.
    expect(log.center.dy, closeTo(reports.center.dy, .5));
    expect(settings.center.dy, closeTo(reports.center.dy, .5));
    expect(home.center.dy, closeTo(reports.center.dy, .5));
  });

  testWidgets('339 in Arabic the same order mirrors', (tester) async {
    await tester.pumpWidget(_dock(lang: 'ar', dir: TextDirection.rtl));
    await tester.pumpAndSettle();
    final home = tester.getRect(find.bySemanticsLabel('الرئيسية'));
    final reports = tester.getRect(find.bySemanticsLabel('التقارير'));
    final log = tester.getRect(find.bySemanticsLabel('السجل'));
    final settings = tester.getRect(find.bySemanticsLabel(const Tr('ar').t('nav_settings')));
    expect(home.center.dx, greaterThan(reports.center.dx));
    expect(reports.center.dx, greaterThan(log.center.dx));
    expect(log.center.dx, greaterThan(settings.center.dx));
  });

  // (406) قرار مينا: مفيش زرار + في الدوك. الكومبوزر هو الباب، والزرار كان
  // باب تالت لنفس الاوضة. الاختبارات دي كانت بتحرس مكان الزرار ومقاسه؛
  // بقت بتحرس الغياب: مفيش زرار، والشريط واخد العرض كله.
  testWidgets('406 the plus is gone from the dock', (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Add transaction'), findsNothing);
    expect(find.bySemanticsLabel('add_tx'), findsNothing);
  });

  testWidgets('406 the bar takes the whole width now', (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    final bar = tester.getRect(_bar);
    final dock = tester.getRect(find.byType(AppDock));
    // (531) البار عايم: ١٦ من كل جنب.
    expect(bar.width, closeTo(dock.width - 32, .5));
    expect(bar.right, lessThanOrEqualTo(dock.right));
  });

  testWidgets('339 the selection follows the index it is given',
      (tester) async {
    bool selected(String label) => tester
        .getSemantics(find.bySemanticsLabel(label))
        // ignore: deprecated_member_use
        .hasFlag(SemanticsFlag.isSelected);

    await tester.pumpWidget(_dock(index: 0));
    await tester.pumpAndSettle();
    expect(selected('Home'), isTrue);
    expect(selected('Log'), isFalse);

    // نفس الودجت بمؤشر تاني: الحالة بتتحرك معاه
    await tester.pumpWidget(_dock(index: 2));
    await tester.pumpAndSettle();
    expect(selected('Log'), isTrue);
    expect(selected('Home'), isFalse);
  });
}
