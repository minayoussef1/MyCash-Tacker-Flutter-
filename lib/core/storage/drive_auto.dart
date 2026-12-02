import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/models.dart';
import '../security/app_lock.dart';
import '../state/app_state.dart';
import '../util/format.dart';
import 'backup.dart';
import 'drive_sync.dart';

/// النسخ التلقائي على درايف: كلمة السر بتتحفظ في Android Keystore
/// (flutter_secure_storage) عشان النسخة تشتغل من غير ما تسأل كل مرة.
/// مش بيشتغل غير لما قفل التطبيق (بصمة أو PIN) يكون مفعّل.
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
    final f = freq(d);
    final days = daysOf(f);
    if (days == 0) return false;
    if (!lockOn(d)) return false;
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
      final plain = await Backup.exportFull(d);
      final enc = await DriveSync.encryptText(plain, pass);
      final name = 'mycash-auto-${now.toUtc().millisecondsSinceEpoch}.enc.json';
      await DriveSync.upload(name, enc);
      n.setRest('lastAutoBk', now.toIso8601String());
      n.setRest('lastBackup', isoDay(now));
      return null;
    } catch (_) {
      return 'fail';
    }
  }
}
