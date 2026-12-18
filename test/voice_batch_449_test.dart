// (449) مجموعة صوتية بتتحفظ كلها: العدد اللي الكارت بيقوله هو العدد اللي
// بيتكتب. الشرط في مكان واحد (voiceItemSaves) والرسم والحفظ بيمرّوا عليه.
//   flutter test test/voice_batch_449_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/voice_batch.dart';
import 'package:mycash/core/logic/voice_logic.dart';

const _ops = [
  VoiceItem('loan', 'الديون', 1000, 'عماد'),
  VoiceItem('expense', 'أكل', 20, 'خضار'),
];

void main() {
  test('449 عمليتين: حركتين، بنفس النوع والبند والمبلغ والملاحظة', () {
    final tx = txsFromVoice(_ops,
        walletId: 'w1', now: DateTime(2026, 12, 18, 22, 30));
    expect(tx.length, 2);
    expect(tx[0].type, 'loan');
    expect(tx[0].cat, 'الديون');
    expect(tx[0].amt, 1000);
    expect(tx[0].note, 'عماد');
    expect(tx[1].type, 'expense');
    expect(tx[1].cat, 'أكل');
    expect(tx[1].amt, 20);
    expect(tx[0].date, '2026-12-18');
    expect(tx[0].w, 'w1');
    expect(tx[0].id, isNot(tx[1].id), reason: 'معرّفين مختلفين');
  });

  test('449 اللي مش بيتحفظ بيتشال من الاتنين: صفر مبلغ وسلفة بلا اسم', () {
    final items = [
      ..._ops,
      const VoiceItem('expense', 'أكل', 0, 'حاجة ببلاش'),
      const VoiceItem('loan', 'الديون', 500, '', needsPerson: true),
    ];
    expect(saveableItems(items).length, 2);
    final tx = txsFromVoice(items,
        walletId: 'w1', now: DateTime(2026, 12, 18, 22, 30));
    expect(tx.length, 2, reason: 'العدد لازم يطابق اللي الكارت بيرسمه');
    expect(tx.any((x) => x.amt <= 0), isFalse);
    expect(tx.any((x) => x.type == 'loan' && x.note.isEmpty), isFalse);
  });

  test('449 خمس عمليات: خمس حركات، والعدد اللي بيتقال = اللي بيتكتب', () {
    final items = [
      for (var i = 1; i <= 5; i++) VoiceItem('expense', 'أكل', i * 10, 'بند$i'),
    ];
    final shown = saveableItems(items).length;
    final tx = txsFromVoice(items,
        walletId: 'w1', now: DateTime(2026, 12, 18, 22, 30));
    expect(shown, 5);
    expect(tx.length, shown);
    expect(tx.map((x) => x.amt), [10, 20, 30, 40, 50]);
  });

  test('449 من غير محفظة: الحركة بتتحفظ من غير محفظة', () {
    final tx = txsFromVoice(_ops,
        walletId: '', now: DateTime(2026, 12, 18, 22, 30));
    expect(tx.length, 2);
    expect(tx.first.w, isNull);
  });
}
