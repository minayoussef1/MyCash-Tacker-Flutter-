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

  // (450) العقد اتغيّر بقرار مينا: القطرة لازم تكبّر اللي جواها وتكسر حرفه،
  // مش تصبغ الحرف بس. التكبير بقى حقيقي، والفاصل اللوني رجع خفيف.
  test('450 عدسة الفقاعة: تكبير وانكسار وفاصل لوني، من غير بلور', () {
    final st = bubbleLensStyle(20, false);
    expect(st.refractionIndex, greaterThan(1.0),
        reason: 'الانكسار هو اللي بيكسر اللي جوه الفقاعة');
    expect(st.refractionWidth, greaterThanOrEqualTo(10),
        reason: 'باند رفيع جدًا مش بيتشاف على الجهاز');
    expect(st.magnification, greaterThan(1.05),
        reason: 'الماء بيكبّر اللي وراه');
    expect(st.dispersion, greaterThan(0),
        reason: 'الفاصل اللوني هو اللي بيخلي العين تقرا ماء');
    expect(st.blur, 0,
        reason: 'اللي ورا الفقاعة زجاج مبلور أصلًا؛ بلور زيادة = لبن');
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
}
