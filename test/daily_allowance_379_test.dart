import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/models/models.dart';

/// (379) قواعد الرقم اليومي في الرئيسية الجديدة.
void main() {
  test('379 المتاح ÷ الأيام الفاضلة', () {
    final (v, st) = dailyAllowance(4260, 12);
    expect(st, DailyState.ok);
    expect(v, closeTo(355, .01));
  });

  test('379 المتاح سالب: الكارت بيوري النقص نفسه', () {
    final (v, st) = dailyAllowance(-40, 12);
    expect(st, DailyState.short);
    expect(v, -40);
  });

  test('379 آخر يوم في الشهر: المتاح كله، مش قسمة على صفر', () {
    final (v, st) = dailyAllowance(180, 0);
    expect(st, DailyState.lastDay);
    expect(v, 180);
    final (v2, st2) = dailyAllowance(180, -3);
    expect(st2, DailyState.lastDay);
    expect(v2, 180);
  });

  test('379 متاح صفر: رقم عادي بصفر، مش حالة خاصة', () {
    final (v, st) = dailyAllowance(0, 10);
    expect(st, DailyState.ok);
    expect(v, 0);
  });

  test('379 سالب وأيام صفر مع بعض: السالب بيكسب', () {
    final (v, st) = dailyAllowance(-1, 0);
    expect(st, DailyState.short);
    expect(v, -1);
  });

  test('379 متاح صفر بالظبط: «مفيش حاجة النهارده»', () {
    final (v, st) = dailyAllowance(0, 12);
    expect(st, DailyState.ok);
    expect(v, 0);
  });

  test('379 المدة: المتاح ÷ متوسط الصرف اليومي', () {
    expect(runwayDays(555, 243), 2);
    expect(runwayDays(7000, 240), 29);
    // مفيش صرف أو مفيش متاح = مفيش تقدير
    expect(runwayDays(555, 0), isNull);
    expect(runwayDays(0, 100), isNull);
    expect(runwayDays(-40, 100), isNull);
  });

  // (389) القاعدة اتغيّرت بقرار مينا: المتوسط بقى على الأيام اللي عدّت،
  // بالقيمة الأساسية، وللمصروف المتغير بس (من غير فواتير/متكرر/اشتراكات).
  test('389 متوسط الصرف: متغير، بأساس العملة، على الأيام اللي عدّت', () {
    final per = Period(DateTime(2026, 12, 1), DateTime(2026, 12, 31),
        '2026-12-01', '2026-12-31');
    final now = DateTime(2026, 12, 16);
    Tx e(String id, num amt, String date, {num? base, String extraKey = ''}) => Tx(
        id: id,
        type: 'expense',
        cat: 'أكل',
        amt: amt,
        note: '',
        date: date,
        t: 600,
        amtBase: base,
        cur: base == null ? '' : 'USD',
        extra: extraKey.isEmpty ? const {} : {'rec': extraKey});
    final L = [
      e('a', 300, '2026-12-16'),
      e('b', 600, '2026-12-06'),
      e('c', 100, '2026-12-05', base: 5000), // دولار: أساسه ٥٠٠٠
      e('d', 900, '2026-12-04', extraKey: 'r1'), // متكرر: بره المتوسط
    ];
    // ١٦ يوم عدّوا (١ → ١٦) = ٩٥٠٠ / ١٦
    expect(avgVarSpendPerDay(L, per, now), closeTo((300 + 600 + 5000) / 16, .001));
  });
}
