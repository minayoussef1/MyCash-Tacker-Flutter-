// (487) الدوك رجع نسخة ٢٣١ زي ما هي: هندسة الشريط ٦٤ / ركن ٣٢ / هامش ٢٨،
// زجاج ٢٣١ (بلور ٤ × تشبّع ١٫٥ × تينت ٠٫٤، ظل ١٠، سكريم ١٠٪)، وكبسولة
// انكسار ٢٣١ (باند ١٠ × الضغط، إزاحة ١٤ × الضغط، فاصل لوني ٠٫٥ × الضغط).
// الحلقة ٤٤٥ (عدسة على جسم الشريط) خرجت بالكامل.
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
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
      home: Scaffold(bottomNavigationBar: AppDock(index: 0, onTap: (_) {})),
    );

Finder _t(String name) => find.byWidgetPredicate((w) => '${w.runtimeType}' == name);

void main() {
  setUp(() {
    liquidGlass = true;
    glassShaderOk = false;
  });
  tearDown(() {
    liquidGlass = true;
    glassShaderOk = false;
  });

  test('487 أرقام زجاج ٢٣١ وعدسة ٢٣١', () {
    final d = dockLensDiag();
    expect(d, contains('band 10'), reason: 'refractionHeight في ٢٣١ = ١٠');
    expect(d, contains('amount 14'), reason: 'refractionAmount في ٢٣١ = ١٤');
    expect(d, contains('disp 0.50'), reason: 'chromaticAberration = ٠٫٥');
    expect(d, contains('scrim 10%'), reason: 'سكريم الراحة ١٠٪');
    // (488) الضغط بقى ٦٤/٥٦ = ١٫١٤٣
    expect(d, contains('press×1.143'));
    // (488) مادة الشريط: صبغة ٢٥٪ وبلور ١٤
    expect(d, contains('tint 25%'));
    expect(d, contains('blur 14'));
  });

  testWidgets('487 الشريط ٦٤ وهامشه ٢٨ من الجنبين', (t) async {
    await t.pumpWidget(_dock());
    await t.pumpAndSettle();
    final bar = t.getRect(_t('_BarShell'));
    final dock = t.getRect(find.byType(AppDock));
    expect(bar.height, 64, reason: 'ارتفاع شريط ٢٣١');
    expect(bar.left - dock.left, 28, reason: 'padding(start/end = 28.dp)');
    expect(dock.right - bar.right, 28);
    expect(bar.width, greaterThan(dock.width * 0.8));
  });

  testWidgets('487 الزجاج مقفول: فقاعة ٢٣١ المطليّة، مفيش كبسولة عدسة',
      (t) async {
    liquidGlass = false;
    await t.pumpWidget(_dock());
    await t.pumpAndSettle();
    expect(_t('_Bubble'), findsOneWidget);
    expect(_t('_DropLens'), findsNothing);
  });

  testWidgets('487 من غير شادر: نفس فقاعة ٢٣١، مفيش عدسة فاضية', (t) async {
    expect(ImageFilter.isShaderFilterSupported, isFalse);
    await t.pumpWidget(_dock());
    await t.pumpAndSettle();
    expect(_t('_BarShell'), findsOneWidget);
    expect(_t('_Bubble'), findsOneWidget);
    expect(_t('_DropLens'), findsNothing);
    for (final l in ['Home', 'Reports', 'Log', 'Settings']) {
      expect(find.text(l), findsOneWidget);
    }
  });

  testWidgets('487 العربي: الترتيب بيتعكس والتابات الأربعة زي ما هي', (t) async {
    await t.pumpWidget(_dock(lang: 'ar', dir: TextDirection.rtl));
    await t.pumpAndSettle();
    expect(t.getRect(find.text('الرئيسية')).center.dx,
        greaterThan(t.getRect(find.text('الإعدادات')).center.dx));
    expect(_t('_Slot'), findsNWidgets(4));
  });
}
