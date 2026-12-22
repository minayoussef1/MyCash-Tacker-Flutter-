import 'package:flutter/services.dart';

import 'bank_sms.dart';

/// قناة الجانب الأندرويدي. لو الجانب ده مش موجود (نسخة أقدم أو بلاتفورم تاني)
/// بترجع فاضي والتطبيق بيكمل عادي من غير أي كراش.
class SmsBridge {
  static const MethodChannel _ch = MethodChannel('mycash/bank_sms');

  /// هل الجانب الأندرويدي موجود وعنده إذن قراءة الرسائل؟
  static Future<bool> available() async {
    try {
      final v = await _ch.invokeMethod<bool>('available');
      return v == true;
    } catch (_) {
      return false;
    }
  }

  /// بيطلب إذن قراءة/استقبال الرسائل. بيرجع true لو الطلب اتبعت،
  /// والنتيجة الحقيقية بتتعرف من available() بعد ما المستخدم يرد.
  static Future<bool> request() async {
    try {
      final v = await _ch.invokeMethod<bool>('request');
      return v == true;
    } catch (_) {
      return false;
    }
  }

  /// الرسائل الخام من المرسلين المعلنين (الطابور + صندوق الوارد).
  static Future<List<Map<String, dynamic>>> messages(
      {List<String> senders = const []}) async {
    try {
      final r = await _ch.invokeMethod<List<dynamic>>('drain', {'senders': senders});
      if (r == null) return const [];
      final out = <Map<String, dynamic>>[];
      for (final e in r) {
        if (e is Map) out.add(Map<String, dynamic>.from(e));
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// (527) مسح أول تشغيل: مرة واحدة، بسقف، وبموافقة المستخدم.
  static Future<List<Map<String, dynamic>>> scan({
    List<String> senders = const [],
    int days = 365,
    int max = 1500,
    int perSender = 200,
  }) async {
    try {
      final r = await _ch.invokeMethod<List<dynamic>>('scan', {
        'senders': senders,
        'days': days,
        'max': max,
        'perSender': perSender,
      });
      if (r == null) return const [];
      final out = <Map<String, dynamic>>[];
      for (final e in r) {
        if (e is Map) out.add(Map<String, dynamic>.from(e));
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// نفس الرسائل بعد ما تتحوّل لحركات بنك.
  static Future<List<BankSms>> drain({List<String> senders = const []}) async {
    final out = <BankSms>[];
    for (final e in await messages(senders: senders)) {
      final b = BankSmsParser.parse(
        '${e['body'] ?? ''}',
        sender: e['sender'] == null ? null : '${e['sender']}',
      );
      if (b != null) out.add(b);
    }
    return out;
  }
}
