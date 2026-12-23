// (531) مفتاح البلور لازم يفرق فعلاً في الدوك:
// بلور مقفول  -> سطح صلب ٨٦٪ (زي 529ak) ومن غير أي فلتر خالص.
// بلور مفتوح -> _GlassBar شفاف ٤٠٪ + BackdropFilter واحد بس.
// ده حراسة على شكوى مينا إن المفتاحين مش بيفرقوا معاه.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/display_prefs.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/dock.dart';

Widget _dock({Perf perf = Perf.high, Pal pal = Pal.light}) => MaterialApp(
      builder: (_, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: AppScope(
          pal: pal,
          acc: const [Color(0xFF306B60), Color(0xFF25574E)],
          tr: Tr('ar'),
          perf: perf,
          child: child!,
        ),
      ),
      home: Scaffold(
        bottomNavigationBar: AppDock(index: 0, onTap: (_) {}),
      ),
    );

Finder get _bar => find.byKey(const ValueKey('dock-bar'));
Finder _inside(Type t) =>
    find.descendant(of: _bar, matching: find.byType(t));

void main() {
  tearDown(() {
    blurScale = 1.0;
    liquidGlass = true;
  });

  // (497) مينا: «الشريط مش هو اللي اتفقنا عليه إنه يكسر اللي وراه» —
  // الشريط المصمت كان بيقطع المحتوى على حرفه. القاعدة الجديدة: الدوك
  // زجاج دايمًا (٤٠٪)، ومفتاح البلور بيشيل التمويه بس مش الزجاج.
  testWidgets('497 بلور مقفول: مفيش فلتر، والسطح زجاج ٤٠٪ مش مصمت',
      (tester) async {
    liquidGlass = true;
    blurScale = 0;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    final fills = tester
        .widgetList<DecoratedBox>(_inside(DecoratedBox))
        .map((d) => d.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color)
        .toList();
    expect(fills.contains(const Color(0x66FFFFFF)), isTrue,
        reason: 'زجاج أبيض ٤٠٪ حتى مع البلور المقفول');
    expect(
        tester
            .widgetList<ColoredBox>(_inside(ColoredBox))
            .where((c) => c.color == const Color(0xDBFFFFFF))
            .length,
        0,
        reason: 'مفيش سطح مصمت ٨٦٪ تاني');
  });

  testWidgets('531 بلور مفتوح: فلتر واحد وسطح شفاف ٤٠٪', (tester) async {
    liquidGlass = true;
    blurScale = 1;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsOneWidget);
    final solids = tester
        .widgetList<ColoredBox>(_inside(ColoredBox))
        .where((c) => c.color == const Color(0xDBFFFFFF))
        .toList();
    expect(solids, isEmpty, reason: 'مفيش سطح صلب في حالة الزجاج');
    final f = tester.widget<BackdropFilter>(_inside(BackdropFilter));
    expect(f.filter.toString().contains('blur'), isTrue);
  });

  testWidgets('531 مفتاح الزجاج نفسه مقفول: صلب حتى لو البلور مفتوح',
      (tester) async {
    liquidGlass = false;
    blurScale = 1;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    expect(
      tester
          .widgetList<ColoredBox>(_inside(ColoredBox))
          .where((c) => c.color == const Color(0xDBFFFFFF))
          .length,
      1,
    );
  });

  // (497) نفس القاعدة في الدارك: زجاج ٤٠٪ من 0xFF1C1C1F من غير فلتر،
  // مش سطح 0xEB2C2C2E مصمت.
  testWidgets('497 غامق + بلور مقفول: زجاج 0x661C1C1F من غير فلتر',
      (tester) async {
    liquidGlass = true;
    blurScale = 0;
    await tester.pumpWidget(_dock(pal: Pal.dark));
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    final fills = tester
        .widgetList<DecoratedBox>(_inside(DecoratedBox))
        .map((d) => d.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color)
        .toList();
    expect(fills.contains(const Color(0x661C1C1F)), isTrue);
  });

  testWidgets('531 أداء منخفض: الزجاج شفاف بس من غير فلتر', (tester) async {
    liquidGlass = true;
    blurScale = 1;
    await tester.pumpWidget(_dock(perf: Perf.low));
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    expect(
      tester
          .widgetList<ColoredBox>(_inside(ColoredBox))
          .where((c) => c.color == const Color(0xDBFFFFFF)),
      isEmpty,
    );
  });
}
