// (439) وقت السؤال: حقل في السؤال، الافتراضي وقت التذكير اليومي، والسؤال
// ما بيظهرش قبل وقته.
//   flutter test test/dq_time_439_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/daily_questions.dart';
import 'package:mycash/core/models/models.dart';

DailyQ _q({String time = '', bool on = true, String lastDone = ''}) => DailyQ(
      id: 'dq1',
      q: 'رحت القهوة النهارده؟',
      cat: 'أكل',
      amt: 50,
      on: on,
      lastDone: lastDone,
      time: time,
    );

AppData _d(List<DailyQ> qs) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true),
      tx: const [],
      wallets: const [],
      rest: {'dailyQs': dailyQsToJson(qs)},
    );

void main() {
  test('439 سؤال قديم ملوش وقت بياخد وقت التذكير اليومي', () {
    final j = DailyQ.fromJson(const {
      'id': 'dq1',
      'q': 'قهوة',
      'cat': 'أكل',
      'amt': 50,
    });
    expect(j.time, isEmpty);
    expect(j.timeOr('21:00'), '21:00');
  });

  test('439 الوقت بيتحفظ ويرجع زي ما هو', () {
    final j = DailyQ.fromJson(_q(time: '19:30').toJson());
    expect(j.time, '19:30');
    expect(j.timeOr('21:00'), '19:30');
  });

  test('439 السؤال ما بيظهرش قبل وقته', () {
    final d = _d([_q(time: '21:00')]);
    final eight = DateTime(2026, 12, 18, 8, 0);
    final nine = DateTime(2026, 12, 18, 21, 0);
    expect(pendingQuestion(d, eight, '21:00'), isNull);
    expect(pendingQuestion(d, nine, '21:00')?.id, 'dq1');
  });

  test('439 الوقت الفاضي بيتبع وقت التذكير اليومي في البوابة', () {
    final d = _d([_q()]);
    expect(pendingQuestion(d, DateTime(2026, 12, 18, 20, 59), '21:00'), isNull);
    expect(pendingQuestion(d, DateTime(2026, 12, 18, 21, 1), '21:00'), isNotNull);
  });

  test('439 اتجاوب النهارده أو مقفول: مابيظهرش', () {
    final today = DateTime(2026, 12, 18, 22, 0);
    final done = _d([_q(time: '21:00', lastDone: '2026-12-18')]);
    final off = _d([_q(time: '21:00', on: false)]);
    expect(pendingQuestion(done, today, '21:00'), isNull);
    expect(pendingQuestion(off, today, '21:00'), isNull);
  });
}
