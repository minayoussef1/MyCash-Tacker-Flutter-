// (449) قواعد القفل والإلغاء: القفل بيحفظ المسودة، والإلغاء محتاج جملة
// كاملة + تأكيد، ومفيش حاجة بتتمسح من غير تأكيد.
//   flutter test test/voice_draft_449_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/logic/voice_draft.dart';
import 'package:mycash/core/logic/voice_logic.dart';

VoiceItem _op(num a) => VoiceItem('expense', 'أكل', a, 'بند$a');

void main() {
  test('449 «اقفل» في نص الكلام مابيضيّعش حاجة', () {
    final d = VoiceDraft()
      ..add(_op(20))
      ..add(_op(35));
    expect(voiceCmdOf('اقفل'), VoiceCmd.close);
    d.close();
    expect(d.count, 2, reason: 'القفل مش إلغاء');
    // فتح تاني: المسودة زي ما هي
    expect(d.items.map((x) => x.amt), [20, 35]);
  });

  test('449 الأوامر: خلاص ≠ حفظ ≠ قفل ≠ لا', () {
    expect(voiceCmdOf('خلاص'), VoiceCmd.endDictation);
    expect(voiceCmdOf('احفظ'), VoiceCmd.save);
    expect(voiceCmdOf('اقفل'), VoiceCmd.close);
    expect(voiceCmdOf('لأ'), VoiceCmd.confirmNo);
    expect(voiceCmdOf('لا'), VoiceCmd.confirmNo);
    // جملة عملية مش أمر
    expect(voiceCmdOf('اشتريت ب 20 جنيه اكل'), VoiceCmd.none);
  });

  test('449 الإلغاء: الجملة الكاملة بس اللي بتسلّح السؤال', () {
    expect(voiceCmdOf('إلغاء الحفظ'), VoiceCmd.discardAsk);
    expect(voiceCmdOf('إلغاء'), VoiceCmd.none);
    expect(voiceCmdOf('الغي'), VoiceCmd.none);
    expect(voiceCmdOf('اقفل'), VoiceCmd.close, reason: 'القفل مش تأكيد إلغاء');

    final d = VoiceDraft()..add(_op(20));
    d.askDiscard();
    expect(d.discardArmed, isTrue);
    expect(d.count, 1, reason: 'السؤال لسه، مفيش مسح');
  });

  test('449 «لأ» على سؤال الإلغاء: المسودة تفضل', () {
    final d = VoiceDraft()
      ..add(_op(20))
      ..askDiscard()
      ..cancelDiscard();
    expect(d.discardArmed, isFalse);
    expect(d.count, 1);
  });

  test('449 التأكيد هو الطريقة الوحيدة للمسح', () {
    final d = VoiceDraft()..add(_op(20));
    // من غير تسليح: مفيش مسح
    d.confirmDiscard();
    expect(d.count, 1);
    // بالتسليح والتأكيد: مسح
    d.askDiscard();
    d.confirmDiscard();
    expect(d.isEmpty, isTrue);
    expect(d.discardArmed, isFalse);
  });

  test('449 ✕ بيشيل صف واحد بس', () {
    final d = VoiceDraft()
      ..add(_op(20))
      ..add(_op(35))
      ..add(_op(40));
    d.removeAt(1);
    expect(d.items.map((x) => x.amt), [20, 40]);
  });

  test('449 بعد الحفظ المسودة بتتفضى', () {
    final d = VoiceDraft()..add(_op(20));
    d.clearAfterSave();
    expect(d.isEmpty, isTrue);
  });
}
