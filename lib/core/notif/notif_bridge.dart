import 'package:flutter/services.dart';

/// قناة إشعارات التطبيقات من الجانب الأندرويدي.
/// لو الخدمة مش مفعّلة أو الجانب مش موجود، كل حاجة بترجع فاضي والتطبيق بيكمل
/// عادي من غير أي كراش (زي SmsBridge).
///
/// المهم: الجانب الأندرويدي هو اللي بيقرر يخزّن نص ولا لأ. التطبيق بيبعتله
/// الاختيار (شغال/مقفول + قائمة التطبيقات) وهو بيمشي عليه وهو شغال في الخلفية.
class NotifBridge {
  static const MethodChannel _ch = MethodChannel('mycash/bank_notif');

  /// الخدمة موجودة في البيلد ومفعّلة من إعدادات النظام؟
  static Future<bool> available() async {
    try {
      final v = await _ch.invokeMethod<bool>('available');
      return v == true;
    } catch (_) {
      return false;
    }
  }

  /// بيفتح شاشة "الوصول للإشعارات" في إعدادات أندرويد.
  static Future<bool> request() async {
    try {
      final v = await _ch.invokeMethod<bool>('request');
      return v == true;
    } catch (_) {
      return false;
    }
  }

  /// بيوصّل اختيار المستخدم للخدمة. [picked] فاضية = كل التطبيقات.
  /// [on] = false معناها الخدمة بتمسح أي حاجة مخزّنة على طول.
  static Future<void> configure(bool on, Iterable<String>? picked) async {
    try {
      await _ch.invokeMethod<bool>('configure', {
        'on': on,
        'picked': picked == null ? null : picked.toList(),
      });
    } catch (_) {
      // الجانب مش موجود: مفيش حاجة نخزّنها أصلاً
    }
  }

  /// مسح كل اللي اتخزن: نصوص الإشعارات وأسماء التطبيقات.
  static Future<void> clear() async {
    try {
      await _ch.invokeMethod<bool>('clear');
    } catch (_) {}
  }

  /// التطبيقات اللي ظهرت (باكدج + اسم بس، من غير أي نص).
  static Future<List<Map<String, dynamic>>> seen() async {
    try {
      final r = await _ch.invokeMethod<List<dynamic>>('seen');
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

  /// الإشعارات اللي اتقرت من آخر مرة: {pkg, app, title, body, at}
  static Future<List<Map<String, dynamic>>> drain() async {
    try {
      final r = await _ch.invokeMethod<List<dynamic>>('drain');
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
}
