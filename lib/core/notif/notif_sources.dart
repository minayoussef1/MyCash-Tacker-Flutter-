import '../models/models.dart';
import '../state/app_state.dart';

/// تطبيق ظهر في الإشعارات.
class NotifApp {
  final String pkg;
  final String name;

  /// أيقونة التطبيق كـ base64 PNG (بترجع من الجانب الأندرويدي للتطبيقات
  /// اللي بتنبّه بس). فاضية = بنرسم حرف بدل الأيقونة.
  final String? icon;

  const NotifApp(this.pkg, this.name, {this.icon});

  Map<String, dynamic> toJson() => {
        'pkg': pkg,
        'name': name,
        if (icon != null && icon!.isNotEmpty) 'icon': icon,
      };

  static NotifApp? fromJson(Map<String, dynamic> j) {
    final pkg = '${j['pkg'] ?? ''}'.trim();
    if (pkg.isEmpty) return null;
    final name = '${j['name'] ?? ''}'.trim();
    final icon = j['icon'] == null ? null : '${j['icon']}';
    return NotifApp(pkg, name.isEmpty ? pkg : name, icon: icon);
  }
}

/// اختيار التطبيقات اللي إشعاراتها تتسجّل.
/// الأساس: كل التطبيقات (كاقتراحات بتتأكد، مش تسجيل تلقائي).
/// لو المستخدم اختار، بنمشي على اختياره بس.
class NotifSources {
  static const String allKey = 'notifAll';
  static const String pickKey = 'notifPkgs';
  static const String seenKey = 'notifSeen';

  /// null = كل التطبيقات.
  static Set<String>? selected(AppData d) {
    if (d.rest[allKey] == true) return null;
    final v = d.rest[pickKey];
    if (v is! List) return null;
    final out = {for (final e in v) '$e'.trim()};
    out.remove('');
    // قائمة فاضية معناها "لسه ماختارش" مش "مفيش حاجة" - عشان ما يتقفلش بالغلط.
    return out.isEmpty ? null : out;
  }

  static bool isAll(AppData d) => selected(d) == null;

  static bool allows(AppData d, String pkg) {
    final s = selected(d);
    if (s == null) return true;
    return s.contains(pkg);
  }

  static void setAll(AppNotifier n) {
    n.setRest(allKey, true);
    n.setRest(pickKey, const <String>[]);
  }

  static void setPicked(AppNotifier n, Iterable<String> pkgs) {
    final list = [for (final p in pkgs) if (p.trim().isNotEmpty) p.trim()];
    n.setRest(allKey, list.isEmpty);
    n.setRest(pickKey, list);
  }

  /// التطبيقات اللي شفناها بتنبّه، الأحدث الأول.
  static List<NotifApp> known(AppData d) {
    final v = d.rest[seenKey];
    if (v is! List) return const [];
    final out = <NotifApp>[];
    for (final e in v) {
      if (e is! Map) continue;
      final a = NotifApp.fromJson(Map<String, dynamic>.from(e));
      if (a != null) out.add(a);
    }
    return out;
  }

  /// دمج اللي وصل جديد مع المحفوظ من غير تكرار، والجديد في الأول.
  static void remember(AppData d, AppNotifier n, List<NotifApp> fresh) {
    if (fresh.isEmpty) return;
    final cur = known(d);
    final byPkg = <String, NotifApp>{};
    for (final a in fresh) {
      byPkg[a.pkg] = a;
    }
    for (final a in cur) {
      final old = byPkg[a.pkg];
      byPkg[a.pkg] = old == null
          ? a
          : NotifApp(a.pkg, old.name.isEmpty ? a.name : old.name,
              icon: old.icon ?? a.icon);
    }
    final list = byPkg.values.toList();
    if (list.length > 60) list.removeRange(60, list.length);
    n.setRest(seenKey, [for (final a in list) a.toJson()]);
  }
}
