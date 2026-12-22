import '../models/models.dart';
import 'sms_unread.dart';
import '../state/app_state.dart';
import 'bank_sms.dart';
import 'sms_detect.dart';
import 'bill_sms.dart';
import 'sms_bridge.dart';
import 'sms_ask.dart';
import 'sms_inbox.dart';

/// سحب رسائل البنك من الجانب الأندرويدي وتحويلها لعناصر في قائمة الانتظار.
/// القاعدة الأساسية: مفيش تسجيل تلقائي. الرسالة بتتحوّل لاقتراح،
/// والمستخدم هو اللي بيقول "سجّل" أو "تجاهل".
class SmsAuto {
  static DateTime? _last;

  /// بيسحب ويضيف لقائمة الانتظار. بيرجع عدد العناصر الجديدة.
  /// force = الضغط اليدوي على الزرار (بيتجاهل مفتاح القراءة التلقائية).
  static Future<int> sync(AppData d, AppNotifier n, {bool force = false}) async {
    if (!force && !SmsInbox.isOn(d)) return 0;
    final now = DateTime.now();
    if (_last != null && now.difference(_last!) < const Duration(seconds: 45)) return 0;
    _last = now;
    if (!await SmsBridge.available()) return 0;
    final senders = <String>[for (final s in SmsInbox.sources(d)) s.name];
    if (senders.isEmpty) return 0;
    final msgs = await SmsBridge.messages(senders: senders);
    if (msgs.isEmpty) return 0;
    final banks = <BankSms>[];
    final bills = <BillSms>[];
    // (288) رسائل من مرسل معلن مقدرناش نقراها: كانت بتختفي من غير أثر،
    // فبقى بنسيب آخر 20 منها (مرسل + وقت + أول 120 حرف) عشان المستخدم يشوفها.
    final unread = <Map<String, dynamic>>[];
    for (final m in msgs) {
      final body = '${m['body'] ?? ''}';
      final sender = m['sender'] == null ? null : '${m['sender']}';
      if (body.trim().isEmpty) continue;
      if (sender != null && sender.isNotEmpty) {
        final type = SmsInbox.typeOf(d, sender);
        if (type == null) {
          // (526) مش من مرسل معلن: لو الرسالة شكلها فلوس (مبلغ + عملة)
          // بنسأل المستخدم يضيفه — مش بنتجاهله. وغير كده مبتتخزنش خالص.
          if (GenericSmsParser.looksLikeMoney(body)) {
            SmsAsk.add(n, d, sender, body);
          }
          continue;
        }
        if (type == 'bills') {
          final b = BillSmsParser.parse(body, sender: sender);
          if (b != null) {
            bills.add(b);
          } else {
            // (294) من غير أي نص: المرسل والوقت بس.
            unread.add({
              's': sender,
              't': DateTime.now().millisecondsSinceEpoch,
            });
          }
          continue;
        }
      }
      final b = SmsRoute.parseAuto(body, sender, d);
      if (b != null) {
        banks.add(b);
      } else if (sender != null && sender.isNotEmpty) {
        // (294) من غير أي نص: المرسل والوقت بس.
        unread.add({
          's': sender,
          't': DateTime.now().millisecondsSinceEpoch,
        });
      }
    }
    if (unread.isNotEmpty) SmsUnread.add(n, d, unread);
    var added = 0;
    if (bills.isNotEmpty) added += n.smsAddBills(bills);
    if (banks.isNotEmpty) added += n.smsAdd(banks);
    return added;
  }
}
