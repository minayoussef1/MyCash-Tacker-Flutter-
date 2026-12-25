import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'dart:ui' show DartPluginRegistrant;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../i18n/strings.dart';
import '../logic/commit_logic.dart';
import '../logic/daily_questions.dart';
import '../logic/dq_answers.dart';
import '../logic/debt_logic.dart';
import '../logic/plan_logic.dart';
import '../models/models.dart';
import '../theme/palette.dart' show accentPair;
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

/// «٢٧/١٢» — نفس شكل التاريخ اللي سكشن «الجاي قريب» بيكتبه.
String _dayMonth(String iso) {
  final p = iso.length >= 10 ? iso.substring(0, 10).split('-') : iso.split('-');
  if (p.length < 3) return iso;
  return '${fmtNum(int.tryParse(p[2]) ?? 0)}/${fmtNum(int.tryParse(p[1]) ?? 0)}';
}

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
    // (550) التجديد اللي اتشال من سكشن «الجاي قريب» بيدخل الجرس فورًا كتذكير
    // لسه ما اتشافش، بدل ما يستنى ميعاد التنبيه بتاعه. نفس المفتاح
    // (`sub<id><date>`) عشان «تم» في الجرس تشيله من الاتنين، ومكانه دلوقتي
    // (مش بكرة) عشان يبان فوق القايمة وعداد الجرس يحسبه.
    final snooze = d.rest['renewSnooze'];
    final snoozed = snooze is Map ? snooze : const {};
    for (final s in c.subs) {
      if (s.next.length < 10) continue;
      final w = _at(s.next, 9, 0).subtract(const Duration(days: 1));
      final key = 'sub${s.id}${s.next}';
      if (snoozed[s.id] == s.next) {
        // (550) جسم مختلف عن تنبيه «بكرة»: ده ممكن يكون بعد يومين أو تلاتة،
        // والسطر بيقول التاريخ بنفسه.
        out.add(RemItem(
            key,
            '📺 ${s.name}',
            fill('rem_renew_body', {'d': _dayMonth(s.next), 'a': f(s.amt), 'c': cur}),
            now,
            'sub',
            s.id));
      } else if (w.isAfter(now) && w.isBefore(end)) {
        out.add(RemItem(key, '📺 ${s.name}',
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

  /// (444) التنبيهات جاهزة؟ واجهات السؤال بتسأل عشان تقول للمستخدم ليه
  /// السؤال مش هينبّهه، بدل ما تفشل في السكوت.
  static bool get ready => _ready;

  /// (444) إذن الإشعارات مقبول؟ آخر قراءة معروفة.
  static bool permOk = true;

  /// (444) بيقرا حالة الإذن من النظام ويحفظها.
  static Future<bool> refreshPerm() async {
    try {
      final st = await ph.Permission.notification.status;
      permOk = st.isGranted || st.isLimited;
    } catch (_) {
      permOk = true;
    }
    return permOk;
  }

  static Future<void> init() async {
    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('UTC'));
      await _plugin.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
        onDidReceiveNotificationResponse: (r) {
          if ((r.actionId ?? '').startsWith('dq_')) {
            handleDqAction(r);
            return;
          }
          _route(r.payload);
        },
        onDidReceiveBackgroundNotificationResponse: dqActionBackground,
      );
      final d = await _plugin.getNotificationAppLaunchDetails();
      if (d?.didNotificationLaunchApp ?? false) {
        _route(d!.notificationResponse?.payload);
      }
      _ready = true;
      await refreshPerm();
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
      final r = (await impl?.requestNotificationsPermission()) ?? false;
      permOk = r;
      return r;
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

  /// (439) وضع الجدولة: بالظبط لو الإذن ممنوح، وإلا setAndAllowWhileIdle.
  /// من غير كده تذكير 21:00 بيوصل 21:20، ونفس الغلط بتاع سؤال الساعة 8.
  static bool exactOk = false;

  static Future<void> refreshExact() async {
    try {
      exactOk = (await _impl?.canScheduleExactNotifications()) ?? false;
    } catch (_) {
      exactOk = false;
    }
  }

  static AndroidScheduleMode get mode => exactOk
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  /// (439) زرار واحد يفتح صفحة إذن التنبيهات بالظبط للتطبيق.
  static Future<void> askExact() async {
    try {
      await ph.Permission.scheduleExactAlarm.request();
    } catch (_) {}
    await refreshExact();
  }

  /// (439) معرّف ثابت لسؤال: نفس دالة التجزئة بتاعة التذكيرات، بمفتاح مختلف.
  static int dqId(String qid) {
    var h = 0x811C9DC5;
    for (final c in 'dq|$qid'.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h & 0x7FFFFFFF;
  }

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

  /// (439) لمسة على «أيوه» أو «لأ» في إشعار السؤال. التطبيق ممكن يكون مقفول،
  /// فالكتابة بتروح لملف الإجابات الصغير (كتابة ذرية) والتطبيق بيدمجها لما
  /// يقوم. وبعدها الإشعار نفسه بيتحول لتأكيد قبل ما يختفي — اللمسة ما ينفعش
  /// تبقى ساكتة.
  static Future<void> handleDqAction(NotificationResponse r) async {
    final action = r.actionId ?? '';
    if (action != 'dq_yes' && action != 'dq_no') return;
    final payload = r.payload ?? '';
    if (!payload.startsWith('dq|')) return;
    Map<String, dynamic> m;
    try {
      m = Map<String, dynamic>.from(jsonDecode(payload.substring(3)) as Map);
    } catch (_) {
      return;
    }
    final qid = '${m['qid'] ?? ''}';
    if (qid.isEmpty) return;
    final now = DateTime.now();
    final yes = action == 'dq_yes';
    final a = DqAnswer(
      id: '${now.millisecondsSinceEpoch}-$qid',
      qid: qid,
      date: isoDay(now),
      amt: yes
          ? (m['amt'] is num
              ? m['amt'] as num
              : num.tryParse('${m['amt']}') ?? 0)
          : 0,
      cat: '${m['cat'] ?? ''}',
      q: '${m['q'] ?? ''}',
      type: yes ? 'expense' : 'no',
    );
    final ok = await appendDqAnswer(a);
    await _confirmDq(r.id, ok, yes, a, '${m['lang'] ?? 'ar'}');
  }

  static Future<void> _confirmDq(
      int? id, bool saved, bool yes, DqAnswer a, String lang) async {
    try {
      final tr = Tr(lang);
      final title = !saved
          ? tr.t('dq_save_failed')
          : (yes ? tr.t('dq_saved') : tr.t('dq_skipped'));
      final body = (saved && yes)
          ? '${fmtNum(a.amt)} · ${a.cat}'
          : '';
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.initialize(const InitializationSettings(
          android:
              AndroidInitializationSettings('@mipmap/ic_launcher')));
      await plugin.show(
        id ?? 9001,
        title,
        body.isEmpty ? null : body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'mycash_reminders',
            'Reminders',
            channelDescription: 'My Cash reminders',
            importance: Importance.high,
            priority: Priority.high,
            onlyAlertOnce: true,
          ),
        ),
        payload: 'add|',
      );
    } catch (_) {}
  }

  static void syncSoon(AppData d) {
    _t?.cancel();
    _t = Timer(const Duration(seconds: 3), () => sync(d));
  }

  static Future<void> sync(AppData d) async {
    if (!_ready) return;
    await refreshExact();
    try {
      // بنلغي التذكيرات المجدولة بس (مش كل الإشعارات) عشان تنبيهات الميزانية تفضل
      for (final p in await _plugin.pendingNotificationRequests()) {
        await _plugin.cancel(p.id);
      }
      if (!RemPrefs.from(d.rest).on) return;
      final items = remItems(d, Tr(d.settings.lang), DateTime.now());
      for (final i in items) {
        // (550) اللي وقته عدّى مش بيتجدول: تذكير الجرس الداخلي (تجديد اتشال
        // بالبنان) مكانه دلوقتي، وكان هيطلع إشعار نظام في نفس لحظة السحب.
        if (!i.at.isAfter(DateTime.now())) continue;
        final u = i.at.toUtc();
        await _plugin.zonedSchedule(
          i.id,
          i.title,
          i.body,
          tz.TZDateTime.utc(u.year, u.month, u.day, u.hour, u.minute),
          _details,
          androidScheduleMode: mode,
          payload: '${i.to}|${i.ref}',
        );
      }
      await _scheduleQuestions(d);
    } catch (_) {}
  }

  /// (439) سؤال لكل إشعار: وقت السؤال، وبزرارين جوّه الإشعار.
  static Future<void> _scheduleQuestions(AppData d) async {
    final prefs = RemPrefs.from(d.rest);
    final tr = Tr(d.settings.lang);
    final today = isoDay(DateTime.now());
    for (final q in dailyQuestions(d)) {
      final id = dqId(q.id);
      await _plugin.cancel(id);
      if (!prefs.on || !q.on) continue;
      final t = q.timeOr(prefs.time).split(':');
      final hh = int.tryParse(t[0]) ?? 21;
      final mm = int.tryParse(t.length > 1 ? t[1] : '') ?? 0;
      // اتجاوب النهارده؟ الإشعار الجاي بكرة.
      final next = DateTime.now().copyWith(
              hour: hh, minute: mm, second: 0, millisecond: 0);
      final at = (q.lastDone == today && !next.isAfter(DateTime.now()))
          ? next.add(const Duration(days: 1))
          : (next.isAfter(DateTime.now())
              ? next
              : next.add(const Duration(days: 1)));
      await _plugin.zonedSchedule(
        id,
        // (491) عنوان الإشعار «سؤال اليوم»، مش اسم التطبيق.
        tr.t('dq_notif_title'),
        q.q,
        tz.TZDateTime.from(at, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'mycash_reminders',
            'Reminders',
            channelDescription: 'My Cash reminders',
            importance: Importance.high,
            priority: Priority.high,
            // (491) لون الإشعار = أكسنت التطبيق، والأيقونة الصغيرة رمز أبيض
            // أحادي (ic_stat_q) مش أيقونة التطبيق الملوّنة.
            color: accentPair(d.settings)[0],
            icon: 'ic_stat_q',
            actions: [
              AndroidNotificationAction('dq_yes', tr.t('dq_yes'),
                  showsUserInterface: false, cancelNotification: false),
              AndroidNotificationAction('dq_no', tr.t('dq_no'),
                  showsUserInterface: false, cancelNotification: false),
            ],
          ),
        ),
        androidScheduleMode: mode,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'dq|${jsonEncode({
          'qid': q.id,
          'amt': q.amt,
          'cat': q.cat,
          'type': 'expense',
          'q': q.q,
          'lang': d.settings.lang,
        })}',
      );
    }
  }
}

/// (439) نقطة الدخول بتاعة اللمس والتطبيق مقفول: لازم top-level ومعلّمة
/// بـvm:entry-point عشان تتنادى في isolate تاني.
@pragma('vm:entry-point')
Future<void> dqActionBackground(NotificationResponse r) async {
  try {
    DartPluginRegistrant.ensureInitialized();
  } catch (_) {}
  await Reminders.handleDqAction(r);
}
