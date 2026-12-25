import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/home_logic.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/app_scope.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/ui/tip_card.dart';

/// (556) كارت «نصيحة اليوم»: بيظهر لما فيه نصيحة، مبيظهرش خالص لما مفيش،
/// ولون مربع الأيقونة بيتحرك مع نوع النصيحة.
void main() {
  Widget app(Widget child, {bool dark = false}) => MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: AppScope(
            pal: dark ? Pal.dark : Pal.light,
            tr: const Tr('ar'),
            perf: Perf.high,
            acc: accentPair(const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1)),
            child: Scaffold(body: child),
          ),
        ),
      );

  testWidgets('556: الكارت بيظهر لما فيه نصيحة', (t) async {
    await t.pumpWidget(app(const TipCard(
        tip: Tip('⏰', 'فاتورة عدّى ميعادها: كهرباء', 'bill'))));
    await t.pumpAndSettle();
    expect(find.text('نصيحة اليوم'), findsOneWidget);
    expect(find.text('فاتورة عدّى ميعادها: كهرباء'), findsOneWidget);
    expect(find.text('⏰'), findsOneWidget);
  });

  testWidgets('556: مفيش نصيحة = مفيش كارت خالص', (t) async {
    await t.pumpWidget(app(const TipCard(tip: null)));
    await t.pumpAndSettle();
    expect(find.text('نصيحة اليوم'), findsNothing);

    // نصيحة بنص فاضي = نفس الحكاية، مش كارت فاضي
    await t.pumpWidget(app(const TipCard(tip: Tip('💡', '   ', 'habit'))));
    await t.pumpAndSettle();
    expect(find.text('نصيحة اليوم'), findsNothing);
  });

  test('556: لون المربع بيتحرك مع نوع النصيحة، والستة مختلفين', () {
    const kinds = ['income', 'budget', 'bill', 'habit', 'debts', 'tithe'];
    final light = {for (final k in kinds) k: tipTint(k, Pal.light)};
    expect(light.values.toSet().length, kinds.length,
        reason: 'كل نوع ليه لون مختلف');
    // والنوع الافتراضي هو «عادة» (النصايح العامة)
    expect(tipTint('top', Pal.light), tipTint('habit', Pal.light));
  });

  test('556: التلوين بيتغيّر بين الفاتح والداكن عشان يفضل مقروء', () {
    for (final k in ['income', 'budget', 'bill', 'habit', 'debts', 'tithe']) {
      expect(tipTint(k, Pal.light), isNot(tipTint(k, Pal.dark)),
          reason: 'النوع $k لازم يبان في الوضعين');
    }
  });
}
