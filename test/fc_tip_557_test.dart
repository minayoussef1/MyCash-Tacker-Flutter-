// (557) كارت C: «توقع نهاية الشهر» + «نصيحة اليوم» في كارت واحد بتابين.
// الافتراضي محسوب (توقع لو عنده حاجة يقولها، وإلا نصيحة)، والتاب المختار
// بيفضل للجلسة، ومفتاحين الإعدادات بيشيلوا التابات.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/home_logic.dart';
import 'package:mycash/core/models/models.dart' show Perf;
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/forecast_tip_card.dart';

const _tip = Tip('⏰', 'فاتورة عدّى ميعادها: كهرباء', 'bill');

Widget _app(Widget child) => MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: AppScope(
          pal: Pal.light,
          tr: const Tr('ar'),
          perf: Perf.high,
          acc: const [Color(0xFF007AFF), Color(0xFF5856D6)],
          child: Scaffold(
            body: Center(child: SizedBox(width: 361, child: child)),
          ),
        ),
      ),
    );

Widget _card({
  Forecast fc = const Forecast('ok', avg: 500, end: 10436),
  Tip? tip = _tip,
  bool showForecast = true,
  bool showTip = true,
}) =>
    ForecastTipCard(
      fc: fc,
      tip: tip,
      cur: 'ج.م',
      showForecast: showForecast,
      showTip: showTip,
    );

void main() {
  setUp(() => fcTabSel.value = null);

  test('557: الافتراضي = التوقع لو عنده حاجة، وإلا النصيحة', () {
    expect(defaultFcTab(hasForecast: true), 0);
    expect(defaultFcTab(hasForecast: false), 1);
    // «need» مش توقع — دي دعوة إنه يسجّل، فالكارت بيفتح على النصيحة
    expect(const Forecast('need').kind == 'need', isTrue);
    expect(defaultFcTab(hasForecast: const Forecast('need').kind != 'need'), 1);
  });

  testWidgets('557: تابين، والافتراضي التوقع', (t) async {
    await t.pumpWidget(_app(_card()));
    await t.pumpAndSettle();

    expect(find.byKey(const ValueKey('fcSeg-track')), findsOneWidget);
    expect(find.text('توقع نهاية الشهر'), findsOneWidget);
    expect(find.text('نصيحة اليوم'), findsOneWidget);
    // جسم التوقع ظاهر: الرقم وسطر الشرح
    expect(find.byKey(const ValueKey('fcBody')), findsOneWidget);
    expect(find.textContaining('10,436'), findsOneWidget);
    expect(find.textContaining('متوسط صرفك اليومي'), findsOneWidget);
    expect(find.byKey(const ValueKey('tipBody')), findsNothing);
  });

  testWidgets('557: الدوس على «نصيحة اليوم» بيبدّل الجسم وبيفضل للجلسة',
      (t) async {
    await t.pumpWidget(_app(_card()));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const ValueKey('fcSeg-1')));
    await t.pumpAndSettle();

    expect(fcTabSel.value, 1);
    expect(find.byKey(const ValueKey('tipBody')), findsOneWidget);
    expect(find.text('فاتورة عدّى ميعادها: كهرباء'), findsOneWidget);
    expect(find.byKey(const ValueKey('fcBody')), findsNothing);

    // إعادة البناء (زي رجوع من شاشة) بتفضل على اختياره
    await t.pumpWidget(_app(_card()));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('tipBody')), findsOneWidget);
  });

  testWidgets('557: التوقع «need» = نصيحة لوحدها، من غير تاب توقع', (t) async {
    await t.pumpWidget(_app(_card(fc: const Forecast('need'))));
    await t.pumpAndSettle();
    // كارت ٥٥٦ لوحده: النصيحة بعنوانها ونصّها، مفيش سيجمنت ومفيش توقع
    expect(find.text('فاتورة عدّى ميعادها: كهرباء'), findsOneWidget);
    expect(find.byKey(const ValueKey('fcBody')), findsNothing);
    expect(find.byKey(const ValueKey('fcSeg-track')), findsNothing);
    expect(find.text('توقع نهاية الشهر'), findsNothing);
  });

  testWidgets('557: مفتاح التوقع مقفول = نصيحة لوحدها من غير تابين', (t) async {
    await t.pumpWidget(_app(_card(showForecast: false)));
    await t.pumpAndSettle();

    expect(find.byKey(const ValueKey('fcSeg-track')), findsNothing,
        reason: 'تاب واحد = مفيش سيجمنت');
    expect(find.text('نصيحة اليوم'), findsOneWidget);
    expect(find.textContaining('10,436'), findsNothing);
    // التاب الواحد بيرجّع كارت ٥٥٦ نفسه (TipCard) من غير سيجمنت
    expect(find.text('فاتورة عدّى ميعادها: كهرباء'), findsOneWidget);
    expect(find.byKey(const ValueKey('fcBody')), findsNothing);
  });

  testWidgets('557: مفتاح النصيحة مقفول = توقع لوحده من غير تابين', (t) async {
    await t.pumpWidget(_app(_card(showTip: false)));
    await t.pumpAndSettle();

    expect(find.byKey(const ValueKey('fcSeg-track')), findsNothing);
    expect(find.text('توقع نهاية الشهر'), findsOneWidget);
    expect(find.textContaining('10,436'), findsOneWidget);
    expect(find.byKey(const ValueKey('tipBody')), findsNothing);
  });

  testWidgets('557: المفتاحين مقفولين = مفيش كارت خالص', (t) async {
    await t.pumpWidget(_app(_card(showForecast: false, showTip: false)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('fcCardC')), findsNothing);
    expect(find.text('توقع نهاية الشهر'), findsNothing);
    expect(find.text('نصيحة اليوم'), findsNothing);
  });

  testWidgets('557: مفيش نصيحة والتوقع مقفول = مفيش كارت فاضي', (t) async {
    await t.pumpWidget(_app(_card(tip: null, showForecast: false)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('fcCardC')), findsNothing);
    expect(find.text('نصيحة اليوم'), findsNothing);
  });
}
