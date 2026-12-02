import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:workmanager/workmanager.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../util/format.dart';
import 'backup.dart';
import 'drive_sync.dart';
import 'profiles.dart';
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

  // ---------- الجدول ----------
  static String freq(AppData d) => '${d.rest['driveAuto'] ?? 'off'}';

  static int daysOf(String f) =>
      f == 'daily' ? 1 : (f == 'weekly' ? 7 : (f == 'monthly' ? 30 : 0));

  /// هل النسخة التلقائية مستحقة دلوقتي؟
  static bool due(AppData d) {
    final days = daysOf(freq(d));
    if (days == 0) return false;
    final last = DateTime.tryParse('${d.rest['lastAutoBk'] ?? ''}');
    if (last == null) return true;
    return DateTime.now().difference(last).inDays >= days;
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
    _lastTry = now;
    final pass = await savedPass();
    if (pass == null || pass.length < 6) return 'pass';
    final email = await DriveSync.silent();
    if (email == null) return 'auth';
    try {
      await _upload(d, pass, now);
      n.setRest('lastAutoBk', now.toIso8601String());
      n.setRest('lastBackup', isoDay(now));
      return null;
    } catch (_) {
      return 'fail';
    }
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
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 30),
      );
    } catch (_) {}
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
      d.rest['lastBackup'] = isoDay(now);
      await Store.saveNow(d);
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
    final err = await DriveAuto.runHeadless();
    return err != 'fail';
  });
}
