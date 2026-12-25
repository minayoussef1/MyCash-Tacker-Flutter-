import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:io';
import 'dart:async';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:workmanager/workmanager.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../util/backup_stamp.dart';
import 'backup.dart';
import 'drive_sync.dart';
import 'profiles.dart';
import '../notify/low_bal_bg.dart';
import 'store.dart';

/// النسخ التلقائي على درايف: كلمة السر بتتحفظ في Android Keystore
/// (flutter_secure_storage) عشان النسخة تشتغل من غير ما تسأل كل مرة.
/// شغال سواء قفل التطبيق متفعّل أو لأ - الحماية هي تشفير النسخة نفسها
/// (AES-256 بكلمة سر المستخدم)، وكلمة السر محفوظة في الـ Keystore.
class DriveAuto {
  static const _kPass = 'mycash_drive_pass';
  static final FlutterSecureStorage _ss =
      FlutterSecureStorage(aOptions: AndroidOptions());

  static DateTime? _lastTry;

  // ---------- كلمة السر المحفوظة ----------
  static Future<String?> savedPass() async {
    try {
      return await _ss.read(key: _kPass);
    } catch (_) {
      return null;
    }
  }

  static Future<bool> savePass(String p) async {
    try {
      await _ss.write(key: _kPass, value: p);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> clearPass() async {
    try {
      await _ss.delete(key: _kPass);
    } catch (_) {}
  }

  static const _kHint = 'mycash_drive_hint';

  // ---------- تلميح كلمة السر: محلي فقط، مش بيدخل النسخة المشفّرة أبدًا ----------
  static Future<String?> savedHint() async {
    try {
      return await _ss.read(key: _kHint);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveHint(String h) async {
    try {
      await _ss.write(key: _kHint, value: h);
    } catch (_) {}
  }

  static Future<void> clearHint() async {
    try {
      await _ss.delete(key: _kHint);
    } catch (_) {}
  }

  /// هل النسخ التلقائي مسموح له ببيانات الموبايل؟ مقفول افتراضيًا.
  static bool cellOk(AppData d) => '${d.rest['driveCell'] ?? ''}' == '1';

  /// بيغيّر سماح النسخ على بيانات الموبايل وبيحدّث قيد الشبكة في جدولة WorkManager
  static Future<void> setCellAllowed(AppNotifier n, AppData d, bool v) async {
    n.setRest('driveCell', v ? '1' : '0');
    await syncSchedule(d);
  }

  /// هل الشبكة الحالية غير محسوبة (واي فاي/إيثرنت/في بي إن)؟
  /// لو مقدرناش نحدد بنعتبرها محسوبة - احترامًا لتفضيل المستخدم.
  static Future<bool> _unmeteredNow() async {
    try {
      final r = await Connectivity().checkConnectivity();
      return r.contains(ConnectivityResult.wifi) ||
          r.contains(ConnectivityResult.ethernet) ||
          r.contains(ConnectivityResult.vpn);
    } catch (_) {
      return false;
    }
  }

  // ---------- الجدول ----------
  static String freq(AppData d) => '${d.rest['driveAuto'] ?? 'off'}';

  static int daysOf(String f) =>
      f == 'daily' ? 1 : (f == 'weekly' ? 7 : (f == 'monthly' ? 30 : 0));

  /// هل النسخة التلقائية مستحقة دلوقتي؟
  ///
  /// (530) الحساب بقى بأيام التقويم مش بـ٢٤ ساعة: آخر نسخة الساعة ١١ بالليل
  /// كانت بتخلي اليوم التالي كله «مش مستحق»، فنسخة يوم كامل كانت بتضيع.
  /// أي يوم تقويم جديد بعد يوم آخر نسخة = مستحق.
  static bool due(AppData d) {
    final days = daysOf(freq(d));
    if (days == 0) return false;
    final last = DateTime.tryParse('${d.rest['lastAutoBk'] ?? ''}');
    if (last == null) return true;
    final a = DateTime(last.year, last.month, last.day);
    final n = DateTime.now();
    final b = DateTime(n.year, n.month, n.day);
    return b.difference(a).inDays >= days;
  }

  /// آخر نسخة تلقائية، أو null لو مفيش.
  static DateTime? lastAt(AppData d) =>
      DateTime.tryParse('${d.rest['lastAutoBk'] ?? ''}');

  /// عدّى أكتر من يومين من غير نسخة؟ ده اللي بيطلع التحذير في الإعدادات.
  static bool stale(AppData d) {
    if (daysOf(freq(d)) == 0) return false;
    final last = lastAt(d);
    if (last == null) return true;
    final a = DateTime(last.year, last.month, last.day);
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day).difference(a).inDays > 2;
  }

  /// بيشتغل بهدوء عند فتح التطبيق. بيرجع:
  /// null = تمام أو مش مستحق · 'pass' = مفيش كلمة سر محفوظة
  /// 'auth' = مش مسجّل دخول · 'fail' = فشل الرفع
  static Future<String?> run(AppData d, AppNotifier n, {bool force = false}) async {
    if (!force && !due(d)) return null;
    final now = DateTime.now();
    if (!force && _lastTry != null && now.difference(_lastTry!).inMinutes < 30) {
      return null;
    }
    // مفتاح "بيانات الموبايل" مقفول؟ تشغيل التطبيق المفتوح يتخطى بهدوء
    // على الشبكات المحسوبة. مهمة الخلفية ليها قيد WorkManager بتاعها.
    if (!cellOk(d) && !await _unmeteredNow()) return null;
    _lastTry = now;
    final pass = await savedPass();
    // (560) مفتاح التلقائي شغّال ومفيش كلمة سر = مفيش نسخة بتشتغل. السبب
    // بيتسجّل في rest عشان الشاشة تقوله بدل ما اليوم يعدّي في صمت.
    if (pass == null || pass.length < 6) {
      _noteFail(n, 'pass');
      return 'pass';
    }
    final email = await DriveSync.silent();
    if (email == null) {
      _noteFail(n, 'auth');
      return 'auth';
    }
    try {
      await _upload(d, pass, now);
      n.setRest('lastAutoBk', now.toIso8601String());
      n.setRest('lastBackup', backupStampNow(now));
      n.setRest('lastBkErr', '');
      n.setRest('lastBkErrAt', 0);
      return null;
    } catch (e) {
      // (287) «مفيش نت» مشكلة تانية خالص عن «الحساب/الرفع فشل»: بنفرّقهم
      // عشان الرسالة تقول الحقيقة بدل «النسخة فشلت وهنجرب تاني».
      if (e is SocketException || e is TimeoutException || e is HttpException) {
        _noteFail(n, 'offline');
        return 'offline';
      }
      _noteFail(n, 'fail');
      return 'fail';
    }
  }

  /// (560) آخر محاولة فشلت: الكود ووقتها، عشان الشاشة تعرض سبب حقيقي.
  static void _noteFail(AppNotifier n, String code) {
    n.setRest('lastBkErr', code);
    n.setRest('lastBkErrAt', DateTime.now().millisecondsSinceEpoch);
  }

  /// الرفع نفسه مشترك بين تشغيل التطبيق المفتوح ومهمة الخلفية.
  static Future<void> _upload(AppData d, String pass, DateTime now) async {
    final plain = await Backup.exportFull(d);
    final enc = await DriveSync.encryptText(plain, pass);
    final name = 'mycash-auto-${now.toUtc().millisecondsSinceEpoch}.enc.json';
    await DriveSync.upload(name, enc);
  }

  // ---------- مهمة الخلفية (التطبيق مقفول) ----------

  /// اسم مهمة الخلفية الموحّد في WorkManager.
  static const String taskName = 'mycash-drive-auto';

  /// مزامنة جدولة الخلفية مع اختيار المستخدم: مقفول = إلغاء المهمة،
  /// غير كده = مهمة دورية بالتكرار المختار (سياسة update مش replace عشان
  /// الفتح المتكرر للتطبيق ما يأجّلش ميعاد النسخة الجاية).
  static Future<void> syncSchedule(AppData d) async {
    try {
      final days = daysOf(freq(d));
      if (days == 0) {
        await Workmanager().cancelByUniqueName(taskName);
        return;
      }
      await Workmanager().registerPeriodicTask(
        taskName,
        taskName,
        frequency: Duration(days: days),
        constraints: Constraints(
            networkType:
                cellOk(d) ? NetworkType.connected : NetworkType.unmetered),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 30),
      );
      // (530) شبكة الأمان: مهمة one-off على ساعة ثابتة كل يوم. الدورية
      // بتتأجل في Doze من غير ميعاد، ودي ليها ميعاد. بتعيد جدولة نفسها
      // بعد كل تشغيل من runHeadless.
      await scheduleHourly(d);
    } catch (_) {}
  }

  /// الساعة الثابتة اللي مهمة اليوم بتشتغل عليها.
  static const int backupHour = 9;

  /// المهمة الواحدة المجدولة على الساعة الثابتة. بترجع false لو الجدولة
  /// فشلت (الجدولة مش بتوقّف التطبيق).
  static Future<bool> scheduleHourly(AppData d) async {
    try {
      if (daysOf(freq(d)) == 0) {
        await Workmanager().cancelByUniqueName('${taskName}_hour');
        return false;
      }
      final now = DateTime.now();
      var at = DateTime(now.year, now.month, now.day, backupHour);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      await Workmanager().registerOneOffTask(
        '${taskName}_hour',
        '${taskName}_hour',
        initialDelay: at.difference(now),
        constraints: Constraints(
            networkType:
                cellOk(d) ? NetworkType.connected : NetworkType.unmetered),
        existingWorkPolicy: ExistingWorkPolicy.replace,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// تشغيل من مهمة الخلفية: من غير Riverpod ومن غير واجهة.
  /// بيقرا الحساب النشط من القرص مباشرة وبيحدّث تواريخ آخر نسخة فيه.
  /// مفيش كلمة سر أو مفيش تكرار = بيخرج بهدوء من غير أي أثر.
  static Future<String?> runHeadless() async {
    try {
      final meta = await Profiles.loadMeta();
      Store.activeId = meta.active;
      final d = await Store.load();
      if (!due(d)) return null;
      final pass = await savedPass();
      if (pass == null || pass.length < 6) return 'pass';
      final email = await DriveSync.silent();
      if (email == null) return 'auth';
      final now = DateTime.now();
      await _upload(d, pass, now);
      d.rest['lastAutoBk'] = now.toIso8601String();
      d.rest['lastBackup'] = backupStampNow(now);
      await Store.saveNow(d);
      // (530) المهمة الجاية بكرة على نفس الساعة.
      await scheduleHourly(d);
      return null;
    } catch (_) {
      return 'fail';
    }
  }
}

/// نقطة دخول مهام الخلفية - لازم تفضل top-level ومتسجّلة من main().
/// 'fail' (شبكة أو رفع مؤقت) بترجع false عشان WorkManager يعيد المحاولة
/// بهدوء؛ أي نتيجة تانية بتتقفل ناجحة عشان مفيش أي ضجيج في الخلفية.
@pragma('vm:entry-point')
void driveAutoCallback() {
  Workmanager().executeTask((task, inputData) async {
    // (379) نفس الـdispatcher بيخدم أكتر من مهمة؛ التفريع على اسم المهمة.
    if (task == LowBalBg.taskName) return runLowBalTask();
    final err = await DriveAuto.runHeadless();
    return err != 'fail';
  });
}
