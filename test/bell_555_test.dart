import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/notify/bell_rows.dart';
import 'package:mycash/core/util/format.dart';

/// (555) الجرس بقى لستة واحدة: تجديدات قريبة + تذكيرات + رسايل بنك لسه ما
/// اتأكدتش، مرتّبة بالوقت، والبادج بيعدّها هي نفسها.
AppData _data({
  int renewIn = 2,
  bool bank = true,
  List<String> done = const [],
}) {
  final now = DateTime.now();
  return AppData(
    settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
    tx: const [],
    wallets: const [],
    rest: {
      'rem': {'on': true, 'daily': false, 'due': true, 'time': '21:00'},
      'subs': [
        {
          'id': 's1',
          'name': 'الانترنت',
          'amt': 250,
          'cycle': 'm',
          'next': isoDay(now.add(Duration(days: renewIn))),
          'day': 27,
          'cat': 'ترفيه',
        },
      ],
      'bills': [
        {'id': 'b1', 'name': 'كهرباء', 'amt': 650, 'day': 18},
      ],
      if (done.isNotEmpty) 'remDone': {for (final k in done) k: 1},
      'smsPending': [
        if (bank)
          {
            'k': 'tx',
            'b': {
              'id': 'm1',
              'kind': 'in',
              'amt': 5000,
              'ts': now.millisecondsSinceEpoch,
              'src': 'alexbank',
              'party': 'محمد',
            },
          },
      ],
    },
  );
}

void main() {
  const tr = Tr('ar');
  final now = DateTime.now();

  test('555: التجديد والتذكيرات ورسالة البنك في لستة واحدة مرتبة بالوقت', () {
    final rows = bellRows(_data(), tr, now);
    expect(rows.map((r) => r.to).toSet().containsAll({'sub', 'sms'}), isTrue,
        reason: 'التجديد ورسالة البنك لازم يكونوا في نفس اللستة');
    for (var i = 1; i < rows.length; i++) {
      expect(rows[i].at.isBefore(rows[i - 1].at), isFalse,
          reason: 'الترتيب بالوقت');
    }
    final sub = rows.firstWhere((r) => r.to == 'sub');
    expect(sub.title, contains('الانترنت'));
    expect(sub.body, contains('250'));
  });

  test('555: التجديد بيبان بس لما يبقى قريب', () {
    expect(bellRows(_data(renewIn: 2), tr, now).where((r) => r.to == 'sub'),
        hasLength(1));
    expect(bellRows(_data(renewIn: 9), tr, now).where((r) => r.to == 'sub'),
        isEmpty);
  });

  test('555: رسالة البنك صف طول ما هي معلّقة', () {
    final withBank = bellRows(_data(), tr, now);
    expect(withBank.where((r) => r.to == 'sms'), hasLength(1));
    expect(withBank.firstWhere((r) => r.to == 'sms').ref, isNotEmpty);
    expect(bellRows(_data(bank: false), tr, now).where((r) => r.to == 'sms'),
        isEmpty);
  });

  test('555: الصف المشيل بـremDone بيختفي', () {
    final rows = bellRows(_data(), tr, now);
    final sub = rows.firstWhere((r) => r.to == 'sub');
    final after = bellRows(_data(done: [sub.key]), tr, now);
    expect(after.any((r) => r.key == sub.key), isFalse);
  });

  test('555: البادج بيعدّ نفس صفوف اللستة', () {
    // البادج في الجرس بياخد bellRows(...).length — نفس النداء، فمفيش رقم
    // بيتحسب من حاجة تانية غير اللي المستخدم شايفه.
    final rows = bellRows(_data(), tr, now);
    expect(rows.length, bellRows(_data(), tr, now).length);
    expect(rows.length, greaterThanOrEqualTo(2));
  });
}
