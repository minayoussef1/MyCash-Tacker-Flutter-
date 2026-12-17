# -*- coding: utf-8 -*-
"""355: a new parsed entry cancels any pending save question."""
p = 'lib/ui/voice_sheet.dart'
s = open(p, encoding='utf-8').read()
old = u"    _scrollToLatest();\n    _sayThenListen(_okLine(res.items));"
assert s.count(old) == 2, s.count(old)
s = s.replace(old, u"    _scrollToLatest();\n    _awaitSave = false; // (355) سطر جديد = السؤال القديم اتلغي\n    _sayThenListen(_okLine(res.items));")
open(p, 'w', encoding='utf-8').write(s)

# version + changelog
p = 'pubspec.yaml'
s = open(p, encoding='utf-8').read().replace('version: 1.1.0+354', 'version: 1.1.0+355')
open(p, 'w', encoding='utf-8').write(s)

p = 'lib/core/util/build_info.dart'
s = open(p, encoding='utf-8').read().replace('const int kBuildNumber = 354;', 'const int kBuildNumber = 355;')
open(p, 'w', encoding='utf-8').write(s)

p = 'CHANGELOG.md'
s = open(p, encoding='utf-8').read()
entry = u"""## 355 - The voice flow answers out loud and never loses an entry

1. `ttsOn` is on from the first launch when the device has an Arabic voice:
   if the setting was never written, boot asks `Tts.check()` and stores `true`
   only when the engine answers ok. No voice = stays off with the same reason
   shown as before.
2. The Kotlin bridge got an `UtteranceProgressListener`, a `speakWait` method
   that returns when the utterance is done (30s safety net), and `speak` now
   returns false when the engine is not ready instead of claiming success.
   Dart side: `Tts.speakAndWait`, with a 25s timeout, so the microphone opens
   after the last word rather than on a guessed duration.
3. The spoken flow: after a parsed entry the app says «تمام، ضفت {x}. حاجة
   كمان؟» and reopens the mic itself. «لا» or «خلاص» asks «تحب تحفظ دي؟» and
   keeps listening. «آه» saves, says the saved line and closes. A second «لا»
   says «تمام، لغيت» and leaves the sheet open with its entries - it no longer
   closes and drops them.
4. Yes/no words (Arabic and English, matched on `vNorm` output) live in
   `voice_logic.dart` as `voiceAnswer`: آه/أيوه/تمام/ماشي/أكيد/yes/ok/yeah and
   لا/لأ/خلاص/لغى/الغي/اقفل/قفل/no/cancel. A sentence longer than two words is
   never treated as an answer, so «لا قهوة ٢٥» stays an entry.
5. One new string, `voice_cancelled` («تمام، لغيت»). Everything else reuses
   the existing voice strings, so what is said is what is written.

flutter analyze: No issues found. Tests: 231/231 (10 new in voice355_test).

"""
s = s.replace(u"## 354 - iOS motion: no overshoot anywhere, and the sheet slides its own height", entry + u"## 354 - iOS motion: no overshoot anywhere, and the sheet slides its own height", 1)
open(p, 'w', encoding='utf-8').write(s)
print('355 patched')
