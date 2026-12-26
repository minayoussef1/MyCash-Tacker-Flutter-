// (531) أرقام موك مينا بالحرف، متقاسّة على الشاشة مش مكتوبة بالإيد:
//  - عايم: ١٦ من كل جنب، ارتفاع ٥٨، نصف قطر كامل.
//  - حشو داخلي ٦ → الكبسولة ٤٦ من فوق ومن تحت.
//  - سطح أبيض ٨٦٪ + حافة داخلية + ظلين. مفيش زجاج.
//  - ٤ تابات متساوية، والكبسولة هي اللي بتاخد عرض الاسم (531aw).
// حلّت محل اختبارات ٢٣١/٤٨٧ (هندسة الزجاج ٦٤/٢٨ وعدسة الانكسار) اللي اتشالت
// مع الدوك القديم.
import 'package:flutter/material.dart';
import 'package:mycash/core/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';

Widget _dock({String lang = 'en', TextDirection dir = TextDirection.ltr}) =>
    MaterialApp(
      builder: (_, child) => Directionality(
        textDirection: dir,
        child: AppScope(
          pal: Pal.light,
          acc: const [Color(0xFF306B60), Color(0xFF25574E)],
          tr: Tr(lang),
          perf: Perf.high,
          child: child!,
        ),
      ),
      home: Scaffold(
        bottomNavigationBar: AppDock(index: 0, onTap: (_) {}),
      ),
    );

Finder get _bar => find.byKey(const ValueKey('dock-bar'));
Finder get _capsule => find.byKey(const ValueKey('dock-capsule'));

void main() {
  testWidgets('531 البار ٥٨ وعايم ١٦ من كل جنب', (t) async {
    await t.pumpWidget(_dock());
    await t.pumpAndSettle();
    final bar = t.getRect(_bar);
    final dock = t.getRect(find.byType(AppDock));
    expect(bar.height, 58);
    expect(bar.left - dock.left, 16);
    expect(dock.right - bar.right, 16);
  });

  testWidgets('531 الكبسولة ٥ جوه البار (ارتفاعها ٤٨)', (t) async {
    await t.pumpWidget(_dock());
    await t.pumpAndSettle();
    final bar = t.getRect(_bar);
    final cap = t.getRect(_capsule);
    // (488) الكبسولة بقت متساوية الحشو على الأربع جهات (٨) بدل ٦ فوق/تحت
    // و١٥ يمين — طلب مينا: «خليها متساوية على الأربع جهات».
    expect(cap.height, 58 - 8 * 2);
    expect(cap.top - bar.top, closeTo(8, .6));
    expect(bar.bottom - cap.bottom, closeTo(8, .6));
  });

  testWidgets('531aw التابات متساوية والكبسولة بعرض الاسم', (t) async {
    await t.pumpWidget(_dock());
    await t.pumpAndSettle();
    final cap = t.getRect(_capsule).width;
    final bar = t.getRect(_bar).width;
    // ٤ تابات متساوية: وحدة = (العرض - حشو 12) / 4، والكبسولة جواها.
    final unit = (bar - 12) / 4;
    // الكبسولة بعرض محتواها (أيقونة ٢٧٫٣٣ + ٦ + اسم ٤١ + ١٨) وبس.
    expect(cap, lessThanOrEqualTo(unit + .5));
    expect(cap, closeTo(92.33, .6));
  });

  // (531) السطح الصلب بقى هو حالة البلور المقفول بس. الظلين على الشريط
  // في الحالتين، والحافة الشعرة واللون ٨٦٪ في الصلب بس.
  // (497) البلور المقفول بقى يشيل التمويه بس: السطح زجاج ٤٠٪ مش ٨٦٪
  // مصمت — الشريط المصمت كان بيقطع المحتوى اللي وراه على حرفه.
  testWidgets('565 البلور مقفول: سطح مصمت بحافة مدوّرة وظل واحد', (t) async {
    addTearDown(() {
      blurScale = 1.0;
      liquidGlass = true;
    });
    blurScale = 0;
    await t.pumpWidget(_dock());
    await t.pumpAndSettle();
    final deco = t.widget<Container>(_bar).decoration as BoxDecoration;
    // (488) حافة البار بقت Rd.xxl بدل الكبسولة الكاملة — نفس قرار الشكل
    // اللي اتطبّق على الكروت، والظل بقى بلا إزاحة.
    expect(deco.borderRadius, BorderRadius.circular(Rd.xxl));
    // (535) ظل واحد بدل اتنين: طبقة blur تانية على شريط بيتحرك كل فريم
    // مش بتفرق بالعين، والـsaveLayer بتاعتها بتتحسب مع كل فريم.
    expect(deco.boxShadow, hasLength(1), reason: 'ظل واحد للشريط');
    // (565) قرار مينا: مع قفل البلور الشريط مصمت ٨٦٪ — الزجاج ٤٠٪ اللي كان
    // بين الشفاف والمصمت اتشال.
    expect(
        t
            .widgetList<ColoredBox>(find.descendant(
                of: _bar, matching: find.byType(ColoredBox)))
            .where((c) => c.color == const Color(0xDBFFFFFF))
            .length,
        1,
        reason: 'سطح أبيض ٨٦٪ مصمت');
    expect(find.byType(BackdropFilter), findsNothing);
    // (565) الحرف الشعرة بقى جزء من العدسة بس؛ السطح المصمت مالوش حرف
    // داخلي (زي ٥٦٢ لما الزجاج كان مقفول).
    expect(
        find.descendant(
            of: _bar,
            matching: find.byWidgetPredicate((w) =>
                w is DecoratedBox &&
                (w.decoration as BoxDecoration).border != null)),
        findsNothing,
        reason: 'الحرف مع العدسة بس');
  });

  testWidgets('531 مساحة الدوك تحت الشاشة محسوبة من نفس الأرقام', (t) async {
    // 34 إنست + 8 + 66 + 10 + 16
    expect(dockClearance(34), 126);
    // من غير إنست: 24 + 66 + 10 + 16
    expect(dockClearance(0), 108);
  });

  testWidgets('531 في العربي التابات من اليمين: الرئيسية، التقارير، السجل، الضبط',
      (t) async {
    await t.pumpWidget(_dock(lang: 'ar', dir: TextDirection.rtl));
    await t.pumpAndSettle();
    final home = t.getRect(find.bySemanticsLabel('الرئيسية'));
    final rep = t.getRect(find.bySemanticsLabel('التقارير'));
    final log = t.getRect(find.bySemanticsLabel('السجل'));
    final set = t.getRect(find.bySemanticsLabel(const Tr('ar').t('nav_settings')));
    expect(home.center.dx, greaterThan(rep.center.dx));
    expect(rep.center.dx, greaterThan(log.center.dx));
    expect(log.center.dx, greaterThan(set.center.dx));
  });
}
