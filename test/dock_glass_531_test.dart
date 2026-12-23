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

  testWidgets('531 بلور مقفول: مفيش أي فلتر، والسطح صلب ٨٦٪', (tester) async {
    liquidGlass = true;
    blurScale = 0;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    final solids = tester
        .widgetList<ColoredBox>(_inside(ColoredBox))
        .where((c) => c.color == const Color(0xDBFFFFFF))
        .toList();
    expect(solids.length, 1, reason: 'السطح الصلب لازم يكون 0xDBFFFFFF');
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

  testWidgets('531 غامق: الصلب 0xEB2C2C2E من غير فلتر', (tester) async {
    liquidGlass = true;
    blurScale = 0;
    await tester.pumpWidget(_dock(pal: Pal.dark));
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    expect(
      tester
          .widgetList<ColoredBox>(_inside(ColoredBox))
          .where((c) => c.color == const Color(0xEB2C2C2E))
          .length,
      1,
    );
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
