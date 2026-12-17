# -*- coding: utf-8 -*-
p = 'test/voice355_test.dart'
s = open(p, encoding='utf-8').read()
add = u"""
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
"""
s = s.rstrip()
assert s.endswith('}')
s = s[:-1] + add
s = s.replace(u"import 'package:mycash/core/voice/tts.dart';",
              u"import 'package:mycash/core/logic/voice_logic.dart';\nimport 'package:mycash/core/voice/tts.dart';")
open(p, 'w', encoding='utf-8').write(s)
print('tests extended')
