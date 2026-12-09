import 'package:flutter/services.dart';

/// نافذة الصوت بتاعة النظام (ACTION_RECOGNIZE_SPEECH) عن طريق native/voice.
/// بتتستخدم بس لما التعرف جوه التطبيق مش متاح على الجهاز.
/// بترمي PlatformException بكود: no_activity / busy / start_failed / recognizer_error،
/// وMissingPluginException لو الجسر مش متركّب في البناء.
class VoiceIntent {
  static const MethodChannel _ch = MethodChannel('mycash/voice_intent');

  /// أول جملة اتسمعت، أو null لو النافذة اتقفلت من غير كلام.
  static Future<String?> recognize({required String lang, String prompt = ''}) async {
    final r = await _ch.invokeMethod<String>('recognize', <String, dynamic>{
      'lang': lang,
      'prompt': prompt,
    });
    if (r == null) return null;
    final s = r.trim();
    return s.isEmpty ? null : s;
  }
}
