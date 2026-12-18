// (449) محلل الكلام: «واحد» قبل رقم حقيقي مش مبلغ، وخضار بندها أكل.
//   flutter test test/voice_parse_449_test.dart
//
// لسه مفتوح: اسم الشخص في السلفة بيطلع «واحد جنيه» بدل «عماد» في جملة
// فيها «صاحبي» قبل المبلغ — مش متغطي هنا عن قصد لحد ما يتصلح.
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/voice_logic.dart';
import 'package:mycash/core/models/models.dart';

const _w = [Wallet(id: 'w1', name: 'كاش', open: 5000)];

List<VoiceItem> _p(String s) => parseVoice(s, _w, 'ar')?.items ?? const [];

void main() {
  test('449 جملة فيها عمليتين: بندين بمبلغين صح', () {
    final it = _p('اشتريت ب 20 جنيه خضار وسلفت واحد صاحبي 1000 جنيه اسمه عماد واشتريت');
    expect(it.length, 2, reason: 'كانت بتطلع 3 بنود غلط');
    expect(it[0].type, 'expense');
    expect(it[0].amt, 20);
    expect(it[0].cat, 'أكل');
    expect(it[1].type, 'loan');
    expect(it[1].amt, 1000, reason: '«واحد» كانت بتتحسب مبلغ 1');
    expect(it[1].cat, 'الديون');
  });

  test('449 «واحد» لوحدها مبلغ عادي', () {
    final it = _p('اشتريت واحد قهوة بـ20 جنيه');
    expect(it.length, 1);
    expect(it[0].amt, 20);
  });

  test('449 «واحد وعشرين» عدد مركب مش شخص', () {
    final it = _p('دفعت واحد وعشرين جنيه مواصلات');
    expect(it.length, 1);
    expect(it[0].amt, 21);
  });

  test('449 سلفة باسم صريح: النوع والمبلغ والبند', () {
    final it = _p('سلفت عماد 1000 جنيه');
    expect(it.length, 1);
    expect(it[0].type, 'loan');
    expect(it[0].amt, 1000);
    expect(it[0].cat, 'الديون');
    expect(it[0].needsPerson, isFalse);
  });

  test('449 خضار بقت أكل', () {
    final it = _p('اشتريت ب 20 جنيه خضار');
    expect(it.single.cat, 'أكل');
  });
}
