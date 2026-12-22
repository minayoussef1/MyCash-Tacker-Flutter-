import '../models/models.dart';
import '../state/app_state.dart';

/// (526) مرسل مش معلن بيبعت رسايل شكلها فلوس.
///
/// القاعدة: بنسأل المستخدم يضيفه، بدل ما نتجاهله في صمت. والخصوصية الأول:
///  - الرسالة اللي شكلها فلوس: بنحفظ المرسل + الوقت + أول ٨٠ حرف بس.
///  - أي رسالة مش شكلها فلوس: مبتتخزنش خالص — لا نص ولا مرسل.
///  - حد أقصى ١٠ اقتراحات، ولو المرسل موجود قبل كده مبنكررهوش.
class SmsAsk {
  static const key = 'smsAsk';
  static const int max = 10;
  static const int bodyMax = 80;

  static List<Map<String, dynamic>> all(AppData d) {
    final v = d.rest[key];
    if (v is! List) return <Map<String, dynamic>>[];
    final out = <Map<String, dynamic>>[];
    for (final e in v) {
      if (e is! Map) continue;
      final m = Map<String, dynamic>.from(e);
      if ('${m['s'] ?? ''}'.trim().isEmpty) continue;
      out.add(m);
    }
    return out;
  }

  /// بيضيف اقتراح لمرسل جديد. بيرجع true لو اتضاف فعلاً.
  static bool add(AppNotifier n, AppData d, String sender, String body) {
    final s = sender.trim();
    if (s.isEmpty) return false;
    final list = all(d);
    for (final e in list) {
      if ('${e['s'] ?? ''}'.toUpperCase() == s.toUpperCase()) return false;
    }
    final b = body.trim();
    list.insert(0, {
      's': s,
      't': DateTime.now().millisecondsSinceEpoch,
      'b': b.length > bodyMax ? b.substring(0, bodyMax) : b,
    });
    if (list.length > max) list.removeRange(max, list.length);
    n.setRest(key, list);
    return true;
  }

  static void drop(AppNotifier n, AppData d, String sender) {
    final list = all(d)
      ..removeWhere((e) =>
          '${e['s'] ?? ''}'.toUpperCase() == sender.trim().toUpperCase());
    n.setRest(key, list);
  }

  static void clear(AppNotifier n) => n.setRest(key, const <dynamic>[]);
}
