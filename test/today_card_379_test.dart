import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/today_card.dart';

/// (379) كارت الرقم اليومي: الحالات التلاتة والترتيب.
void main() {
  const tr = Tr('ar');

  Future<void> pump(WidgetTester t, Widget card) async {
    await t.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: AppScope(
            pal: Pal.light,
            tr: tr,
            perf: Perf.high,
            acc: const [Color(0xFF2F6BFF), Color(0xFF2557D6)],
            child: Center(child: card),
          ),
        ),
      ),
    ));
    await t.pump();
  }

  testWidgets('379 الحالة العادية: الرقم والمصروف والمتاح', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 355,
            state: DailyState.ok,
            spentToday: 340,
            available: 4260,
            cur: 'ج.م'));
    expect(find.text('355'), findsOneWidget);
    expect(find.text('صرفت النهارده 340 ج.م'), findsOneWidget);
    expect(find.text('المتاح 4,260 ج.م'), findsOneWidget);
    // مش متعدّي: مفيش بِل أحمر
    expect(find.textContaining('+'), findsNothing);
  });

  testWidgets('379 تعدّي المسموح: بِل بالزيادة جنب الرقم', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 355,
            state: DailyState.ok,
            spentToday: 420,
            available: 4260,
            cur: 'ج.م'));
    expect(find.text('355'), findsOneWidget);
    expect(find.text('+65'), findsOneWidget);
  });

  testWidgets('379 المتاح سالب: النقص نفسه على الكارت', (t) async {
    await pump(
        t,
        TodayCard(
            daily: -40,
            state: DailyState.short,
            spentToday: 0,
            available: -40,
            cur: 'ج.م'));
    expect(find.text('ناقص عليك'), findsOneWidget);
    expect(find.text('\u200E-40'), findsOneWidget);
    expect(find.text('مفيش حاجة النهارده'), findsNothing);
    // سطر «المتاح» مش بيتكرر: الرقم اللي فوق هو المتاح.
    expect(find.textContaining('المتاح'), findsNothing);
  });

  testWidgets('379 متاح صفر: «مفيش حاجة النهارده» بس للحالة دي', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 0,
            state: DailyState.nothing,
            spentToday: 0,
            available: 0,
            cur: 'ج.م'));
    expect(find.text('مفيش حاجة النهارده'), findsOneWidget);
    expect(find.text('ناقص عليك'), findsNothing);
  });

  testWidgets('379 آخر يوم في الشهر: التسمية بتقول كده', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 180,
            state: DailyState.lastDay,
            spentToday: 0,
            available: 180,
            cur: 'ج.م'));
    expect(find.text('آخر يوم في الشهر'), findsOneWidget);
    expect(find.text('180'), findsOneWidget);
  });

  testWidgets('379 الأرقام بتتخبى بالعين', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 355,
            state: DailyState.ok,
            spentToday: 340,
            available: 4260,
            cur: 'ج.م',
            hidden: true));
    expect(find.text('355'), findsNothing);
    expect(find.textContaining('••••'), findsWidgets);
  });

  testWidgets('379 مدة قصيرة: نفس سطر المتاح بيقول كام يوم', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 35,
            state: DailyState.ok,
            spentToday: 0,
            available: 555,
            cur: 'ج.م',
            runway: 2));
    expect(find.textContaining('يكفي يومين'), findsOneWidget);
  });

  testWidgets('379 مدة طويلة: السطر بيرجع رقم بس', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 233,
            state: DailyState.ok,
            spentToday: 0,
            available: 7000,
            cur: 'ج.م',
            runway: 29));
    expect(find.textContaining('يكفي'), findsNothing);
    expect(find.textContaining('7,000'), findsOneWidget);
  });
}
