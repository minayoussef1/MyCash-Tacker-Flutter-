// (445) انكسار الفقاعة: عدسة شادر على كبسولة الاختيار، بنفس عدسة الشريط.
//
// الشادر مش مدعوم في بيئة الاختبار (ImageFilter.isShaderFilterSupported
// بترجع false)، فالاختبار بيتأكد من حاجتين بس: إن ستايل العدسة هو انكسار مش
// تكبير وبلور، وإن الفقاعة بترجع للتعبئة المصمتة لما الشادر مش متاح —
// يعني مفيش جهاز بيتعرض لفقاعة فاضية.
//   flutter test test/dock_lens_445_test.dart
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';

Widget _dock({Pal pal = Pal.light}) => MaterialApp(
      builder: (_, child) => Directionality(
        textDirection: TextDirection.ltr,
        child: AppScope(
          pal: pal,
          acc: const [Color(0xFF306B60), Color(0xFF25574E)],
          tr: const Tr('en'),
          perf: Perf.high,
          child: child!,
        ),
      ),
      home: Scaffold(
        bottomNavigationBar: AppDock(index: 0, onTap: (_) {}),
      ),
    );

void main() {
  setUp(() {
    liquidGlass = true;
    glassShaderOk = true;
  });
  tearDown(() {
    liquidGlass = true;
    glassShaderOk = false;
  });

  // (453) العقد اتغيّر بقرار مينا: القطرة ماء فوق الأيقونات بتكسرها وهي
  // بتعدّي، مش عدسة بتكبّر تاب مختار. التكبير اتشال من المحتوى، والانكسار
  // والفاصل اللوني فضلوا.
  test('453 عدسة الفقاعة: انكسار بيكسر المحتوى من غير تكبير', () {
    final st = bubbleLensStyle(20, false);
    expect(st.refractionIndex, greaterThan(1.0),
        reason: 'الانكسار هو اللي بيكسر الأيقونات اللي تحت القطرة');
    // (455) الباند بقى 6pt: باند 12pt على كبسولة خانة واحدة كان بيقطّع
    // الحرف، لأن الشادر بيزيح لحد 70px عند الحرف.
    expect(st.refractionWidth, lessThanOrEqualTo(8),
        reason: 'باند واسع على كبسولة صغيرة بيقطّع الحرف');
    expect(st.magnification, lessThanOrEqualTo(1.05),
        reason: 'التكبير بيسحب الأيقونة مع الصباع بدل ما يكسّرها');
    // (482) قطرة ٢٣١: الفاصل اللوني صفر في الراحة و٠٫٨ وقت السحب بس،
    // والباند ٤ ساكنة و٦ مسحوبة.
    expect(st.dispersion, 0, reason: 'مفيش فاصل لوني والكبسولة ساكنة');
    expect(st.refractionWidth, 4, reason: 'باند الراحة ٤');
    final drag = bubbleLensStyle(20, false, 1);
    expect(drag.dispersion, .8, reason: 'الفاصل اللوني وقت السحب ٠٫٨');
    expect(drag.refractionWidth, 6, reason: 'باند السحب ٦');
    expect(st.blur, 0,
        reason: 'اللي ورا الفقاعة زجاج مبلور أصلًا؛ بلور زيادة = لبن');
  });

  // (453) الكبسولة خانة واحدة: مش بتتقاس على أوسع ليبل، فمش بتغطي التاب
  // اللي جنبها وهي بتعدّي.
  testWidgets('453 عرض الكبسولة خانة واحدة', (t) async {
    await t.pumpWidget(_dock());
    await t.pump();
    final slot = t.getSize(find.byKey(const ValueKey('dock-slot-0'))).width;
    final capsule =
        t.getSize(find.byKey(const ValueKey('dock-lens-body'))).width;
    expect(capsule, lessThanOrEqualTo(slot + 2),
        reason: 'الكبسولة عدّت الخانة، فبتغطي التاب اللي جنبها');
    expect(capsule, greaterThanOrEqualTo(slot - 12),
        reason: 'الكبسولة بقت أضيق من الخانة بكتير');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // (453) الصف بيفضل أربع تابات: مفيش تاب بيتشال من الصف لما القطرة تكون
  // شغالة. القطرة بتمشي فوقهم، مش بدلهم.
  testWidgets('453 الصف أربع تابات والشادر مقفول', (t) async {
    await t.pumpWidget(_dock());
    await t.pump();
    final slots = find.byWidgetPredicate((w) => '${w.runtimeType}' == '_Slot');
    expect(slots, findsNWidgets(4),
        reason: 'الصف لازم يرسم الأربعة دايمًا');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  testWidgets('445 الشادر مش متاح: الفقاعة تعبئة مصمتة، مش عدسة فاضية',
      (t) async {
    // بيئة الاختبار نفسها: isShaderFilterSupported = false.
    expect(ImageFilter.isShaderFilterSupported, isFalse);
    await t.pumpWidget(_dock());
    await t.pump();
    expect(find.byType(LiquidGlassLens), findsNothing,
        reason: 'من غير شادر مفيش عدسة، والفقاعة لازم تفضل باينة');
    final capsule =
        find.byWidgetPredicate((w) => '${w.runtimeType}' == '_DropLens');
    expect(capsule, findsOneWidget);
    expect((t.widget(capsule) as dynamic).glass, isFalse);
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // (481) الشريط مش عدسة: الكبسولة هي العدسة الوحيدة في الدوك.
  //
  // الشادر مش بيشتغل في بيئة الاختبار (isShaderFilterSupported = false)،
  // ففي الاختبار عدد العدسات ٠. الحراسة هنا على السقف: عمره ما يبقى أكتر
  // من عدسة واحدة — التانية معناها إن حرف عدسة رجع على جسم الشريط.
  testWidgets('481 عدسة واحدة على الأكثر', (t) async {
    await t.pumpWidget(_dock());
    await t.pump();
    expect(find.byType(LiquidGlassLens).evaluate().length,
        lessThanOrEqualTo(1),
        reason: 'أكتر من عدسة = حرف عدسة بيقطع جسم الشريط');
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // (481) اسم كل تاب بيتقري مرة واحدة — مفيش نسخة جوه العدسة.
  testWidgets('481 اسم التاب مرة واحدة', (t) async {
    await t.pumpWidget(_dock());
    await t.pump();
    for (final k in ['nav_home', 'nav_reports', 'nav_log', 'nav_settings']) {
      final label = const Tr('en').t(k);
      expect(find.text(label), findsOneWidget,
          reason: 'اسم «$label» مرسوم أكتر من مرة');
    }
    await t.pumpWidget(const SizedBox());
    await t.pump();
  });

  // (481) بلور الشريط درجة أخف: ٣٫٥ -> ٢٫٥. الرقم مكشوف للاختبار لأن
  // طبقة البلور نفسها مش بتتبني في بيئة من غير شادر.
  test('482 بلور الشريط ١٨ جوه العدسة', () {
    expect(barLensBlur, 18, reason: 'البلور مش ١٨');
  });
}
