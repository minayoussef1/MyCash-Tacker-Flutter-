import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// (337) منع لقطات الشاشة.
///
/// من 269 كان ثابت في MainActivity: أي لقطة شاشة كانت بتطلع سودا، ومفيش طريقة
/// تقفله من جوه التطبيق. من 337 بقى مفتاح واحد في الإعدادات (set_secure)
/// مقفول افتراضيًا، والجانب الأندرويدي بيلفّ FLAG_SECURE على النافذة أو بيشيله
/// حسب اللي التطبيق بيبعته على قناة `mycash/priv`.
///
/// الغياب = مقفول: لو المفتاح مش موجود في rest، أو الجانب الأندرويدي مش مركّب،
/// التطبيق بيفضل يقدر يتصوّر عادي.
class ScreenSecure {
  static const MethodChannel _ch = MethodChannel('mycash/priv');

  /// آخر قيمة اتبعتت. build بيتنفّذ كتير، ومش عايزين ندق القناة كل مرة.
  static bool? _sent;

  static Future<void> apply(bool on) async {
    if (_sent == on) return;
    _sent = on;
    try {
      await _ch.invokeMethod<bool>('secure', on);
    } catch (_) {
      // مفيش جانب أندرويد (اختبار، سطح مكتب، أو نسخة من غير جسر priv):
      // مش خطأ، وبنخلي المحاولة الجاية تعيد الإرسال.
      _sent = null;
    }
  }

  /// القيمة المحفوظة في rest: المفتاح الغايب = مقفول.
  static bool of(Map<String, dynamic> rest) => rest['screenSecure'] == true;

  /// للاختبارات بس: تصفير الذاكرة اللي بتمنع تكرار الإرسال.
  @visibleForTesting
  static void resetForTest() => _sent = null;
}
