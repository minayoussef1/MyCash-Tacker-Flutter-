import '../state/app_state.dart';
import '../models/models.dart';

/// (288) رسائل من مرسل بنك/فاتورة معروف، لكن المحلّل مقدرش يقراها.
/// (294) بنسيب آخر 20 منها بس: المرسل والوقت. نص الرسالة مش بيتحفظ خالص.
/// بتتمسح مع «امسح كل البيانات» لأنها جوه rest، وبتتمسح لوحدها من الشاشة.
class SmsUnread {
  static const key = 'smsUnread';
  static const max = 20;

  static List<Map<String, dynamic>> all(AppData d) {
    final v = d.rest[key];
    if (v is! List) return const [];
    final out = <Map<String, dynamic>>[];
    for (final e in v) {
      if (e is! Map) continue;
      final m = Map<String, dynamic>.from(e);
      if ('${m['s'] ?? ''}'.isEmpty) continue;
      out.add(m);
    }
    return out;
  }

  static void add(AppNotifier n, AppData d, List<Map<String, dynamic>> fresh) {
    if (fresh.isEmpty) return;
    final list = [...fresh, ...all(d)];
    if (list.length > max) list.removeRange(max, list.length);
    n.setRest(key, list);
  }

  static void drop(AppNotifier n, AppData d, int at) {
    final list = all(d);
    if (at < 0 || at >= list.length) return;
    list.removeAt(at);
    n.setRest(key, list);
  }

  static void clear(AppNotifier n) => n.setRest(key, const <dynamic>[]);
}
