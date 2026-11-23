import 'package:flutter/services.dart';

/// خطوط التطبيق القديم. ضيف الملف باسمه في assets/fonts/ في الريبو وهيتحمّل لوحده.
const Map<String, String> kFontFiles = {
  'PingAR': 'PingAR-Medium.ttf',
  'OmnesAR': 'Omnes-Arabic-Medium.ttf',
  'ArslanWessam': 'Arslan-Wessam-B.ttf',
  'AdobeNaskh': 'AdobeNaskh-Regular.ttf',
  'ArialIOS': 'Arial-IOS15.ttf',
};

/// الخطوط اللي اتحمّلت فعلاً (الملف موجود)
final Set<String> loadedFonts = {};

Future<void> loadAppFonts() async {
  for (final e in kFontFiles.entries) {
    try {
      final loader = FontLoader(e.key)..addFont(rootBundle.load('assets/fonts/${e.value}'));
      await loader.load();
      loadedFonts.add(e.key);
    } catch (_) {
      // الملف مش موجود: عادي
    }
  }
}

/// الخط المستخدم: اللي اخترته لو متاح، وإلا PingAR لو موجود (زي القديم)، وإلا خط الجهاز
String? resolveFont(dynamic chosen) {
  if (chosen is String && chosen == 'system') return null;
  if (chosen is String && loadedFonts.contains(chosen)) return chosen;
  if (loadedFonts.contains('PingAR')) return 'PingAR';
  return null;
}
