import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';

/// (338) الدوك رجع نسخة 331: أربع تبويبات، و+ دايرة لوحدها على طرف الشريط،
/// وقطرة زجاج بتتبع الصباع وتكسر الأيقونات اللي جواها.
///
/// الاختبارات دي حلت محل dock_335_test.dart: التصميم اللي كان بيحرسه (خمس
/// خانات و+ في النص) اتشال بقرار من مينا، والنيّات زي ما هي: عدد التبويبات،
/// مفيش ديون، الترتيب والانعكاس في العربي، مكان +، والسحب بين التبويبات.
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

/// الشريط نفسه (_BarShell) — الكلاس خاص، فبنطلعه بالنوع.
Finder get _bar => find.byWidgetPredicate((w) => '${w.runtimeType}' == '_BarShell');

/// كبسولة القطرة. موجودة في الحالتين: عدسة زجاج فوق التابات لما الزجاج شغال،
/// وتعبئة مسطّحة تحتهم لما يتقفل. الفرق هو `glass` جواها.
Finder get _capsule =>
    find.byWidgetPredicate((w) => '${w.runtimeType}' == '_DropLens');
bool _isGlass(Widget w) => (w as dynamic).glass == true;

void main() {
  setUp(() {
    liquidGlass = true;
    glassShaderOk = false;
  });
  tearDown(() {
    liquidGlass = true;
    glassShaderOk = false;
  });

  testWidgets('338 the dock has four tabs and no Debts tab', (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    for (final label in ['Home', 'Reports', 'Log', 'Settings']) {
      expect(find.text(label), findsOneWidget, reason: '$label is a tab');
    }
    expect(find.text('Debts'), findsNothing);
    expect(find.bySemanticsLabel('Debts'), findsNothing);
    // زر + مالوش اسم تحت الدايرة في النسخة دي
    expect(find.text('Add'), findsNothing);
  });

  testWidgets('338 the plus is its own circle at the end of the bar',
      (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    final bar = tester.getRect(_bar);
    final add = tester.getRect(find.bySemanticsLabel('Add transaction'));
    // LTR: الدايرة على يمين الشريط، وبره الشريط نفسه (الفراغ بينهم 10)
    expect(add.left, greaterThan(bar.right - 1));
    expect(add.width, closeTo(58, .5));
    expect(add.height, closeTo(58, .5));
    // ومتمركزة عموديًا على الشريط
    expect(add.center.dy, closeTo(bar.center.dy, .5));
  });

  testWidgets('338 in Arabic the plus moves to the other end',
      (tester) async {
    await tester.pumpWidget(_dock(lang: 'ar', dir: TextDirection.rtl));
    await tester.pumpAndSettle();
    final bar = tester.getRect(_bar);
    final add = tester.getRect(find.bySemanticsLabel('إضافة عملية'));
    final home = tester.getRect(find.text('الرئيسية'));
    final settings = tester.getRect(find.text('الإعدادات'));
    expect(add.right, lessThan(bar.left + 1));
    expect(home.center.dx, greaterThan(settings.center.dx));
  });

  testWidgets('338 the plus and the tabs still report their taps',
      (tester) async {
    var adds = 0;
    var tapped = -1;
    await tester.pumpWidget(_dock(onTap: (i) => tapped = i, onFab: () => adds++));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    expect(adds, 1);
    await tester.tap(find.text('Log'));
    expect(tapped, 2);
  });

  testWidgets('338 dragging across the bar picks the tab under the finger',
      (tester) async {
    var tapped = -1;
    await tester.pumpWidget(_dock(onTap: (i) => tapped = i));
    await tester.pumpAndSettle();
    final bar = tester.getRect(_bar);
    final g = await tester.startGesture(Offset(bar.right - 20, bar.center.dy));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 700));
    expect(tapped, isNot(-1), reason: 'السحب لازم يختار تاب');
  });

  testWidgets('338 without the shader the bar still lays out every tab',
      (tester) async {
    // الشادر مش متاح: الدوك لازم يرجع لشريط عادي بدل ما يقع
    glassShaderOk = false;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    expect(_bar, findsOneWidget);
    for (final label in ['Home', 'Reports', 'Log', 'Settings']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(_capsule, findsOneWidget);
    expect(_isGlass(tester.widget(_capsule)), isFalse);
  });

  testWidgets('338 the drop lens is there when the glass is on',
      (tester) async {
    glassShaderOk = true;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    if (!ImageFilter.isShaderFilterSupported) {
      // بيئة الاختبار من غير شادر: الكبسولة بترجع تعبئة مسطّحة، والزجاج
      // الحقيقي بيتشاف على الجهاز بس
      expect(_isGlass(tester.widget(_capsule)), isFalse);
      return;
    }
    expect(_isGlass(tester.widget(_capsule)), isTrue);
  });

  testWidgets('338 the glass switch removes the drop and the refraction',
      (tester) async {
    glassShaderOk = true;
    liquidGlass = false;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    expect(_isGlass(tester.widget(_capsule)), isFalse);
    expect(_bar, findsOneWidget);
  });
}
