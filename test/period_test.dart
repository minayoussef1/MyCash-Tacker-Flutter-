import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/finance.dart';
import 'package:mycash/core/logic/plan_logic.dart';

/// (305) الشهر المالي بيتبع التقويم الحقيقي: 31 معناها 31، والشهور القصيرة بتقصّر لطولها.
void main() {
  String d(DateTime x) =>
      '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';

  group('periodOf ببداية 31', () {
    test('فبراير 28 يوم: تبدأ 28', () {
      final p = periodOf(31, DateTime(2026, 2, 15));
      expect(d(p.s), '2026-01-31');
      expect(d(p.e), '2026-02-27');
    });

    test('فبراير سنة كبيسة: تبدأ 29', () {
      final p = periodOf(31, DateTime(2028, 2, 15));
      expect(d(p.s), '2028-01-31');
      expect(d(p.e), '2028-02-28');
      final n = periodOf(31, DateTime(2028, 3, 15));
      expect(d(n.s), '2028-02-29');
      expect(d(n.e), '2028-03-30');
    });

    test('شهر 30 يوم: تبدأ 30', () {
      final p = periodOf(31, DateTime(2026, 5, 15));
      expect(d(p.s), '2026-04-30');
      expect(d(p.e), '2026-05-30');
    });

    test('شهر 31 يوم: تبدأ 31', () {
      final p = periodOf(31, DateTime(2026, 3, 15));
      expect(d(p.s), '2026-02-28');
      expect(d(p.e), '2026-03-30');
      final n = periodOf(31, DateTime(2026, 4, 15));
      expect(d(n.s), '2026-03-31');
      expect(d(n.e), '2026-04-29');
    });

    test('فترات متتالية من غير فجوة ولا تداخل', () {
      var prev = periodOf(31, DateTime(2026, 1, 5));
      final lens = <int>{};
      for (var i = 0; i < 36; i++) {
        final next = periodOf(31, prev.e.add(const Duration(days: 1)));
        expect(next.s, prev.e.add(const Duration(days: 1)),
            reason: 'بعد ${d(prev.s)}..${d(prev.e)} جات ${d(next.s)}');
        lens.add((next.e.difference(next.s).inHours / 24).round() + 1);
        prev = next;
      }
      expect(lens.every((x) => x >= 28 && x <= 31), isTrue);
    });

    test('يوم 30 من شهر 31 يوم بيبقى في الشهر اللي قبله', () {
      // 30 مارس 2026: قبل التعديل كان أول يوم في «مارس»، دلوقتي آخر يوم في فترة فبراير
      final p = periodOf(31, DateTime(2026, 4, 15));
      expect('2026-03-30'.compareTo(p.si) < 0, isTrue);
      expect(d(p.s), '2026-03-31');
    });
  });

  group('البدايات التانية زي ما هي', () {
    test('30 لسه بتدي نفس النتيجة القديمة', () {
      final p = periodOf(30, DateTime(2026, 3, 15));
      expect(d(p.s), '2026-02-28');
      expect(d(p.e), '2026-03-29');
    });

    test('1 = أول الشهر الميلادي', () {
      final p = periodOf(1, DateTime(2026, 3, 15));
      expect(d(p.s), '2026-03-01');
      expect(d(p.e), '2026-03-31');
    });

    test('15 نص الشهر', () {
      final p = periodOf(15, DateTime(2026, 3, 15));
      expect(d(p.s), '2026-03-15');
      expect(d(p.e), '2026-04-14');
    });

    test('الإزاحة -1 بترجع الشهر اللي فات', () {
      final p = periodOf(31, DateTime(2026, 4, 15), -1);
      expect(d(p.s), '2026-02-28');
      expect(d(p.e), '2026-03-30');
    });
  });

  group('مواعيد الفواتير جوه الفترة', () {
    test('فاتورة يومها 31 بتقع جوه الفترة في شهر 30 يوم', () {
      final p = periodOf(31, DateTime(2026, 5, 15)); // 2026-04-30 .. 2026-05-30
      final b = Bill('b1', 'نت', 100, 31);
      final due = billDueIso(b, p, 31);
      expect(due.compareTo(p.si) >= 0 && due.compareTo(p.ei) <= 0, isTrue,
          reason: 'الاستحقاق $due بره ${p.si}..${p.ei}');
    });

    test('فاتورة يومها 1 بتقع جوه الفترة', () {
      final p = periodOf(31, DateTime(2026, 4, 15)); // 2026-03-31 .. 2026-04-29
      final b = Bill('b2', 'كهربا', 200, 1);
      final due = billDueIso(b, p, 31);
      expect(due.compareTo(p.si) >= 0 && due.compareTo(p.ei) <= 0, isTrue,
          reason: 'الاستحقاق $due بره ${p.si}..${p.ei}');
    });

    test('مفيش فاتورة بتضيع ومفيش واحدة قبل بداية الفترة (سنتين)', () {
      // في شهر قصير ممكن اليوم ميكونش موجود (28 في فترة 31 يناير..27 فبراير)،
      // ساعتها الاستحقاق بينط للفترة اللي بعدها — المهم ما يضيعش وما يرجعش لورا.
      var p = periodOf(31, DateTime(2026, 1, 5));
      for (var i = 0; i < 24; i++) {
        final next = periodOf(31, p.e.add(const Duration(days: 1)));
        for (var day = 1; day <= 31; day++) {
          final due = billDueIso(Bill('x', 'x', 1, day), p, 31);
          expect(due.compareTo(p.si) >= 0, isTrue,
              reason: 'يوم $day → $due قبل بداية ${p.si}');
          expect(due.compareTo(next.ei) <= 0, isTrue,
              reason: 'يوم $day → $due بعد نهاية الفترة اللي بعدها ${next.ei}');
        }
        p = next;
      }
    });

    test('كل فاتورة بتظهر مرة واحدة في الفترة', () {
      for (var day = 1; day <= 31; day++) {
        final b = Bill('x', 'x', 1, day);
        var prevDue = '';
        var p = periodOf(31, DateTime(2026, 1, 5));
        for (var i = 0; i < 24; i++) {
          final due = billDueIso(b, p, 31);
          expect(due.compareTo(prevDue) > 0, isTrue,
              reason: 'يوم $day: $due مش بعد $prevDue');
          prevDue = due;
          p = periodOf(31, p.e.add(const Duration(days: 1)));
        }
      }
    });
  });
  group('(308) فاتورة يومها 31 في شهر قصير', () {
    test('أبريل 30 يوم: الموعد 30 أبريل مش 1 مايو', () {
      final p = periodOf(31, DateTime(2026, 5, 15)); // 2026-04-30 .. 2026-05-30
      final due = billDueIso(Bill('b', 'نت', 100, 31), p, 31);
      expect(due, '2026-04-30');
    });

    test('فبراير 28 يوم: الموعد 28 فبراير', () {
      final p = periodOf(31, DateTime(2026, 3, 15)); // 2026-02-28 .. 2026-03-30
      final due = billDueIso(Bill('b', 'نت', 100, 31), p, 31);
      expect(due, '2026-02-28');
    });

    test('فبراير كبيسة: الموعد 29 فبراير', () {
      final p = periodOf(31, DateTime(2028, 3, 15)); // 2028-02-29 .. 2028-03-30
      final due = billDueIso(Bill('b', 'نت', 100, 31), p, 31);
      expect(due, '2028-02-29');
    });

    test('شهر 31 يوم: الموعد 31 زي ما هو', () {
      final p = periodOf(31, DateTime(2026, 4, 15)); // 2026-03-31 .. 2026-04-29
      final due = billDueIso(Bill('b', 'نت', 100, 31), p, 31);
      expect(due, '2026-03-31');
    });

    test('يوم 30 في فترة بتبدأ 28 فبراير: الموعد 30 مارس', () {
      // الفترة 28 فبراير..30 مارس؛ يوم 30 اللي قبل بدايتها كان 30 يناير،
      // فأول استحقاق جوّاها هو 30 مارس.
      final p = periodOf(31, DateTime(2026, 3, 15));
      final due = billDueIso(Bill('b', 'نت', 100, 30), p, 31);
      expect(due, '2026-03-30');
    });
  });
}
