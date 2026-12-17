# -*- coding: utf-8 -*-
"""355 (1/3): Tts.speakAndWait + ttsOn default on at boot."""
import io, re

# --- tts.dart
p = 'lib/core/voice/tts.dart'
s = open(p, encoding='utf-8').read()
anchor = u"""  static Future<void> stop() async {"""
assert s.count(anchor) == 1
add = u"""  /// (355) بيتكلم ويرجع بعد ما الكلام يخلص فعلًا (onDone من الجسر).
  /// اللي بعده — فتح المايك — بيعتمد عليها بدل تقدير مدة الكلام.
  static Future<bool> speakAndWait(String text, {String lang = 'ar'}) async {
    if (text.trim().isEmpty) return false;
    try {
      final ok = await _ch
          .invokeMethod<bool>('speakWait', {'text': text, 'lang': lang})
          .timeout(const Duration(seconds: 25), onTimeout: () => false);
      _spokeLast = ok == true;
    } on MissingPluginException {
      _status = TtsStatus.missingBridge;
      _spokeLast = false;
    } catch (_) {
      _spokeLast = false;
    }
    return _spokeLast;
  }

"""
s = s.replace(anchor, add + anchor)
open(p, 'w', encoding='utf-8').write(s)

# --- main.dart: default ttsOn
p = 'lib/main.dart'
s = open(p, encoding='utf-8').read()
old = u"""        appProvider.overrideWith((ref) {
          final n = AppNotifier(widget.data);
          n.runRecurring(); // تسجيل العمليات المتكررة المستحقة
          return n;
        }),"""
assert s.count(old) == 1, s.count(old)
new = u"""        appProvider.overrideWith((ref) {
          final n = AppNotifier(widget.data);
          n.runRecurring(); // تسجيل العمليات المتكررة المستحقة
          // (355) الرد الصوتي بيتشغّل لوحده أول مرة لو المستخدم ما اختارش
          // قبل كده والمحرك فيه صوت عربي. مش متاح = يفضل مقفول بالسبب زي ما هو.
          if (!widget.data.rest.containsKey('ttsOn')) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              unawaited(Tts.check().then((st) {
                if (st == TtsStatus.ok) n.setRest('ttsOn', true);
              }));
            });
          }
          return n;
        }),"""
s = s.replace(old, new)
if u"import 'core/voice/tts.dart';" not in s:
    s = s.replace(u"import 'core/storage/store.dart';",
                  u"import 'core/storage/store.dart';\nimport 'core/voice/tts.dart';")
open(p, 'w', encoding='utf-8').write(s)
print('tts.dart + main.dart patched')
