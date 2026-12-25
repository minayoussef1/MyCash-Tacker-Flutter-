import 'dart:math' as math;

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

  // (385) الرقم الكبير بقى «اللي فاضل النهارده» مش الميزانية اليومية.
  testWidgets('385 الحالة العادية: الفاضل النهارده والمصروف والمتاح',
      (t) async {
    await pump(
        t,
        TodayCard(
            daily: 355,
            state: DailyState.ok,
            spentToday: 340,
            available: 4260,
            cur: 'ج.م'));
    expect(find.text('15'), findsOneWidget);
    // (529bc) الشريط تحت الكارت بثلاث خانات، والقيم لوحدها من غير بادئة.
    // (548) الخلية التالتة بقت «الديون» بدل «ميزانية الشهر» — بقرار مينا
    // في 24 ديسمبر، والشاشة اللي بتفتح بقت شاشة الديون.
    expect(find.text('الديون'), findsOneWidget);
    expect(find.text('المتاح'), findsOneWidget);
    expect(find.text('رصيد النهارده'), findsOneWidget);
    expect(find.text('4,260 ج.م'), findsOneWidget);
    expect(find.textContaining('+'), findsNothing);
  });

  testWidgets('385 تعدّي المسموح: الرقم نفسه سالب ومفيش بِل', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 355,
            state: DailyState.ok,
            spentToday: 420,
            available: 4260,
            cur: 'ج.م'));
    expect(find.text('تعدّيت ميزانية النهارده'), findsOneWidget);
    // (488) قاعدة مينا: الرقم الكبير وحده بالقيمة المطلقة (الكبسولة شايلة
    // الإشارة)، وأي رقم تاني في الكارت بيفضل بإشارته. يعني الهيرو هنا
    // «65» من غير سالب، والمتاح بيفضل رقمه زي ما هو.
    expect(find.text('65'), findsOneWidget);
    expect(find.text('4,260 ج.م'), findsOneWidget);
    // البِل الأحمر اتشال بالكامل: مفيش +65 ولا أي علامة +
    expect(find.text('+65'), findsNothing);
    expect(find.textContaining('+'), findsNothing);
  });

  // (465) التسمية مش محفوظة: نفس الكارت بيتحسب من الأرقام اللي جواه كل مرة.
  // الأرقام دي من كليب الحركة: قبل الحفظ ٢٦٤٠÷١٣ = ٢٠٣ والمسروف ٣٦٠،
  // وبعد الحفظ ١٩٨٠÷١٣ = ١٥٢ والمسروف ٥٢٠.
  testWidgets('465 التسمية بتتغيّر مع الأرقام، مش ثابتة', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 2640 / 13,
            state: DailyState.ok,
            spentToday: 360,
            available: 2640,
            cur: 'ج.م'));
    await t.pump(const Duration(milliseconds: 1500));
    expect(find.text('تعدّيت ميزانية النهارده'), findsOneWidget);
    // (488) نفس القاعدة: الهيرو بالقيمة المطلقة والإشارة في الكبسولة.
    expect(find.text('157'), findsOneWidget);
    expect(find.text('2,640 ج.م'), findsOneWidget);

    await pump(
        t,
        TodayCard(
            daily: 1980 / 13,
            state: DailyState.ok,
            spentToday: 520,
            available: 1980,
            cur: 'ج.م'));
    await t.pump(const Duration(milliseconds: 1500));
    expect(find.text('تعدّيت ميزانية النهارده'), findsOneWidget);
    // (488) نفس القاعدة: الهيرو بالقيمة المطلقة (1980/13 - 520 = -368).
    expect(find.text('368'), findsOneWidget);
    expect(find.text('1,980 ج.م'), findsOneWidget);

    await pump(
        t,
        TodayCard(
            daily: 1980 / 13,
            state: DailyState.ok,
            spentToday: 100,
            available: 1980,
            cur: 'ج.م'));
    await t.pump(const Duration(milliseconds: 1500));
    expect(find.text('تقدر تصرف النهارده'), findsOneWidget);
    expect(find.text('تعدّيت ميزانية النهارده'), findsNothing);
  });

  testWidgets('385 صفر بالظبط: «خلصت ميزانية النهارده» ورقم صفر',
      (t) async {
    await pump(
        t,
        TodayCard(
            daily: 355,
            state: DailyState.ok,
            spentToday: 355,
            available: 4260,
            cur: 'ج.م'));
    expect(find.text('خلصت ميزانية النهارده'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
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
    // (488) نفس القاعدة: المتاح بيفضل بإشارته.
    expect(find.text('\u2066-40\u2069 ج.م'), findsOneWidget);
    // (385) أربع سطور في كل حالة: سطر «المتاح» بقى موجود هنا كمان.
    expect(find.textContaining('المتاح'), findsOneWidget);
  });

  testWidgets('385 مفيش ميزانية: صفر وتسمية «خلصت»', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 0,
            state: DailyState.nothing,
            spentToday: 0,
            available: 0,
            cur: 'ج.م'));
    expect(find.text('خلصت ميزانية النهارده'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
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

  // (392) سطر «يكفي X يوم» مش موجود في كارت المرجع، فالكارت مش بيوريه
  // دلوقتي. الدالة والمتوسط لسه موجودين؛ القرار: يتحط فين بعدين.
  testWidgets('392 الكارت مش بيوري سطر المدة', (t) async {
    await pump(
        t,
        TodayCard(
            daily: 355,
            state: DailyState.ok,
            spentToday: 340,
            available: 4260,
            cur: 'ج.م',
            runway: 2));
    expect(find.textContaining('يكفي'), findsNothing);
  });

  testWidgets('386 مخفي: مفيش أي رقم، والتسمية محايدة في كل حالة',
      (t) async {
    final digits = RegExp(r'[0-9\u0660-\u0669]');
    for (final s in DailyState.values) {
      await pump(
          t,
          TodayCard(
              daily: 355,
              state: s,
              spentToday: 695,
              available: -234,
              cur: 'ج.م',
              hidden: true,
              runway: 2));
      for (final w in t.widgetList<Text>(find.byType(Text))) {
        expect(w.data ?? '', isNot(matches(digits)),
            reason: 'الرقم اتسرّب في حالة $s: ${w.data}');
      }
      expect(find.text(tr.t('today_neutral')), findsOneWidget,
          reason: 'التسمية مش محايدة في حالة $s');
      expect(find.text(tr.t('today_over')), findsNothing);
      expect(find.text(tr.t('today_short')), findsNothing);
    }
  });

  // (393) القاعدة: النص الأبيض جوه شيبان «المتبقي لليوم» لازم يعدّي 4.5 على
  // التعبئة المركّبة فوق لون الكارت. اللون اللي بيحقّق ده مش أبيض شفاف.
  // (402) قرار مينا: الشيبان فوق سطح ملوّن دايمًا أفتح منه — طبقة أبيض
  // شفافة، مش سودة. (393) كان غمّقه عشان يعدّي 4.5، والقرار الجديد إن الشكل
  // الصح أهم من النسبة على تسمية ١٠٫٥pt: الغامق بيتقري «مضغوط/مقفول».
  // التست بيحرس القاعدة الجديدة: الشيبان أفتح من الكارت، والطبقة أبيض.
  // النسبة المقاسة 3.38:1 وده مقبول بالقرار: آبل نفسها بتحط أبيض على أسطح
  // ملوّنة بنفس الترتيب، والتسمية 10.5pt بوزن أثقل خطوة. **متغمّقش الشيبان
  // تاني** — الغامق بيبان «مضغوط».
  testWidgets('402 الشيبان أفتح من الكارت، وطبقته أبيض', (t) async {
    // (529bc) الكارت بقى تدرّج؛ الكبسولة أبيض ١٤٪ فوق بدايته الزرقا.
    const accent = Color(0xFF2E8FFC);
    await pump(
        t,
        TodayCard(
            daily: 355,
            state: DailyState.ok,
            spentToday: 340,
            available: 4260,
            cur: 'ج.م',
            monthSpent: 535,
            debtsNet: 8500));
    final box = t.widgetList<Container>(find.ancestor(
        of: find.text(tr.t('today_can_spend')),
        matching: find.byType(Container)));
    final fill = (box.first.decoration as BoxDecoration).color!;
    double lum(Color c) {
      double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
      return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
    }
    final composited = Color.from(
      alpha: 1,
      red: fill.r * fill.a + accent.r * (1 - fill.a),
      green: fill.g * fill.a + accent.g * (1 - fill.a),
      blue: fill.b * fill.a + accent.b * (1 - fill.a),
    );
    // الطبقة أبيض: كل قناة أعلى من قناة الكارت تحتها.
    expect(fill.r, greaterThanOrEqualTo(accent.r));
    expect(fill.g, greaterThanOrEqualTo(accent.g));
    expect(fill.b, greaterThanOrEqualTo(accent.b));
    expect(fill.a, greaterThan(0));
    // والنتيجة المركّبة أفتح من الكارت نفسه.
    expect(lum(composited), greaterThan(lum(accent)),
        reason: 'الشيبان لازم يبان أفتح من الكارت، مش أغمق');
  });
}
