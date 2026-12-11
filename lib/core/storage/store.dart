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

  const StoreHealth(
      {this.fault = StoreFault.none, this.detail, this.badPath, this.attempts = 0});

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

  static Future<File> _file([String? id]) async {
    final d = await getApplicationDocumentsDirectory();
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
      try {
        await f.rename(bad);
      } catch (_) {}
      storeHealth.value = StoreHealth(
          fault: StoreFault.loadCorrupt, detail: '$e', badPath: bad);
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
    } catch (_) {}
    return null;
  }

  static Future<void> writeProfile(String id, AppData d) async {
    final f = await _file(id);
    final text = await compute(_encodeJson, d.toJson());
    await f.writeAsString(text, flush: true);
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

  static Future<void> saveNow(AppData d) {
    _pending = d;
    _pendingId = activeId;
    return _write(d, activeId);
  }

  /// (275) تفريغ أي كتابة مستنية فورًا — بيتنادى لما التطبيق يخرج من المقدمة
  /// (paused/inactive) عشان القفل ٧٠٠ مللي ما يضيّعش آخر تعديل.
  static Future<void> flushPending() async {
    _timer?.cancel();
    _retry?.cancel();
    final d = _pending;
    if (d == null) return;
    await _write(d, _pendingId ?? activeId);
  }

  /// (275) «جرّب دلوقتي» من الشريط: محاولة فورية بآخر بيانات مستنية.
  static Future<void> retryNow() async {
    _retry?.cancel();
    final d = _pending;
    if (d == null) {
      // مفيش حاجة مستنية — بس بنشيل العلم عشان الشريط يختفي لو المشكلة كانت عابرة.
      _fails = 0;
      storeHealth.value = const StoreHealth();
      return;
    }
    await _write(d, _pendingId ?? activeId);
  }

  static Future<void> _write(AppData d, String id) async {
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
    }
  }
}
