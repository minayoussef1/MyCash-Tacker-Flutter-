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

/// الشريط نفسه (_BarShell) — الكلاس خاص، فبنطلعه بالنوع.
Finder get _bar => find.byWidgetPredicate((w) => '${w.runtimeType}' == '_BarShell');

/// كبسولة القطرة. موجودة في الحالتين: عدسة زجاج فوق التابات لما الزجاج شغال،
/// وتعبئة مسطّحة تحتهم لما يتقفل. الفرق هو `glass` جواها.
Finder get _capsule =>
    find.byWidgetPredicate((w) => '${w.runtimeType}' == '_DropLens');

/// (487) فقاعة ٢٣١ — اللي بترجع مكان الكبسولة لما الزجاج يتقفل.
Finder get _bubble =>
    find.byWidgetPredicate((w) => '${w.runtimeType}' == '_Bubble');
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

  // (406) قرار مينا: الزرار + اتشال والشريط واخد العرض كله. النيّة اللي
  // فضلت من الاختبارين دول هي ترتيب التابات وانعكاسه في العربي.
  testWidgets('338 in Arabic the tab order is mirrored and the bar is full width',
      (tester) async {
    await tester.pumpWidget(_dock(lang: 'ar', dir: TextDirection.rtl));
    await tester.pumpAndSettle();
    final bar = tester.getRect(_bar);
    final dock = tester.getRect(find.byType(AppDock));
    final home = tester.getRect(find.text('الرئيسية'));
    final settings = tester.getRect(find.text('الإعدادات'));
    expect(home.center.dx, greaterThan(settings.center.dx));
    expect(find.bySemanticsLabel('إضافة عملية'), findsNothing);
    expect(bar.width, greaterThan(dock.width * 0.9));
  });

  // (406) الزرار + اتشال، فالنيّة اللي فضلت هي إن التابات بتبلّغ عن الدوس.
  testWidgets('338 the tabs still report their taps', (tester) async {
    var tapped = -1;
    await tester.pumpWidget(_dock(onTap: (i) => tapped = i));
    await tester.pumpAndSettle();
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

  // (487) ٢٣١ مالهاش كبسولة تعبئة مسطّحة: من غير شادر بترجع الفقاعة
  // المطليّة (_Bubble) ومفيش _DropLens خالص.
  testWidgets('338 without the shader the bar still lays out every tab',
      (tester) async {
    glassShaderOk = false;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    expect(_bar, findsOneWidget);
    for (final label in ['Home', 'Reports', 'Log', 'Settings']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(_bubble, findsOneWidget);
    expect(_capsule, findsNothing);
  });

  testWidgets('338 the drop lens is there when the glass is on',
      (tester) async {
    glassShaderOk = true;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    if (!ImageFilter.isShaderFilterSupported) {
      // بيئة الاختبار من غير شادر: ٢٣١ بترجع للفقاعة، والعدسة الحقيقية
      // بتتشال على الجهاز بس.
      expect(_bubble, findsOneWidget);
      expect(_capsule, findsNothing);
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
    expect(_capsule, findsNothing);
    expect(_bubble, findsOneWidget);
    expect(_bar, findsOneWidget);
  });
}
