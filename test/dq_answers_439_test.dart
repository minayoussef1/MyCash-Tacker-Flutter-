// (439) دمج إجابات الإشعارات: idempotent، بتاريخ يوم الرد، ومابيكررش عملية
// لو السؤال اتجاوب في التطبيق نفس اليوم.
//   flutter test test/dq_answers_439_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/daily_questions.dart';
import 'package:mycash/core/logic/dq_answers.dart';

DailyQ _q({String lastDone = ''}) => DailyQ(
      id: 'dq1',
      q: 'رحت القهوة النهارده؟',
      cat: 'أكل',
      amt: 50,
      time: '21:00',
      lastDone: lastDone,
    );

DqAnswer _a({String id = 'a1', String date = '2026-12-17', String type = 'expense'}) =>
    DqAnswer(
      id: id,
      qid: 'dq1',
      date: date,
      amt: type == 'no' ? 0 : 50,
      cat: 'أكل',
      q: 'رحت القهوة النهارده؟',
      type: type,
    );

void main() {
  test('439 الإجابة بتتحول عملية بتاريخ يوم الرد', () {
    final r = mergeDqAnswers(const [], [_q()], [_a(date: '2026-12-17')]);
    expect(r.applied, 1);
    expect(r.tx.length, 1);
    expect(r.tx.first.date, '2026-12-17');
    expect(r.tx.first.amt, 50);
    expect(r.tx.first.cat, 'أكل');
    expect(r.tx.first.note, 'رحت القهوة النهارده؟');
    expect(r.qs.first.lastDone, '2026-12-17');
  });

  test('439 الدمج مرتين مابيكتبش العملية مرتين', () {
    final once = mergeDqAnswers(const [], [_q()], [_a()]);
    final twice = mergeDqAnswers(once.tx, once.qs, [_a()]);
    expect(twice.applied, 0);
    expect(twice.tx.length, 1);
  });

  test('439 سؤال اتجاوب في التطبيق نفس اليوم: الإجابة بتترمي', () {
    final r = mergeDqAnswers(
        const [], [_q(lastDone: '2026-12-17')], [_a(date: '2026-12-17')]);
    expect(r.applied, 0);
    expect(r.tx, isEmpty);
  });

  test('439 «لأ» بتعلّم السؤال من غير عملية', () {
    final r = mergeDqAnswers(const [], [_q()], [_a(type: 'no')]);
    expect(r.applied, 1);
    expect(r.tx, isEmpty);
    expect(r.qs.first.lastDone, '2026-12-17');
  });

  test('439 ملف الإجابات: سطر لكل إجابة، والقراءة بترجعهم', () async {
    final dir = Directory.systemTemp.createTempSync('mycash-dq');
    addTearDown(() => dir.deleteSync(recursive: true));
    setDqDirForTest(() async => dir);
    expect(await appendDqAnswer(_a(id: 'x1'), dir: dir.path), isTrue);
    expect(await appendDqAnswer(_a(id: 'x2', date: '2026-12-18'), dir: dir.path),
        isTrue);
    final list = readDqAnswersSync(dir.path);
    expect(list.length, 2);
    expect(list.first.id, 'x1');
    expect(list.last.date, '2026-12-18');
    await clearDqAnswers(dir: dir.path);
    expect(readDqAnswersSync(dir.path), isEmpty);
  });
}
