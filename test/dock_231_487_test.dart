// (531) أرقام موك مينا بالحرف، متقاسّة على الشاشة مش مكتوبة بالإيد:
//  - عايم: ١٦ من كل جنب، ارتفاع ٥٨، نصف قطر كامل.
//  - حشو داخلي ٦ → الكبسولة ٤٦ من فوق ومن تحت.
//  - سطح أبيض ٨٦٪ + حافة داخلية + ظلين. مفيش زجاج.
//  - ٤ تابات flex 1 والنشط flex 1.85.
// حلّت محل اختبارات ٢٣١/٤٨٧ (هندسة الزجاج ٦٤/٢٨ وعدسة الانكسار) اللي اتشالت
// مع الدوك القديم.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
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

  testWidgets('531 الكبسولة ٦ جوه البار (ارتفاعها ٤٦)', (t) async {
    await t.pumpWidget(_dock());
    await t.pumpAndSettle();
    final bar = t.getRect(_bar);
    final cap = t.getRect(_capsule);
    expect(cap.height, 46);
    // الحافة الشعرة ٠٫٥ بتزوّد نص بكسل من كل جنب.
    expect(cap.top - bar.top, closeTo(6, .6));
    expect(bar.bottom - cap.bottom, closeTo(6, .6));
  });

  testWidgets('531 النشط أعرض من التابات التانية بـ 1.85', (t) async {
    await t.pumpWidget(_dock());
    await t.pumpAndSettle();
    final cap = t.getRect(_capsule).width;
    final bar = t.getRect(_bar).width;
    // 4 تابات: وحدة = (العرض − حشو ١٢) ÷ ٤٫٨٥
    final unit = (bar - 12) / 4.85;
    expect(cap, closeTo(unit * 1.85, .5));
  });

  testWidgets('531 السطح أبيض ٨٦٪ بحافة وظلين — مفيش زجاج', (t) async {
    await t.pumpWidget(_dock());
    await t.pumpAndSettle();
    final deco = t.widget<Container>(_bar).decoration as BoxDecoration;
    expect(deco.color, const Color(0xDBFFFFFF));
    expect(deco.borderRadius, BorderRadius.circular(999));
    expect(deco.border, isNotNull, reason: 'حافة داخلية شعرة');
    expect(deco.boxShadow, hasLength(2), reason: 'ظلين زي الموك');
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('531 مساحة الدوك تحت الشاشة محسوبة من نفس الأرقام', (t) async {
    // 34 إنست + 8 + 58 + 10 + 16
    expect(dockClearance(34), 126);
    // من غير إنست: 24 + 58 + 10 + 16
    expect(dockClearance(0), 108);
  });

  testWidgets('531 في العربي التابات من اليمين: الرئيسية، التقارير، السجل، الإعدادات',
      (t) async {
    await t.pumpWidget(_dock(lang: 'ar', dir: TextDirection.rtl));
    await t.pumpAndSettle();
    final home = t.getRect(find.bySemanticsLabel('الرئيسية'));
    final rep = t.getRect(find.bySemanticsLabel('التقارير'));
    final log = t.getRect(find.bySemanticsLabel('السجل'));
    final set = t.getRect(find.bySemanticsLabel('الإعدادات'));
    expect(home.center.dx, greaterThan(rep.center.dx));
    expect(rep.center.dx, greaterThan(log.center.dx));
    expect(log.center.dx, greaterThan(set.center.dx));
  });
}
