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

/// (336) ترتيب خطوط الموك نفسه: على الآيفون العربي بيتحل على SF Arabic،
/// وأي منصة تانية بتنزل على IBM Plex Sans Arabic قبل Cairo.
const kMockFontFallback = <String>['SF Arabic', 'IBM Plex Sans Arabic', 'Cairo'];

/// الخط المستخدم: اللي اخترته لو متاح، وإلا PingAR لو موجود (زي القديم)، وإلا خط الجهاز
String? resolveFont(dynamic chosen) {
  if (chosen is String && chosen == 'system') return null;
  if (chosen is String && loadedFonts.contains(chosen)) return chosen;
  // (336) مفيش Cairo مفروض: الموك بياخد خط النظام، فالافتراضي بقى null
  // (آيفون: SF Arabic، وأي منصة تانية: IBM Plex Sans Arabic من الـfallback).
  // اللي اختار خط بنفسه من المظهر بيفضل على اختياره.
  return null;
}

/// (336) خط الـPDF: الملف المصدَّر لازم خط عربي مضمّن، مش خط النظام — pdf
/// بيرجع لـHelvetica اللي مفيهاش عربي لو مفيش عيلة مسجّلة. فالـPDF بيفضل
/// على اختيار المستخدم، وإلا Cairo/PingAR، وإلا أول خط عربي متاح.
String? resolvePdfFont(dynamic chosen) {
  if (chosen is String && loadedFonts.contains(chosen)) return chosen;
  for (final f in const ['PingAR', 'ArialIOS', 'AdobeNaskh', 'OmnesAR']) {
    if (loadedFonts.contains(f)) return f;
  }
  return null;
}
