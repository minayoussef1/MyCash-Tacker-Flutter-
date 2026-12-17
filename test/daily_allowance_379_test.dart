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

  test('379 متوسط الصرف: مصروف آخر ٣٠ يوم بس، من غير الدخل', () {
    final now = DateTime(2026, 12, 16);
    String d(int back) =>
        '${now.subtract(Duration(days: back)).toIso8601String().substring(0, 10)}';
    Tx e(int amt, int back) =>
        Tx(id: 'x$back', type: 'expense', cat: 'أكل', amt: amt, note: '', date: d(back), t: 600);
    final tx = [
      e(300, 0),
      e(600, 10),
      e(9000, 45), // برّه النافذة
      Tx(id: 'inc', type: 'income', cat: 'مرتب', amt: 8500, note: '', date: d(1), t: 600),
    ];
    expect(avgDailySpend(tx, now), closeTo((300 + 600) / 30, .001));
  });
}
