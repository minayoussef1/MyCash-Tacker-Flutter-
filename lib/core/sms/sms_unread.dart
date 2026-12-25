import '../i18n/names.dart';
import '../i18n/strings.dart';
import '../state/app_state.dart';
import '../models/models.dart';
import '../util/format.dart';
import 'sms_fail.dart';

/// (288) رسائل من مرسل بنك/فاتورة معروف، لكن المحلّل مقدرش يقراها.
/// (294) بنسيب آخر 20 منها بس: المرسل والوقت. نص الرسالة مش بيتحفظ خالص.
/// بتتمسح مع «امسح كل البيانات» لأنها جوه rest، وبتتمسح لوحدها من الشاشة.
class SmsUnread {
  static const key = 'smsUnread';
  static const max = 20;

  /// (558) أقصى طول للنص اللي بيتحفظ. الرسالة الأصلية بتتعرض لما المستخدم
  /// يدوس على الصف، مش في القايمة — والتخزين محدود عشان `rest` ما يتضخّمش.
  static const int bodyMax = 400;

  /// (559) مفتاح نص الرسالة.
  static const bodyKey = 'b';

  /// (559) اللي بيطلع من الجهاز في أي نسخة: المرسل، الوقت، سبب الفشل.
  /// النص ([bodyKey]) بيفضل على التليفون بس — شوف [Backup.withoutSmsText].
  /// أي مفتاح جديد في الصف لازم يتضاف هنا بقرار صريح، مش بالغلط.
  static const exportKeys = ['s', 't', 'r'];

  /// (558) صف جديد: المرسل، الوقت، **سبب الفشل**، ونص الرسالة عشان تتفتح.
  /// النص مش بيتعرض في القايمة نفسها (شوف `SmsUnreadScreen`).
  static Map<String, dynamic> entry(String sender, String body, String? why) {
    final b = body.trim();
    return {
      's': sender,
      't': DateTime.now().millisecondsSinceEpoch,
      'r': (why == null || why.isEmpty) ? SmsFail.unknown : why,
      bodyKey: b.length > bodyMax ? b.substring(0, bodyMax) : b,
    };
  }

  /// سبب الفشل، ولو الرسالة قديمة (قبل 558) بترجع `unknown` مش بتتكسر.
  static String reasonOf(Map<String, dynamic> m) => SmsFail.of(m);

  /// نص الرسالة الأصلي لو محفوظ (القديمة محفظتهوش).
  static String bodyOf(Map<String, dynamic> m) =>
      '${m[bodyKey] ?? ''}'.trim();

  /// (558) تجميع بالأيام: الأحدث الأول، وكل يوم بيحتفظ بترتيب رسائله.
  static List<(String, List<Map<String, dynamic>>)> byDay(List<Map<String, dynamic>> items) {
    final order = <String>[];
    final map = <String, List<Map<String, dynamic>>>{};
    for (final m in items) {
      final ms = m['t'] is int ? m['t'] as int : int.tryParse('${m['t'] ?? ''}');
      final day = isoDay(ms == null
          ? DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.fromMillisecondsSinceEpoch(ms));
      if (!map.containsKey(day)) order.add(day);
      (map[day] ??= []).add(m);
    }
    order.sort((a, b) => b.compareTo(a));
    return [for (final k in order) (k, map[k]!)];
  }

  /// عنوان اليوم زي شاشة السجل: «النهارده — الأربعاء، ٢٥ ديسمبر»،
  /// «امبارح — …»، وبعد كده التاريخ.
  static String dayLabel(Tr tr, String iso, DateTime now) {
    final d = DateTime.parse(iso);
    final lang = tr.lang;
    final wd = wdNames(lang)[d.weekday - 1];
    final mo = monthNames(lang)[d.month - 1];
    final date = d.year == now.year
        ? '${d2a(d.day)} $mo'
        : '${d2a(d.day)} $mo ${d2a(d.year)}';
    final full = '$wd${tr.isAr ? '، ' : ', '}$date';
    if (iso == isoDay(now)) return '${tr.t('log_today')} — $full';
    if (iso == isoDay(now.subtract(const Duration(days: 1)))) {
      return '${tr.t('log_yesterday')} — $full';
    }
    return tr.isAr ? '${d2a(d.day)} $mo ${d2a(d.year)}' : full;
  }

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
