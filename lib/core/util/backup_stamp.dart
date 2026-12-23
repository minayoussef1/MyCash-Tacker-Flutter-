import '../i18n/names.dart';
import 'format.dart';

/// (358) ختم آخر نسخة احتياطية: بقى timestamp كامل (تاريخ + وقت) بدل يوم بس.
/// كل مواضع الكتابة بتستخدم الدالة دي عشان الشكل يفضل واحد.
String backupStampNow([DateTime? now]) =>
    (now ?? DateTime.now()).toIso8601String();

/// هل الختم فيه وقت؟ القيم القديمة (قبل 358) كانت `isoDay` = 'yyyy-mm-dd'
/// من غير 'T'، فبتتعرض من غير وقت — وده الترحيل: مفيش أي كتابة على الداتا.
bool backupStampHasTime(String raw) => raw.contains('T');

/// نص «آخر نسخة»: «امبارح 9:40 م» للختم الجديد، و«امبارح» أو «15 ديسمبر»
/// للختم القديم اللي اتخزن قبل 358. القيمة اللي مش مفهومة بترجع زي ما هي
/// (زي سلوك 357) بدل ما تختفي.
String backupWhenLabel(String? raw, String Function(String) t, String lang,
    {DateTime? now}) {
  if (raw == null || raw.isEmpty) return t('bk_never');
  final dt = DateTime.tryParse(raw);
  if (dt == null) return raw;
  final local = dt.toLocal();
  final n = (now ?? DateTime.now()).toLocal();
  final String day;
  if (_sameDay(local, n)) {
    day = t('today');
  } else if (_sameDay(local, n.subtract(const Duration(days: 1)))) {
    day = t('yesterday');
  } else {
    day = d2a('${local.day} ${monthNames(lang)[local.month - 1]}');
  }
  if (!backupStampHasTime(raw)) return day;
  final h24 = local.hour;
  final h = h24 % 12 == 0 ? 12 : h24 % 12;
  final m = local.minute.toString().padLeft(2, '0');
  return d2a('$day $h:$m ${h24 < 12 ? t('time_am') : t('time_pm')}');
}

/// (498) تاريخ + وقت كامل لصفوف النسخ: «١٧ ديسمبر ٢٠٢٦، ٥:٠٦ م».
///
/// مش تنسيق جديد: نفس أجزاء التطبيق (monthNames + d2a + clockLabel) اللي
/// wallets_screen وباقي الشاشات بتستخدمها. السبب إن الشكل القديم
/// «2026-12-17 17:06» كان بيتقري مقلوب في نص RTL («17:06 2026-12-17»).
String backupFullWhen(String iso, String lang) {
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return iso;
  final date = d2a('${d.day} ${monthNames(lang)[d.month - 1]} ${d.year}');
  final sep = lang == 'ar' ? '، ' : ', ';
  return '$date$sep${clockLabel(d.millisecondsSinceEpoch, ar: lang == 'ar', lang: lang)}';
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
