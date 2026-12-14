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
  VoidCallback? onFab,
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
          onFab: onFab ?? () {},
        ),
      ),
    );

/// الشريط والكبسولة كلاسين خاصين، فبنطلعهم بالنوع.
Finder get _bar =>
    find.byWidgetPredicate((w) => '${w.runtimeType}' == '_BarShell');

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
      expect(find.text(label), findsOneWidget, reason: '$label is a tab');
    }
    expect(find.text('Debts'), findsNothing);
    expect(find.bySemanticsLabel('Debts'), findsNothing);
  });

  testWidgets('339 the tabs run in one unbroken row', (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    final home = tester.getRect(find.text('Home'));
    final reports = tester.getRect(find.text('Reports'));
    final log = tester.getRect(find.text('Log'));
    final settings = tester.getRect(find.text('Settings'));
    // LTR: home, reports, log, settings — مفيش حاجة بتقعد بينهم
    expect(home.center.dx, lessThan(reports.center.dx));
    expect(reports.center.dx, lessThan(log.center.dx));
    expect(log.center.dx, lessThan(settings.center.dx));
    // ونفس الخط الرأسي
    expect(reports.center.dy, closeTo(home.center.dy, .5));
    expect(settings.center.dy, closeTo(home.center.dy, .5));
  });

  testWidgets('339 in Arabic the same order mirrors', (tester) async {
    await tester.pumpWidget(_dock(lang: 'ar', dir: TextDirection.rtl));
    await tester.pumpAndSettle();
    final home = tester.getRect(find.text('الرئيسية'));
    final reports = tester.getRect(find.text('التقارير'));
    final log = tester.getRect(find.text('السجل'));
    final settings = tester.getRect(find.text('الإعدادات'));
    expect(home.center.dx, greaterThan(reports.center.dx));
    expect(reports.center.dx, greaterThan(log.center.dx));
    expect(log.center.dx, greaterThan(settings.center.dx));
  });

  testWidgets('339 the plus is its own circle outside the bar in the margin',
      (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    final bar = tester.getRect(_bar);
    final add = tester.getRect(find.bySemanticsLabel('Add transaction'));
    // بره الشريط، على طرفه، وفي نفس ارتفاعه
    expect(add.left, greaterThan(bar.right - 1));
    expect(add.center.dy, closeTo(bar.center.dy, .5));
    expect(add.width, closeTo(58, .5));
    expect(add.height, closeTo(58, .5));
  });

  testWidgets('339 the plus is not one of the tabs and has no label of its own',
      (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    // مالوش اسم مكتوب تحته زي 335
    expect(find.text('Add'), findsNothing);
    // ومش جوه الشريط، فمش بياخد خانة من الأربعة
    final bar = tester.getRect(_bar);
    final add = tester.getRect(find.bySemanticsLabel('Add transaction'));
    expect(bar.contains(add.center), isFalse);
  });

  testWidgets('339 tapping the plus still opens the add chooser',
      (tester) async {
    var adds = 0;
    await tester.pumpWidget(_dock(onFab: () => adds++));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    expect(adds, 1);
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
