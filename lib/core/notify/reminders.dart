import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../i18n/strings.dart';
import '../logic/commit_logic.dart';
import '../logic/debt_logic.dart';
import '../logic/plan_logic.dart';
import '../models/models.dart';
import '../util/format.dart';

/// وجهة بتتفتح لما تدوس على إشعار (to, ref). الـ Shell بيسمعها.
final ValueNotifier<(String, String)?> remRoute = ValueNotifier(null);

class RemPrefs {
  final bool on, daily, due;
  final String time;
  const RemPrefs(this.on, this.daily, this.due, this.time);

  factory RemPrefs.from(Map<String, dynamic> rest) {
    final v = rest['rem'];
    final m = v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    return RemPrefs(
      m['on'] == true,
      m['daily'] != false,
      m['due'] != false,
      '${m['time'] ?? '21:00'}',
    );
  }

  Map<String, dynamic> toJson() => {'on': on, 'daily': daily, 'due': due, 'time': time};
  RemPrefs copy({bool? on, bool? daily, bool? due, String? time}) =>
      RemPrefs(on ?? this.on, daily ?? this.daily, due ?? this.due, time ?? this.time);
}

class RemItem {
  final String key, title, body, to, ref;
  final DateTime at;
  const RemItem(this.key, this.title, this.body, this.at, this.to, this.ref);

  /// رقم ثابت بين مرات التشغيل (FNV-1a)
  int get id {
    var h = 0x811C9DC5;
    for (final c in key.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h & 0x7FFFFFFF;
  }
}

DateTime _at(String ds, int h, int m) {
  final p = ds.split('-');
  return DateTime(int.tryParse(p[0]) ?? 1970, int.tryParse(p.length > 1 ? p[1] : '') ?? 1,
      int.tryParse(p.length > 2 ? p[2] : '') ?? 1, h, m);
}

String _iso(int y, int m, int d) =>
    '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';

/// كل التذكيرات القادمة (خلال 35 يوم) بنفس منطق النسخة القديمة + الاشتراكات.
List<RemItem> remItems(AppData d, Tr tr, DateTime now) {
  final rem = RemPrefs.from(d.rest);
  final out = <RemItem>[];
  final end = now.add(const Duration(days: 35));
  final cur = d.settings.cur;
  String f(num v) => fmtNum(v.round());
  String fill(String k, Map<String, String> m) {
    var s = tr.t(k);
    m.forEach((a, b) => s = s.replaceAll('{$a}', b));
    return s;
  }

  // ملخص الشهر اللي فات (أول الشهر الجاي)
  final pm = DateTime(now.year, now.month - 1, 1);
  final pms = ymOf(pm);
  num pe = 0, pi = 0;
  for (final t in d.tx) {
    if (!t.date.startsWith(pms)) continue;
    // (271) بالعملة الأساسية عشان ملخص الشهر ما يجمعش عملتين
    if (t.type == 'expense') pe += t.base;
    if (t.type == 'income') pi += t.base;
  }
  if (rem.on && (pe > 0 || pi > 0)) {
    out.add(RemItem('summary$pms', tr.t('rem_summary_title'),
        fill('rem_summary_body', {'i': f(pi), 'e': f(pe), 'c': cur}),
        DateTime(now.year, now.month + 1, 1, 9, 0), 'rep', ''));
  }

  final plan = PlanData.from(d.rest);
  final c = CommitData.from(d.rest);

  if (rem.due) {
    for (final b in plan.bills) {
      for (final k in [0, 1]) {
        final bs = DateTime(now.year, now.month + k, 1);
        final dim = DateTime(bs.year, bs.month + 1, 0).day;
        final ds = _iso(bs.year, bs.month, b.day < dim ? b.day : dim);
        if (d.tx.any((t) => t.bill == b.id && t.date.startsWith(ds.substring(0, 7)))) continue;
        final w = _at(ds, 9, 0).subtract(const Duration(days: 1));
        if (w.isAfter(now) && w.isBefore(end)) {
          out.add(RemItem('bill${b.id}$ds', '🧾 ${b.name}',
              fill('rem_bill_body', {'a': f(b.amt), 'c': cur}), w, 'bill', b.id));
        }
      }
    }
    for (final it in [...openOf('loan', d.tx), ...openOf('borrow', d.tx)]) {
      final due = it.due;
      if (due == null) continue;
      final w = _at(due, 9, 0);
      if (w.isAfter(now) && w.isBefore(end)) {
        final loan = it.tx.type == 'loan';
        out.add(RemItem('due${it.tx.id}', '${loan ? '🤝' : '💳'} ${it.tx.note}',
            fill(loan ? 'rem_loan_body' : 'rem_debt_body', {'a': f(it.rem), 'c': cur}),
            w, 'loan', it.tx.id));
      }
    }
    for (final s in c.subs) {
      if (s.next.length < 10) continue;
      final w = _at(s.next, 9, 0).subtract(const Duration(days: 1));
      if (w.isAfter(now) && w.isBefore(end)) {
        out.add(RemItem('sub${s.id}${s.next}', '📺 ${s.name}',
            fill('rem_sub_body', {'a': f(s.amt), 'c': cur}), w, 'sub', s.id));
      }
    }
  }

  if (rem.daily) {
    final tp = rem.time.split(':');
    final h = int.tryParse(tp[0]) ?? 21, m = int.tryParse(tp.length > 1 ? tp[1] : '') ?? 0;
    for (var i = 0; i < 14; i++) {
      final w = DateTime(now.year, now.month, now.day + i, h, m);
      if (w.isAfter(now)) {
        out.add(RemItem('daily${_iso(w.year, w.month, w.day)}', tr.t('app_name'),
            tr.t('rem_daily_body'), w, 'add', ''));
      }
    }
  }

  if (plan.bills.isNotEmpty) {
    for (final k in [0, 1]) {
      // (305) من غير قصّ على 30: الشهر بيقصّر لطوله في السطر اللي بعده.
      final sd = d.settings.startDay.clamp(1, 31).toInt();
      final dim = DateTime(now.year, now.month + k + 1, 0).day;
      final ds = _iso(DateTime(now.year, now.month + k, 1).year,
          DateTime(now.year, now.month + k, 1).month, sd < dim ? sd : dim);
      final w = _at(ds, 9, 0);
      if (w.isAfter(now) && w.isBefore(end)) {
        out.add(RemItem('mb$ds', tr.t('rem_month_bills'),
            plan.bills.map((b) => b.name).join(tr.isAr ? '، ' : ', '), w, 'bills', ''));
      }
    }
  }

  final done = d.rest['remDone'];
  return [
    for (final i in out)
      if (!(done is Map && done[i.key] != null)) i
  ]..sort((a, b) => a.at.compareTo(b.at));
}

/// نتيجة زرار "جرّب إشعار دلوقتي"
enum NotifTest { ok, denied, blocked, channelOff, hidden, error }

/// جدولة إشعارات النظام (flutter_local_notifications)
class Reminders {
  /// آخر خطأ حصل في التهيئة أو الاختبار (بيتعرض في شاشة التذكيرات)
  static String lastError = '';

  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static Timer? _t;

  static Future<void> init() async {
    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('UTC'));
      await _plugin.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
        onDidReceiveNotificationResponse: (r) => _route(r.payload),
      );
      final d = await _plugin.getNotificationAppLaunchDetails();
      if (d?.didNotificationLaunchApp ?? false) {
        _route(d!.notificationResponse?.payload);
      }
      _ready = true;
    } catch (e) {
      lastError = 'init: $e';
    }
  }

  static void _route(String? p) {
    if (p == null || p.isEmpty) return;
    final x = p.split('|');
    if (x[0].isEmpty) return;
    remRoute.value = (x[0], x.length > 1 ? x[1] : '');
  }

  static Future<bool> requestPermission() async {
    try {
      final impl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return (await impl?.requestNotificationsPermission()) ?? false;
    } catch (_) {
      return false;
    }
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'mycash_reminders',
      'Reminders',
      channelDescription: 'My Cash reminders',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  static AndroidFlutterLocalNotificationsPlugin? get _impl => _plugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// اختبار حقيقي: بيتأكد من الإذن والقناة، يبعت الإشعار، ويتأكد إنه ظهر فعلاً.
  static Future<NotifTest> test(String title, String body) async {
    try {
      lastError = '';
      if (!_ready) await init();
      final impl = _impl;
      if (impl == null) {
        lastError = 'no android implementation';
        return NotifTest.error;
      }
      if (await impl.areNotificationsEnabled() != true) {
        final ok = await requestPermission();
        if (!ok) {
          return await ph.Permission.notification.isPermanentlyDenied
              ? NotifTest.blocked
              : NotifTest.denied;
        }
      }
      await impl.createNotificationChannel(const AndroidNotificationChannel(
        'mycash_reminders',
        'Reminders',
        description: 'My Cash reminders',
        importance: Importance.high,
      ));
      final chans = await impl.getNotificationChannels() ?? [];
      for (final c in chans) {
        if (c.id == 'mycash_reminders' && c.importance == Importance.none) {
          return NotifTest.channelOff;
        }
      }
      await _plugin.show(1, title, body, _details, payload: 'add|');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final act = await impl.getActiveNotifications();
      return act.any((n) => n.id == 1) ? NotifTest.ok : NotifTest.hidden;
    } catch (e) {
      lastError = '$e';
      return NotifTest.error;
    }
  }

  /// (287) تنبيه فوري (الميزانية مثلًا) — بيحترم مفتاح التذكيرات: قبل كده
  /// كان بيطلع حتى لو المستخدم قافل التذكيرات من الإعدادات.
  static Future<void> showNow(String title, String body,
      {int id = 1, bool? on}) async {
    if (on == false) return;
    try {
      await _plugin.show(id, title, body, _details, payload: 'add|');
    } catch (_) {}
  }

  static void syncSoon(AppData d) {
    _t?.cancel();
    _t = Timer(const Duration(seconds: 3), () => sync(d));
  }

  static Future<void> sync(AppData d) async {
    if (!_ready) return;
    try {
      // بنلغي التذكيرات المجدولة بس (مش كل الإشعارات) عشان تنبيهات الميزانية تفضل
      for (final p in await _plugin.pendingNotificationRequests()) {
        await _plugin.cancel(p.id);
      }
      if (!RemPrefs.from(d.rest).on) return;
      final items = remItems(d, Tr(d.settings.lang), DateTime.now());
      for (final i in items) {
        final u = i.at.toUtc();
        await _plugin.zonedSchedule(
          i.id,
          i.title,
          i.body,
          tz.TZDateTime.utc(u.year, u.month, u.day, u.hour, u.minute),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: '${i.to}|${i.ref}',
        );
      }
    } catch (_) {}
  }
}
