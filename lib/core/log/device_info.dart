import 'dart:io';

import 'package:flutter/services.dart';

/// معلومات الجهاز اللي بتتحط مع كل خطأ في السجل: موديل، أندرويد، نسخة التطبيق
/// ورقم البيلد. بتيجي من قناة أندرويد صغيرة (mycash/device) لأن Flutter لوحده
/// مش بيعرف الموديل ولا versionCode. لو الجانب مش مركّب بترجع معلومات عامة
/// بدل ما ترمي.
class DeviceInfo {
  static const MethodChannel _ch = MethodChannel('mycash/device');
  static Map<String, String>? _cache;

  static Future<Map<String, String>> get() async {
    final c = _cache;
    if (c != null) return c;
    Map<String, String> out;
    try {
      final r = await _ch.invokeMethod<Map<dynamic, dynamic>>('info');
      out = {
        for (final e in (r ?? const {}).entries) '${e.key}': '${e.value}',
      };
    } catch (_) {
      out = <String, String>{};
    }
    if (out.isEmpty) {
      out = {
        'device': 'unknown',
        'brand': '',
        'android': Platform.operatingSystemVersion,
        'app': 'unknown',
        'code': '',
      };
    }
    _cache = out;
    return out;
  }

  /// سطر واحد للعرض في السجل: "Pixel 7 · Android 14 · 1.1.0 (1279)"
  static String line(Map<String, String> m) {
    final parts = <String>[];
    final dev = (m['device'] ?? '').trim();
    if (dev.isNotEmpty && dev != 'unknown') parts.add(dev);
    final and = (m['android'] ?? '').trim();
    if (and.isNotEmpty) parts.add(and.startsWith('Android') ? and : 'Android $and');
    final app = (m['app'] ?? '').trim();
    final code = (m['code'] ?? '').trim();
    if (app.isNotEmpty && app != 'unknown') {
      parts.add(code.isEmpty ? app : '$app ($code)');
    }
    return parts.join(' · ');
  }
}
