import '../models/models.dart';
import 'sms_inbox.dart';
import '../state/app_state.dart';

/// (526) مرسل مش معلن بيبعت رسايل شكلها فلوس.
///
/// القاعدة: بنسأل المستخدم يضيفه، بدل ما نتجاهله في صمت. والخصوصية الأول:
///  - الرسالة اللي شكلها فلوس: بنحفظ المرسل + الوقت + أول ٨٠ حرف بس.
///  - أي رسالة مش شكلها فلوس: مبتتخزنش خالص — لا نص ولا مرسل.
///  - حد أقصى ١٠ اقتراحات، ولو المرسل موجود قبل كده مبنكررهوش.
class SmsAsk {
  static const key = 'smsAsk';

  /// (549) المرسلين اللي المستخدم قال «تجاهل» عليهم. مش بيرجعوا تاني خالص،
  /// حتى لو وصلت منهم رسالة جديدة — ده معنى التجاهل.
  static const skipKey = 'smsAskSkip';
  static const int max = 10;
  static const int bodyMax = 80;

  /// (549) اللي على الشاشة: الاقتراحات ما عدا المتجاهَلين، وما عدا أي مرسل
  /// بقى متسجل كمصدر من طريق تاني — الصف بيفضل موجود بس طول ما فيه رقم
  /// متلقط ومش متسجل.
  static List<Map<String, dynamic>> all(AppData d) {
    final sk = skipped(d);
    final known = {
      for (final src in SmsInbox.sources(d)) src.name.trim().toUpperCase()
    };
    return [
      for (final m in _raw(d))
        if (!sk.contains('${m['s'] ?? ''}'.trim().toUpperCase()) &&
            !known.contains('${m['s'] ?? ''}'.trim().toUpperCase()))
          m
    ];
  }

  /// (549) قايمة المتجاهَلين (بحروف كبيرة للمقارنة).
  static Set<String> skipped(AppData d) {
    final v = d.rest[skipKey];
    if (v is! List) return <String>{};
    return {
      for (final e in v)
        if ('$e'.trim().isNotEmpty) '$e'.trim().toUpperCase()
    };
  }

  /// (549) «تجاهل»: المرسل بيتشال من الاقتراحات وبيتسجل في المتجاهَلين،
  /// فمش بيرجع تاني مهما وصلت منه رسايل.
  static void skip(AppNotifier n, AppData d, String sender) {
    final s = sender.trim();
    if (s.isEmpty) return;
    final list = [
      for (final e in (d.rest[skipKey] is List ? d.rest[skipKey] as List : const []))
        '$e'
    ];
    if (!list.any((e) => e.trim().toUpperCase() == s.toUpperCase())) list.add(s);
    n.setRest(skipKey, list);
    drop(n, d, s);
  }

  static List<Map<String, dynamic>> _raw(AppData d) {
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
    // (549) متجاهَل = مفيش سؤال تاني، حتى لو جت رسالة جديدة.
    if (skipped(d).contains(s.toUpperCase())) return false;
    final list = _raw(d);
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
    final list = _raw(d)
      ..removeWhere((e) =>
          '${e['s'] ?? ''}'.toUpperCase() == sender.trim().toUpperCase());
    n.setRest(key, list);
  }

  static void clear(AppNotifier n) {
    n.setRest(key, const <dynamic>[]);
    n.setRest(skipKey, const <dynamic>[]);
  }
}
