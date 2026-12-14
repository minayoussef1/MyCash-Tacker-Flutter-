import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/models.dart';

/// (271) الترميز وفك الترميز برة الـ isolate بتاع الواجهة: الملف بيكبر مع كل
/// شهر استخدام، وjsonEncode على الواجهة كان بيعمل هنجة مع الحفظ.
Map<String, dynamic> _decodeJson(String text) {
  final j = jsonDecode(text);
  if (j is Map) return Map<String, dynamic>.from(j);
  throw const FormatException('not a json object');
}

String _encodeJson(Map<String, dynamic> j) => jsonEncode(j);

/// (275) حالة التخزين الظاهرة للمستخدم: حفظ فشل، أو ملف تالف.
/// الحفظ الفاشل كان بيتاكل في `catch (_) {}` والمستخدم ماكانش يعرف إن آخر
/// تعديل مش على الموبايل — ده أخطر حاجة في التطبيق، فبقى ليها حالة مرئية.
enum StoreFault { none, saveFailed, loadCorrupt }

class StoreHealth {
  final StoreFault fault;

  /// نص الخطأ التقني (مش بيتعرض للمستخدم، بيتعرض في التفاصيل)
  final String? detail;

  /// مكان النسخة اللي اتشالت لما الملف كان تالف
  final String? badPath;

  /// عدد محاولات إعادة الحفظ اللي فشلت
  final int attempts;

  /// (306) الملف تالف ومقدرناش ننقله لمكان آمن: الحفظ مقفول لحد ما المستخدم
  /// يختار، عشان ما نكتبش فوق بياناته.
  final bool blocked;

  const StoreHealth(
      {this.fault = StoreFault.none,
      this.detail,
      this.badPath,
      this.attempts = 0,
      this.blocked = false});

  bool get ok => fault == StoreFault.none;
}

/// بيتقرأ من الواجهة (الشريط اللي فوق) — ValueNotifier عشان ما يعملش rebuild للشجرة كلها.
final ValueNotifier<StoreHealth> storeHealth =
    ValueNotifier<StoreHealth>(const StoreHealth());

/// تخزين محلي في ملف JSON لكل حساب (الحساب الأول p0 في mycash.json زي ما كان).
class Store {
  static Timer? _timer;

  /// (275) آخر بيانات مستنية تتكتب + الحساب بتاعها، عشان إعادة المحاولة
  /// والتفريغ وقت الـ pause يكتبوا آخر نسخة مش نسخة قديمة.
  static AppData? _pending;
  static String? _pendingId;
  static Timer? _retry;
  static int _fails = 0;

  /// الحساب النشط حاليًا
  static String activeId = 'p0';

  /// (306) مقبض للاختبارات بس: مجلد بدل مجلد المستندات. الافتراضي null يعني
  /// المسار الحقيقي، ومش متاح من أي واجهة ولا إعداد.
  @visibleForTesting
  static Directory? dirOverride;

  /// (306) الحفظ مقفول لأن الملف تالف ومش قادرين ننقله لمكان آمن.
  static bool _blocked = false;

  @visibleForTesting
  static bool get writeBlocked => _blocked;

  /// (306) تصفير حالة التخزين بين الاختبارات.
  @visibleForTesting
  static void resetForTest() {
    _timer?.cancel();
    _retry?.cancel();
    _pending = null;
    _pendingId = null;
    _fails = 0;
    _blocked = false;
    dirOverride = null;
    storeHealth.value = const StoreHealth();
  }

  static Future<File> _file([String? id]) async {
    final d = dirOverride ?? await getApplicationDocumentsDirectory();
    final i = id ?? activeId;
    return File(i == 'p0' ? '${d.path}/mycash.json' : '${d.path}/mycash_p_$i.json');
  }

  static Future<AppData> load() async {
    final f = await _file();
    try {
      if (await f.exists()) {
        return AppData.fromJson(await compute(_decodeJson, await f.readAsString()));
      }
    } catch (e) {
      // (275) ملف تالف: نحتفظ بنسخة منه بدل ما نمسحه، وبنقول للمستخدم بصوت
      // عالي — قبل كده كان التطبيق بيفتح فاضي كأن مفيش حاجة اتسجلت.
      final bad = '${f.path}.bad';
      // (306) الأول منحّي الملف بعيد. لو النقل فشل بننسخه. ولو النسخ فشل كمان
      // بنقفل الحفظ خالص: أول حفظ كان هيكتب فوق بيانات المستخدم بملف فاضي.
      var kept = false;
      try {
        await f.rename(bad);
        kept = true;
      } catch (_) {}
      if (!kept) {
        try {
          await f.copy(bad);
          kept = true;
        } catch (_) {}
      }
      _blocked = !kept;
      storeHealth.value = StoreHealth(
          fault: StoreFault.loadCorrupt,
          detail: '$e',
          badPath: kept ? bad : null,
          blocked: !kept);
    }
    return AppData.empty();
  }

  /// قراءة حساب تاني من غير ما نبدّل (لتقرير العائلة)
  static Future<AppData?> readProfile(String id) async {
    try {
      final f = await _file(id);
      if (await f.exists()) {
        return AppData.fromJson(await compute(_decodeJson, await f.readAsString()));
      }
    } catch (e) {
      // (306) ملف حساب تالف مايتعاملش كأنه مش موجود في السكوت.
      if (storeHealth.value.ok) {
        storeHealth.value = StoreHealth(
            fault: StoreFault.loadCorrupt, detail: 'profile $id: $e');
      }
    }
    return null;
  }

  /// (306) بترجّع false لو الكتابة فشلت، وبتسجّل نفس حالة «مش قادر أحفظ»
  /// بدل ما ترمي استثناء يضيع في السكوت.
  static Future<bool> writeProfile(String id, AppData d) async {
    if (_blocked) return false;
    try {
      final f = await _file(id);
      final text = await compute(_encodeJson, d.toJson());
      await f.writeAsString(text, flush: true);
      return true;
    } catch (e) {
      _fails++;
      storeHealth.value = StoreHealth(
          fault: StoreFault.saveFailed, detail: 'profile $id: $e', attempts: _fails);
      return false;
    }
  }

  static Future<void> deleteProfile(String id) async {
    try {
      final f = await _file(id);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  /// (271) الحفظ مجمّع: أي تعديل بيعيد ترتيب المؤقت، فالحفظ بيحصل بعد آخر
  /// تعديل بـ700 مللي، وبالترميز برة الواجهة.
  static void saveSoon(AppData d) {
    _timer?.cancel();
    final id = activeId; // الحساب وقت الطلب
    _pending = d;
    _pendingId = id;
    _timer = Timer(const Duration(milliseconds: 700), () => _write(d, id));
  }

  static void cancelPending() => _timer?.cancel();

  static Future<bool> saveNow(AppData d) {
    _pending = d;
    _pendingId = activeId;
    return _write(d, activeId);
  }

  /// (306) «ابدأ فاضي» من شريط الملف التالف: المستخدم وافق يستبدل الملف، فبنفك
  /// القفل وبنحفظ. بنجرّب ناخد نسخة من التالف قبل الاستبدال على أمل إنها تنجح.
  static Future<bool> startFresh(AppData d) async {
    try {
      final f = await _file();
      if (await f.exists()) await f.copy('${f.path}.bad');
    } catch (_) {}
    _blocked = false;
    storeHealth.value = const StoreHealth();
    return saveNow(d);
  }

  /// (275) تفريغ أي كتابة مستنية فورًا — بيتنادى لما التطبيق يخرج من المقدمة
  /// (paused/inactive) عشان القفل ٧٠٠ مللي ما يضيّعش آخر تعديل.
  static Future<bool> flushPending() async {
    _timer?.cancel();
    _retry?.cancel();
    final d = _pending;
    if (d == null) return true;
    return _write(d, _pendingId ?? activeId);
  }

  /// (275) «جرّب دلوقتي» من الشريط: محاولة فورية بآخر بيانات مستنية.
  static Future<bool> retryNow() async {
    _retry?.cancel();
    final d = _pending;
    if (d == null) {
      // مفيش حاجة مستنية — بس بنشيل العلم عشان الشريط يختفي لو المشكلة كانت عابرة.
      _fails = 0;
      storeHealth.value = const StoreHealth();
      return true;
    }
    return _write(d, _pendingId ?? activeId);
  }

  static Future<bool> _write(AppData d, String id) async {
    // (306) الحفظ مقفول (ملف تالف مقدرناش ننقله): بنرفض الكتابة عشان ما
    // نكتبش فوق بيانات المستخدم.
    if (_blocked) return false;
    try {
      final f = await _file(id);
      final text = await compute(_encodeJson, d.toJson());
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(text, flush: true);
      await tmp.rename(f.path);
      // نجح: بنشيل العلم، وأي خطأ قديم مش مهم خلاص
      if (_fails > 0 || !storeHealth.value.ok) {
        _fails = 0;
        if (storeHealth.value.fault == StoreFault.saveFailed) {
          storeHealth.value = const StoreHealth();
        }
      }
      if (identical(_pending, d)) _pending = null;
      return true;
    } catch (e) {
      // (275) مفيش سكوت: الحالة بتظهر للمستخدم، وبنعيد المحاولة لوحدنا
      _fails++;
      storeHealth.value = StoreHealth(
          fault: StoreFault.saveFailed, detail: '$e', attempts: _fails);
      _retry?.cancel();
      final secs = _fails < 5 ? 2 * _fails : 30; // بيسرّع الأول وبعدين كل ٣٠ ثانية
      _retry = Timer(Duration(seconds: secs), () {
        final nd = _pending;
        if (nd != null) _write(nd, _pendingId ?? activeId);
      });
      return false;
    }
  }
}
