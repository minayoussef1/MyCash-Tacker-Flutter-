import 'package:flutter/services.dart';

import 'bank_sms.dart';

/// قناة اختيارية للجانب الأندرويدي. لو الجانب ده مش موجود (زي دلوقتي)
/// بترجع فاضي والتطبيق بيكمل عادي من غير أي كراش.
class SmsBridge {
  static const MethodChannel _ch = MethodChannel('mycash/bank_sms');

  static Future<bool> available() async {
    try {
      final v = await _ch.invokeMethod<bool>('available');
      return v == true;
    } catch (_) {
      return false;
    }
  }

  /// بتسحب الرسائل اللي الجانب الأندرويدي حطها في الطابور.
  static Future<List<BankSms>> drain() async {
    try {
      final r = await _ch.invokeMethod<List<dynamic>>('drain');
      if (r == null) return const [];
      final out = <BankSms>[];
      for (final e in r) {
        if (e is Map) {
          final b = BankSmsParser.parse(
            '${e['body'] ?? ''}',
            sender: e['sender'] == null ? null : '${e['sender']}',
          );
          if (b != null) out.add(b);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }
}
