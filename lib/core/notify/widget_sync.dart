import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/cats.dart';
import '../models/models.dart';
import '../util/format.dart';

/// (270) ويدجت الشاشة الرئيسية: التطبيق بيبعت ملخص صغير لجزء أندرويد
/// (صافي النهاردة + آخر عملية) في الجزء اللي الويدجت بيرسمه، والويدجت
/// بيبعتله ضغطة زرار على شكل نص بسيط: voice / add / repeat:<id>.
///
/// كل الاتنين على قناة واحدة `mycash/widget`:
/// - Dart -> native: `summary` (خريطة الأرقام والنصوص الجاهزة للعرض).
/// - native -> Dart: `intent` (اللي اتضغط في الويدجت)، و`take` اللي Dart
///   بينداها أول ما التطبيق يفتح عشان ياخد الضغطة اللي فتحته.
///
/// الأرقام بتتنسّق هنا (نفس money/fmtNum بتاع التطبيق) عشان الويدجت يعرض
/// نفس شكل الأرقام اللي جوه التطبيق، بما فيهم وضع الأرقام العربية.
class WidgetSync {
  static const MethodChannel _ch = MethodChannel('mycash/widget');
  static Timer? _t;
  static bool _inited = false;

  static void init() {
    if (_inited) return;
    _inited = true;
    _ch.setMethodCallHandler((c) async {
      if (c.method == 'intent') {
        final v = c.arguments;
        widgetIntent.value = v is String && v.isNotEmpty ? v : null;
      }
      return null;
    });
  }

  /// الضغطة اللي فتحت التطبيق (لو التطبيق كان مقفول).
  static Future<void> takeAtStart() async {
    try {
      final v = await _ch.invokeMethod<String>('take');
      if (v != null && v.isNotEmpty) widgetIntent.value = v;
    } catch (_) {
      // مفيش جزء أندرويد (تشغيل على سطح المكتب) — عادي
    }
  }

  /// بعد أي تغيير في البيانات: بنجمع البعت في مرة واحدة.
  static void syncSoon(AppData d) {
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 500), () => push(d));
  }

  static Future<void> push(AppData d) async {
    final today = isoDay(DateTime.now());
    num net = 0;
    Tx? last;
    for (final x in d.tx) {
      // (485) التحويل بين المحافظ مابيدخلش في صافي اليوم.
      if (x.date == today && x.type != 'transfer') net += signOf(x.type) * x.amt;
      if (last == null ||
          x.date.compareTo(last.date) > 0 ||
          (x.date == last.date && x.t >= last.t)) {
        last = x;
      }
    }
    final label = last == null
        ? ''
        : (last.payee.isNotEmpty
            ? last.payee
            : (last.cat.isNotEmpty
                ? catLabel(last.cat, d.settings.lang)
                : last.note));
    try {
      await _ch.invokeMethod('summary', <String, dynamic>{
        'netText': fmtNum(net.abs()),
        'netUp': net >= 0,
        'netZero': net == 0,
        'cur': d.settings.cur,
        'hasLast': last != null,
        'lastLabel': label,
        'lastAmtText': last == null ? '' : fmtNum(last.amt),
        'lastId': last?.id ?? '',
      });
    } catch (_) {
      // الويدجت مش موجود أو إحنا مش على أندرويد
    }
  }
}

/// آخر ضغطة من الويدجت: `voice`، `add`، أو `repeat:<id>`.
final ValueNotifier<String?> widgetIntent = ValueNotifier<String?>(null);
