import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/today_actions.dart';

/// (379) إجراءين متساويين + خط زمني لحركات النهارده.
void main() {
  const tr = Tr('ar');

  Future<void> pump(WidgetTester t, Widget child) async {
    await t.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: AppScope(
            pal: Pal.light,
            tr: tr,
            perf: Perf.high,
            acc: const [Color(0xFF2F6BFF), Color(0xFF2557D6)],
            child: Padding(padding: const EdgeInsets.all(16), child: child),
          ),
        ),
      ),
    ));
    await t.pump();
  }

  testWidgets('379 الإجراءين بنفس المقاس', (t) async {
    await pump(t, TodayActions(onSpeak: () {}, onWrite: () {}));
    expect(find.text('اتكلم'), findsOneWidget);
    expect(find.text('اكتب'), findsOneWidget);
    final speak = t.getRect(find.text('اتكلم'));
    final write = t.getRect(find.text('اكتب'));
    expect(speak.height, closeTo(write.height, .5));
    // الزرارين متساويين في العرض: كل واحد نص العرض ناقص المسافة
    final boxes = t.widgetList<Container>(find.byType(Container)).toList();
    final widths = [
      for (final b in boxes)
        if (b.decoration is BoxDecoration &&
            (b.decoration as BoxDecoration).borderRadius != null)
          t.getSize(find.byWidget(b)).width
    ];
    expect(widths.length, greaterThanOrEqualTo(2));
    expect(widths[0], closeTo(widths[1], .5));
  });

  testWidgets('379 الضغط بيوصل لكل إجراء', (t) async {
    var spoke = 0, wrote = 0;
    await pump(t,
        TodayActions(onSpeak: () => spoke++, onWrite: () => wrote++));
    await t.tap(find.text('اتكلم'));
    await t.tap(find.text('اكتب'));
    expect(spoke, 1);
    expect(wrote, 1);
  });

  testWidgets('379 القايمة: سطر لكل حركة والترتيب زي ما جاي', (t) async {
    await pump(
        t,
        TodayEntries(cur: 'ج.م', entries: const [
          TodayEntry(id: 'a', title: 'قهوة الصبح', time: '8:40 ص', amount: 45),
          TodayEntry(id: 'b', title: 'سوبرماركت', time: '1:15 م', amount: 180),
        ]));
    expect(find.text('قهوة الصبح'), findsOneWidget);
    expect(find.text('45 ج.م'), findsOneWidget);
    expect(find.text('180 ج.م'), findsOneWidget);
    final first = t.getRect(find.text('قهوة الصبح'));
    final second = t.getRect(find.text('سوبرماركت'));
    expect(second.top, greaterThan(first.bottom));
  });

  testWidgets('379 يوم فاضي: كلام بدل قايمة', (t) async {
    await pump(t, const TodayEntries(cur: 'ج.م', entries: []));
    expect(find.text('لسه مسجّلتش حاجة النهارده'), findsOneWidget);
  });

  testWidgets('379 الأرقام بتتخبى', (t) async {
    await pump(
        t,
        TodayEntries(cur: 'ج.م', hidden: true, entries: const [
          TodayEntry(id: 'a', title: 'قهوة الصبح', time: '8:40 ص', amount: 45),
        ]));
    expect(find.text('45 ج.م'), findsNothing);
    expect(find.text('••••'), findsOneWidget);
  });
}
