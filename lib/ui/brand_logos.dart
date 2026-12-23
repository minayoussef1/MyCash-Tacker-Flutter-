// (529bf) لوجوهات البنوك والمحافظ: ملفات PNG حقيقية في assets/brands/.
// الخريطة بالمُعرِّف (id) اللي في جدول الحسابات، واللي مالهوش لوجو بيرجع
// null فالصف بيرسم الأيقونة المرسومة زي ما هي.
import '../core/data/accounts_data.dart';

/// المعرّفات اللي عندها ملف لوجو فعلًا.
const Set<String> kBrandWithLogo = {
  'voda', 'insta', 'orng', 'etis', 'we',
  'nbe', 'misr', 'cib', 'qnb', 'cairo', 'alex', 'aaib', 'hsbc', 'fab',
  'enbd', 'hdb', 'faisal', 'adib', 'nbk',
  'rajhi', 'snb', 'riyad', 'alinma', 'adcb', 'mashreq', 'dib',
  'chase', 'bofa',
};

/// مسار اللوجو لمعرّف، أو null لو مفيش.
String? brandAsset(String? id) =>
    (id != null && kBrandWithLogo.contains(id)) ? 'assets/brands/$id.png' : null;

/// اسم محفظة/حساب → معرّف البنك، من جدول البلدان (عربي أو إنجليزي).
String? brandIdForName(String name) {
  final k = name.trim().toLowerCase();
  if (k.isEmpty) return null;
  for (final c in kAccCountries) {
    for (final it in [...c.wallets, ...c.banks]) {
      if (it.nameAr.trim().toLowerCase() == k ||
          it.nameEn.trim().toLowerCase() == k) {
        return it.id;
      }
    }
  }
  // مطابقة جزئية: «فودافون كاش» جوه اسم أطول، أو العكس.
  for (final c in kAccCountries) {
    for (final it in [...c.wallets, ...c.banks]) {
      final ar = it.nameAr.trim().toLowerCase();
      final en = it.nameEn.trim().toLowerCase();
      if (ar.isNotEmpty && (k.contains(ar) || ar.contains(k))) return it.id;
      if (en.isNotEmpty && en.length > 3 && k.contains(en)) return it.id;
    }
  }
  return null;
}

/// مسار اللوجو لمحفظة بالاسم (أو null).
String? brandAssetForName(String name) => brandAsset(brandIdForName(name));
