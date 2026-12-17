import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/stack_menu.dart';

/// (414) حركة الشيت المشتركة: كل شيت في التطبيق (الإضافة، الصوت، التقسيم،
/// تقرير الشهر، التصدير، منتقي البند، الدولة) بيمر من showAppSheet، فده
/// بيحرس الميكانيكا مرة واحدة بدل سبع نسخ.
Widget _app(Widget body, {TextDirection dir = TextDirection.rtl}) => MaterialApp(
      builder: (c, w) => Directionality(
        textDirection: dir,
        child: AppScope(
          pal: Pal.light,
          acc: const [Color(0xFF007AFF), Color(0xFF0A84FF)],
          tr: const Tr('ar'),
          perf: Perf.high,
          child: w!,
        ),
      ),
      home: body,
    );

Widget _opener(VoidCallback onTap) => Builder(
      builder: (c) => Scaffold(
        body: Center(
          child: TextButton(onPressed: onTap, child: const Text('open')),
        ),
      ),
    );

void main() {
  testWidgets('414 الشيت بيفتح وبيقفل بسحب المقبض', (t) async {
    await t.pumpWidget(_app(_opener(() {})));
    final ctx = t.element(find.text('open'));
    showAppSheet(ctx, const SizedBox(height: 300, child: Text('sheet-body')));
    await t.pumpAndSettle();
    expect(find.text('sheet-body'), findsOneWidget);
    // السحب من المقبض لتحت كفاية بيقفل
    await t.drag(find.text('sheet-body'), const Offset(0, 400));
    await t.pumpAndSettle();
    expect(find.text('sheet-body'), findsNothing);
  });

  testWidgets('414 السحب لفوق بيكبّر الشيت قبل ما يقفل', (t) async {
    await t.pumpWidget(_app(_opener(() {})));
    final ctx = t.element(find.text('open'));
    showAppSheet(ctx, const SizedBox(height: 300, child: Text('sheet-body')));
    await t.pumpAndSettle();
    final before = t.getRect(find.text('sheet-body')).top;
    await t.drag(find.text('sheet-body'), const Offset(0, -260));
    await t.pumpAndSettle();
    expect(find.text('sheet-body'), findsOneWidget);
    final after = t.getRect(find.text('sheet-body')).top;
    expect(after, lessThan(before), reason: 'الشيت كبر لفوق');
  });

  testWidgets('414 سحب لتحت والقايمة في أولها بيحرّك الشيت مش القايمة',
      (t) async {
    await t.pumpWidget(_app(_opener(() {})));
    final ctx = t.element(find.text('open'));
    showAppSheet(
        ctx,
        Column(
          children: [
            for (var i = 0; i < 40; i++)
              SizedBox(height: 44, child: Text('row $i')),
          ],
        ));
    await t.pumpAndSettle();
    // السحب من فوق خالص: القايمة في أولها، فالسحب بيروح للشيت.
    await t.drag(find.text('row 1'), const Offset(0, 320));
    await t.pumpAndSettle();
    // الشيت إما صغر أو قفل، والقايمة ما اتحركتش.
    final gone = find.text('row 1').evaluate().isEmpty;
    if (!gone) {
      expect(find.text('row 0'), findsOneWidget,
          reason: 'القايمة ما اتحركتش مع سحب الشيت');
    }
  });
}
