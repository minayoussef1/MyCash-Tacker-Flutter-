import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/logic/voice_logic.dart';
import 'package:mycash/core/voice/tts.dart';

/// (355) الرد الصوتي: العقد بين الدارت والجسر.
///
/// الجسر نفسه (Kotlin) بيتأكد على الجهاز؛ اللي بنقدر نثبته هنا هو إن الدارت
/// بيبلّغ صح: صحيح = اتكلم، غلط = مسكتش، وقناة ناقصة = missingBridge.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const ch = MethodChannel('mycash/tts');

  void answer(Future<Object?> Function(MethodCall call) f) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, (c) async => f(c));
  }

  setUp(() {
    Tts.resetForTests();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, null);
  });

  test('355 speakAndWait بترجع true لما الجسر يقول اتكلم', () async {
    var waited = false;
    answer((c) async {
      if (c.method == 'speakWait') {
        waited = true;
        return true;
      }
      return null;
    });
    final ok = await Tts.speakAndWait('تمام، ضفت ٥٠ جنيه');
    expect(waited, isTrue);
    expect(ok, isTrue);
    expect(Tts.spokeLast, isTrue);
  });

  test('355 speakAndWait بترجع false لما الكلام مخرجش', () async {
    answer((c) async => c.method == 'speakWait' ? false : null);
    final ok = await Tts.speakAndWait('جملة');
    expect(ok, isFalse);
    expect(Tts.spokeLast, isFalse);
  });

  test('355 نص فاضي مايتكلمش أصلاً', () async {
    var called = false;
    answer((c) async {
      called = true;
      return true;
    });
    expect(await Tts.speakAndWait('   '), isFalse);
    expect(called, isFalse);
  });

  test('355 قناة ناقصة = missingBridge مش استثناء', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ch, (c) async => throw MissingPluginException());
    expect(await Tts.speakAndWait('جملة'), isFalse);
    expect(Tts.status, TtsStatus.missingBridge);
    expect(await Tts.speak('جملة'), isFalse);
    expect(Tts.spokeLast, isFalse);
  });

  test('355 speak بترجع false زي ما الجسر قال (محرك مش جاهز)', () async {
    answer((c) async => c.method == 'speak' ? false : null);
    expect(await Tts.speak('جملة'), isFalse);
    expect(Tts.spokeLast, isFalse);
  });

  test('355 الجملة اللي بتتقال موجودة في العربي والإنجليزي', () {
    for (final lang in <String>['ar', 'en']) {
      final tr = Tr(lang);
      for (final k in <String>[
        'voice_ok',
        'voice_more',
        'voice_ask_save',
        'voice_cancelled',
        'voice_not_heard',
        'voice_not_entry',
      ]) {
        final v = tr.t(k);
        expect(v, isNotEmpty, reason: '$k فاضي في $lang');
        expect(v == k, isFalse, reason: '$k رجع المفتاح نفسه في $lang');
      }
    }
  });

  group('355 كلمات التأكيد والنفي', () {
    test('آه بأشكالها = تأكيد', () {
      for (final w in <String>['آه', 'أيوه', 'ايوه', 'تمام', 'ماشي', 'أكيد', 'yes', 'ok', 'Yeah']) {
        expect(voiceAnswer(w), VoiceAnswer.yes, reason: w);
      }
    });

    test('لا بأشكالها = نفي', () {
      for (final w in <String>['لا', 'لأ', 'خلاص', 'لغى', 'الغي', 'اقفل', 'قفل', 'no', 'cancel']) {
        expect(voiceAnswer(w), VoiceAnswer.no, reason: w);
      }
    });

    test('جملة عملية مش رد', () {
      expect(voiceAnswer('لا قهوة ٢٥'), VoiceAnswer.none);
      expect(voiceAnswer('صرفت خمسين على الأكل'), VoiceAnswer.none);
      expect(voiceAnswer(''), VoiceAnswer.none);
    });

    test('جملة من كلمتين فيها الرد بتتحسب', () {
      expect(voiceAnswer('أيوه خلاص'), VoiceAnswer.yes);
      expect(voiceAnswer('لا خلاص'), VoiceAnswer.no);
    });
  });
}
