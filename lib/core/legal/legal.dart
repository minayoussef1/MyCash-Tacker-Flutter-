import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// إصدار الوثائق القانونية (سياسة الخصوصية + شروط الاستخدام).
/// لما النص يتغيّر بشكل مؤثر بنرفع الرقم ده، وأول فتح بعده التطبيق بيطلب
/// الموافقة تاني. لازم يطابق الإصدار المكتوب في النصوص نفسها.
const String legalVersion = '1';

/// النسخة المنشورة على الويب — نفس نص النسخة اللي جوه التطبيق.
const String legalPrivacyUrl =
    'https://files.instinct.com/xie93ocdv6s9-my-cash-privacy-policy-and-terms';
const String legalTermsUrl =
    'https://files.instinct.com/xie93ocdv6s9-my-cash-privacy-policy-and-terms/terms';

/// عناوين الوثيقتين بلغة المستخدم.
const Map<String, String> legalPrivacyTitles = {
  'ar': 'سياسة الخصوصية',
  'en': 'Privacy Policy',
  'fr': 'Politique de confidentialité',
  'de': 'Datenschutzerklärung',
  'it': 'Informativa sulla privacy',
  'zh': '隐私政策',
  'ja': 'プライバシーポリシー',
};

const Map<String, String> legalTermsTitles = {
  'ar': 'شروط الاستخدام',
  'en': 'Terms of Use',
  'fr': "Conditions d'utilisation",
  'de': 'Nutzungsbedingungen',
  'it': "Termini d'uso",
  'zh': '使用条款',
  'ja': '利用規約',
};

/// الموافقة على الوثائق بتتخزن على الجهاز في ملف صغير لوحده
/// (مش جوه بيانات الحساب، عشان تفضل حتى لو المستخدم بدّل البروفايل).
class Legal {
  static Future<File> _file() async {
    final d = await getApplicationDocumentsDirectory();
    return File('${d.path}/legal.json');
  }

  /// إصدار الوثائق اللي المستخدم وافق عليه، أو null لو لسه ماوافقش.
  static Future<String?> acceptedVersion() async {
    try {
      final f = await _file();
      if (!await f.exists()) return null;
      final j = jsonDecode(await f.readAsString());
      if (j is Map && j['v'] != null) return '${j['v']}';
    } catch (_) {}
    return null;
  }

  /// هل المستخدم وافق على الإصدار الحالي؟
  static Future<bool> accepted() async => (await acceptedVersion()) == legalVersion;

  static Future<void> accept() async {
    try {
      final f = await _file();
      await f.writeAsString(
          jsonEncode({'v': legalVersion, 'at': DateTime.now().toIso8601String()}),
          flush: true);
    } catch (_) {}
  }
}
