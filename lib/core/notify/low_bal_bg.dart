import 'package:workmanager/workmanager.dart';

import '../logic/finance.dart';
import '../models/models.dart';
import '../storage/profiles.dart';
import '../storage/store.dart';
import '../i18n/strings.dart';
import '../util/format.dart';
import 'reminders.dart';

/// (379) تنبيه «المتاح قل» والتطبيق مقفول: مهمة دورية يومية بتقرا الحساب
/// النشط من القرص، بتحسب المتاح بنفس معادلة الرئيسية، وبتبعت نفس التنبيه.
///
/// مرة واحدة لكل عبور زي تنبيه التطبيق: العلم `lowBalFired` مشترك بين
/// الاتنين، فاللي التطبيق بعته مش هيتكرر من الخلفية والعكس.
class LowBalBg {
  static const String taskName = 'mycash-low-bal';

  /// جدولة/إلغاء المهمة حسب الحد: صفر = مقفول = مفيش مهمة.
  /// يوم واحد تكرار، وسياسة update عشان فتح التطبيق المتكرر مايأجّلش.
  static Future<void> syncSchedule(AppData d) async {
    try {
      final th = d.rest['lowBal'] is int ? d.rest['lowBal'] as int : 0;
      if (th <= 0) {
        await Workmanager().cancelByUniqueName(taskName);
        return;
      }
      await Workmanager().registerPeriodicTask(
        taskName,
        taskName,
        frequency: const Duration(hours: 24),
        constraints: Constraints(networkType: NetworkType.notRequired),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 30),
      );
    } catch (_) {}
  }

  /// تشغيل من مهمة الخلفية: من غير Riverpod ومن غير واجهة.
  static Future<String?> runHeadless() async {
    try {
      final meta = await Profiles.loadMeta();
      Store.activeId = meta.active;
      final d = await Store.load();
      final th = d.rest['lowBal'] is int ? d.rest['lowBal'] as int : 0;
      if (th <= 0) return null;
      final avail = availableNow(d, DateTime.now());
      final fired = d.rest['lowBalFired'] == true;
      if (avail >= th) {
        if (fired) {
          d.rest['lowBalFired'] = false;
          await Store.saveNow(d);
        }
        return null;
      }
      if (fired) return null;
      d.rest['lowBalFired'] = true;
      await Store.saveNow(d);
      await Reminders.init();
      final tr = Tr(d.settings.lang);
      await Reminders.showNow(
        tr.t('lowbal_title'),
        tr.t('lowbal_body')
            .replaceFirst('{n}', fmtNum(avail.round()))
            .replaceFirst('{t}', fmtNum(th))
            .replaceAll('{cur}', d.settings.cur),
        id: 24650,
        on: RemPrefs.from(d.rest).on,
      );
      return null;
    } catch (_) {
      return 'fail';
    }
  }
}

/// نقطة دخول مهام الخلفية بتتسجّل مرة واحدة من main(). التنبيه ده بيدخل من
/// نفس الـdispatcher بتاع نسخة درايف وبيتفرّع على اسم المهمة.
@pragma('vm:entry-point')
Future<bool> runLowBalTask() async => (await LowBalBg.runHeadless()) != 'fail';
