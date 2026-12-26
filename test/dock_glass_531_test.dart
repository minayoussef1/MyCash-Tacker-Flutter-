// (531) مفتاح البلور لازم يفرق فعلاً في الدوك.
// (565) القاعدة اتغيرت بقرار مينا: حالتين بس — عدسة، أو سطح مصمت ٨٦٪.
// الزجاج ٤٠٪ اللي كان بين الشفاف والمصمت اتشال لأنه كان بيقرا «شبه شفاف
// وواخد نقطة تغميق». والعدسة محتاجة شادر الفلتر، ففي بيئة الاختبار (ومع
// الأداء المنخفض، ومع قفل الزجاج أو البلور) الشريط بيرجع مصمت.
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

int _solid(WidgetTester t, Color c) => t
    .widgetList<ColoredBox>(_inside(ColoredBox))
    .where((x) => x.color == c)
    .length;

void main() {
  tearDown(() {
    blurScale = 1.0;
    liquidGlass = true;
  });

  testWidgets('565 بلور مقفول: سطح مصمت ٨٦٪، مفيش عدسة ولا فلتر',
      (tester) async {
    liquidGlass = true;
    blurScale = 0;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    expect(_solid(tester, const Color(0xDBFFFFFF)), 1);
    expect(find.byType(ShaderMask), findsNothing);
  });

  testWidgets('565 بلور مفتوح في بيئة الاختبار: مصمت برضه (مفيش شادر)',
      (tester) async {
    liquidGlass = true;
    blurScale = 1;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    expect(_solid(tester, const Color(0xDBFFFFFF)), 1);
  });

  testWidgets('565 مفتاح الزجاج نفسه مقفول: صلب حتى لو البلور مفتوح',
      (tester) async {
    liquidGlass = false;
    blurScale = 1;
    await tester.pumpWidget(_dock());
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    expect(_solid(tester, const Color(0xDBFFFFFF)), 1);
  });

  testWidgets('565 غامق + بلور مقفول: سطح 0xEB2C2C2E مصمت', (tester) async {
    liquidGlass = true;
    blurScale = 0;
    await tester.pumpWidget(_dock(pal: Pal.dark));
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    expect(_solid(tester, const Color(0xEB2C2C2E)), 1);
  });

  testWidgets('565 أداء منخفض: مصمت، مفيش عدسة ولا فلتر', (tester) async {
    liquidGlass = true;
    blurScale = 1;
    await tester.pumpWidget(_dock(perf: Perf.low));
    await tester.pumpAndSettle();

    expect(_inside(BackdropFilter), findsNothing);
    expect(_solid(tester, const Color(0xDBFFFFFF)), 1);
  });
}
