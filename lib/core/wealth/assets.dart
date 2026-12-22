import '../state/app_state.dart';
import '../models/models.dart';

/// (529l) الأصول: ثمانية أنواع بقيمة واحدة لكل نوع، محفوظة في `rest` زي بقية
/// الإعدادات الخفيفة — مفيش جدول جديد ومفيش هجرة للبيانات.
///
/// القيمة بالعملة الأساسية اللي في الإعدادات. الأصل نفسه مالوش عملة (الشكل
/// اللي اتوافق عليه مفيهوش عملة للأصل)، فقاعدة «الأجنبي من غير سعر بيتساب
/// برة» بتخص الحسابات مش الأصول.
class WealthAssets {
  static const key = 'assets';

  /// (m) آخر صافي ثروة اتسجل في كل شهر — بيتكتب لما الشاشة تتفتح أول مرة في
  /// الشهر. مفيش أي رقم بيتخترع: الشهر اللي مالهوش سجل مالهوش سطر.
  static const snapKey = 'wealthMonths';
  static const snapMax = 24;

  static const kinds = <(String, String)>[
    ('gold', 'a_gold'),
    ('silver', 'a_silver'),
    ('stocks', 'a_stocks'),
    ('fund', 'a_fund'),
    ('lent', 'a_lent'),
    ('goods', 'a_goods'),
    ('property', 'a_property'),
    ('personal', 'a_personal'),
  ];

  static Map<String, num> all(AppData d) {
    final v = d.rest[key];
    final out = <String, num>{};
    if (v is! Map) return out;
    for (final k in kinds) {
      final raw = v[k.$1];
      final n = raw is num ? raw : num.tryParse('$raw');
      if (n != null && n != 0) out[k.$1] = n;
    }
    return out;
  }

  static num total(AppData d) =>
      all(d).values.fold<num>(0, (a, b) => a + b);

  static num valueOf(AppData d, String kind) => all(d)[kind] ?? 0;

  static void set(AppNotifier n, AppData d, String kind, num v) {
    final next = {...all(d)};
    if (v == 0) {
      next.remove(kind);
    } else {
      next[kind] = v;
    }
    n.setRest(key, next);
  }

  /// مفتاح الشهر: 2026-12
  static String monthKey(DateTime x) =>
      '${x.year}-${x.month.toString().padLeft(2, '0')}';

  static List<Map<String, dynamic>> months(AppData d) {
    final v = d.rest[snapKey];
    if (v is! List) return const [];
    return [
      for (final e in v)
        if (e is Map) Map<String, dynamic>.from(e)
    ];
  }

  /// آخر صافي مسجل في شهر قبل الشهر الحالي — أو null لو مفيش.
  static num? lastMonthNet(AppData d, DateTime now) {
    final cur = monthKey(now);
    num? out;
    for (final e in months(d)) {
      final m = '${e['m'] ?? ''}';
      if (m.isEmpty || m.compareTo(cur) >= 0) continue;
      out = e['net'] is num ? e['net'] as num : null;
    }
    return out;
  }

  /// بيسجل صافي الشهر الحالي لو لسه مالوش سجل. مابيعدّلش سجل موجود.
  static void snap(AppNotifier n, AppData d, DateTime now, num net) {
    final cur = monthKey(now);
    final list = months(d);
    if (list.any((e) => '${e['m'] ?? ''}' == cur)) return;
    final next = [...list, {'m': cur, 'net': net}];
    if (next.length > snapMax) next.removeRange(0, next.length - snapMax);
    n.setRest(snapKey, next);
  }
}
