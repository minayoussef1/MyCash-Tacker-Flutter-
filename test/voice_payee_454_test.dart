// (454) اسم الشخص في السلفة بيتقرا من اللي بعد الفعل بس، وكلمات القرابة
// مش أسماء، ولو مفيش اسم الاسم بيفضل فاضي والمسودة بتسأل.
//   flutter test test/voice_payee_454_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/voice_logic.dart';
import 'package:mycash/core/models/models.dart';

const _w = [Wallet(id: 'w1', name: 'كاش', open: 5000)];

List<VoiceItem> _p(String s) => parseVoice(s, _w, 'ar')?.items ?? const [];

void main() {
  test('454 كلام كتير قبل الفعل مايدخلش في الاسم', () {
    final it = _p(
        'اهو انا دوست على المايك اتفاجئت انه بيسجل على طول يعني خليني اعمل '
        'تست دلوقتي سلفت عمر صاحبي 1000 جنيه ب 50 جنيه اكل');
    expect(it.length, 2, reason: 'السلفة والمصروف');
    final loan = it.firstWhere((x) => x.type == 'loan');
    expect(loan.amt, 1000);
    expect(loan.note, 'عمر',
        reason: 'كانت بتطلع «اهو دوست» — كلام قبل الفعل مش اسم');
    expect(loan.needsPerson, isFalse);
    final food = it.firstWhere((x) => x.type != 'loan');
    expect(food.amt, 50);
    expect(food.cat, 'أكل');
  });

  test('454 «صاحبي» بعد الاسم مش جزء منه', () {
    final it = _p('سلفت عمر صاحبي 300 جنيه');
    expect(it.length, 1);
    expect(it[0].type, 'loan');
    expect(it[0].note, 'عمر', reason: 'كانت بتطلع «عمر صاحبي»');
  });

  test('454 «مسلفة عماد صاحبي 500» سلفة مش مصروف في أخرى', () {
    final it = _p('اشتريت ب 1000 جنيه اكل وسلمت عمر صاحبي 300 جنيه '
        'مسلفه عماد صاحبي 500 جنيه');
    expect(it.length, 3);
    expect(it[0].amt, 1000);
    expect(it[1].amt, 300);
    final third = it[2];
    expect(third.type, 'loan', reason: '«مسلفة» اسم سلفة، مش فعل سلفت');
    expect(third.amt, 500);
    expect(third.cat, 'الديون');
    expect(third.note, 'عماد', reason: 'كانت بتطلع مصروف في أخرى');
  });

  test('454 مفيش اسم بعد الفعل: الاسم فاضي والمسودة بتسأل', () {
    final it = _p('سلفت صاحبي 500 جنيه');
    expect(it.length, 1);
    expect(it[0].type, 'loan');
    expect(it[0].amt, 500);
    expect(it[0].note, '', reason: '«صاحبي» قرابة مش اسم، مش تتكتب كاسم');
    expect(it[0].needsPerson, isTrue);
  });

  test('454 الاستلاف كمان: قرابة بس = اسم فاضي', () {
    final it = _p('استلفت من اخويا ٣٠٠ جنيه');
    expect(it.length, 1);
    expect(it[0].type, 'borrow');
    expect(it[0].amt, 300);
    expect(it[0].note, '');
    expect(it[0].needsPerson, isTrue);
  });

  test('454 الاسم بعد الفعل بيتاخد زي ما هو', () {
    final it = _p('دوست على المايك سلفت ماجد 200 جنيه');
    expect(it.length, 1);
    expect(it[0].note, 'ماجد');
    expect(it[0].needsPerson, isFalse);
  });
}
