// (531) الدوك الجديد (ستيل dock_va اللي مينا اختاره): كبسولة عايمة، سطح صلب
// من غير زجاج، ٤ تابات، الاسم على المختار بس، والكبسولة بتزحف بسبرينج.
//
// الاختبارات دي حلت محل اختبارات نسخة ٣٣٨ (قطرة زجاج + فقاعة + زرار +)،
// والنيّات زي ما هي: عدد التابات، مفيش ديون، مفيش زرار +، الدوس والسحب
// بيبلّغوا بالتاب الصح — وزوّدنا حراسة غلطة الموك: عرض الكبسولة ما بيصغرش
// في نص الحركة.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';

Widget _dock({
  int index = 0,
  String lang = 'en',
  ValueChanged<int>? onTap,
  Pal pal = Pal.light,
  TextDirection dir = TextDirection.ltr,
}) =>
    MaterialApp(
      builder: (_, child) => Directionality(
        textDirection: dir,
        child: AppScope(
          pal: pal,
          acc: const [Color(0xFF306B60), Color(0xFF25574E)],
          tr: Tr(lang),
          perf: Perf.high,
          child: child!,
        ),
      ),
      home: Scaffold(
        bottomNavigationBar: AppDock(index: index, onTap: onTap ?? (_) {}),
      ),
    );

Finder get _bar => find.byKey(const ValueKey('dock-bar'));
Finder get _capsule => find.byKey(const ValueKey('dock-capsule'));
Finder get _label => find.byKey(const ValueKey('dock-label'));

void main() {
  testWidgets('531 الاسم على التاب المختار بس', (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    expect(_label, findsOneWidget);
    expect(tester.widget<Text>(_label).data, 'Home');
    // التلاتة التانية مالهاش اسم مرسوم، بس ليها ليبل للسكرين ريدر.
    expect(find.text('Reports'), findsNothing);
    expect(find.text('Log'), findsNothing);
    expect(find.text('Settings'), findsNothing);
    expect(find.bySemanticsLabel('Reports'), findsOneWidget);
    expect(find.bySemanticsLabel('Log'), findsOneWidget);
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);
    expect(find.text('Debts'), findsNothing);
    expect(find.bySemanticsLabel('Debts'), findsNothing);
  });

  testWidgets('531 الاسم بيتغيّر مع التاب اللي بيتختار', (tester) async {
    await tester.pumpWidget(_dock(index: 2));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(_label).data, 'Log');
  });

  testWidgets('531 الدوس على تاب بيبلّغ بالرقم الصح', (tester) async {
    var tapped = -1;
    await tester.pumpWidget(_dock(onTap: (i) => tapped = i));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Log'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tapped, 2);
  });

  testWidgets('531 الدوس على التاب المختار ما بيبلّغش تاني', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_dock(onTap: (_) => taps++));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Home'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(taps, 0);
  });

  // (566) القاعدة اتغيرت مع الضغطة المطولة: الضغطة القصيرة مبقاش فيها زقّ
  // فوري للكبسولة، فالتفعيل بقى على التاب اللي تحت الصباع لحظة السيب — زي أي
  // ضغطة عادية على تاب. حالة «مفيش تفعيل» بقت محصورة في المطولة اللي بتتساب
  // مكانها (متغطية في dock_drag_566_test).
  testWidgets('566 ضغطة قصيرة مع سحب: التفعيل على تاب السيب',
      (tester) async {
    var tapped = -1;
    await tester.pumpWidget(_dock(onTap: (i) => tapped = i));
    await tester.pumpAndSettle();
    final bar = tester.getRect(_bar);
    final g = await tester.startGesture(
        Offset(bar.left + bar.width * .12, bar.center.dy));
    await tester.pump(const Duration(milliseconds: 120));
    // حركة أكبر من الـslop قبل الـ٣٥٠ms: بتلغي المطولة، فتبقى ضغطة عادية.
    for (var i = 0; i < 12; i++) {
      await g.moveBy(const Offset(24, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 700));
    expect(tapped, 1, reason: 'التفعيل على التاب اللي تحت الصباع عند السيب');
  });

  testWidgets('531 عرض الكبسولة ثابت في نص الحركة — مش بيبقى دايرة',
      (tester) async {
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    final atRest = tester.getRect(_capsule).width;
    final barAtRest = tester.getRect(_bar).width;

    await tester.tap(find.bySemanticsLabel('Log'));
    await tester.pump(); // بداية الحركة
    var minW = double.infinity;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      final w = tester.getRect(_capsule).width;
      if (w < minW) minW = w;
      expect(tester.getRect(_bar).width, closeTo(barAtRest, .01),
          reason: 'عرض البار ما بيتغيّرش أثناء الحركة');
    }
    await tester.pump(const Duration(milliseconds: 400));
    final atEnd = tester.getRect(_capsule).width;
    expect(minW, greaterThanOrEqualTo(atEnd - .5),
        reason: 'عرض الكبسولة عمره ما ينزل تحت العرض النهائي');
    expect(atEnd, closeTo(atRest, .01),
        reason: 'كل التابات ليها نفس العرض النهائي (flex 1.85)');
  });

  // (531) الدوك بقى مربوط بمفتاح البلور: مقفول = مفيش فلتر خالص،
  // مفتوح = فلتر واحد بس. الشادر لسه مش موصول في أي حالة.
  testWidgets('531 الزجاج مربوط بمفتاح البلور', (tester) async {
    addTearDown(() {
      blurScale = 1.0;
      liquidGlass = true;
    });
    blurScale = 0;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(ShaderMask), findsNothing);

    blurScale = 1;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();
    // (565) العدسة محتاجة شادر الفلتر، وده مش متاح في بيئة الاختبار، فالشريط
    // بيرجع مصمت — مش ٤٠٪ ومش فلتر.
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(ShaderMask), findsNothing);
    expect(
        tester
            .widgetList<ColoredBox>(find.descendant(
                of: _bar, matching: find.byType(ColoredBox)))
            .where((c) => c.color == const Color(0xDBFFFFFF))
            .length,
        1,
        reason: 'مصمت ٨٦٪');
  });

  testWidgets('531 الدارك: الشريط سطح غامق والكبسولة بنفس الأكسنت',
      (tester) async {
    addTearDown(() => blurScale = 1.0);
    blurScale = 0;
    await tester.pumpWidget(_dock(pal: Pal.dark));
    await tester.pumpAndSettle();
    // (565) السطح الغامق رجع مصمت 0xEB2C2C2E زي قرار مينا الأخير.
    expect(
        tester
            .widgetList<ColoredBox>(find.descendant(
                of: _bar, matching: find.byType(ColoredBox)))
            .where((c) => c.color == const Color(0xEB2C2C2E))
            .length,
        1);
    final cap = tester.widget<Container>(_capsule).decoration as BoxDecoration;
    expect(cap.color, const Color(0xFF306B60));
    expect(tester.widget<Text>(_label).style!.color, Colors.white);
  });
}
