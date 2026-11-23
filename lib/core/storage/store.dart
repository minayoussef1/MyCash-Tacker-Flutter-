import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/models.dart';

/// تخزين محلي في ملف JSON لكل حساب (الحساب الأول p0 في mycash.json زي ما كان).
class Store {
  static Timer? _timer;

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
        final j = jsonDecode(await f.readAsString());
        if (j is Map) return AppData.fromJson(Map<String, dynamic>.from(j));
      }
    } catch (_) {
      // ملف تالف: نحتفظ بنسخة منه بدل ما نمسحه
      try {
        await f.rename('${f.path}.bad');
      } catch (_) {}
    }
    return AppData.empty();
  }

  /// قراءة حساب تاني من غير ما نبدّل (لتقرير العائلة)
  static Future<AppData?> readProfile(String id) async {
    try {
      final f = await _file(id);
      if (await f.exists()) {
        final j = jsonDecode(await f.readAsString());
        if (j is Map) return AppData.fromJson(Map<String, dynamic>.from(j));
      }
    } catch (_) {}
    return null;
  }

  static Future<void> writeProfile(String id, AppData d) async {
    final f = await _file(id);
    await f.writeAsString(jsonEncode(d.toJson()), flush: true);
  }

  static Future<void> deleteProfile(String id) async {
    try {
      final f = await _file(id);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  static void saveSoon(AppData d) {
    _timer?.cancel();
    final id = activeId; // الحساب وقت الطلب
    _timer = Timer(const Duration(milliseconds: 400), () => _write(d, id));
  }

  static void cancelPending() => _timer?.cancel();

  static Future<void> saveNow(AppData d) => _write(d, activeId);

  static Future<void> _write(AppData d, String id) async {
    try {
      final f = await _file(id);
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(jsonEncode(d.toJson()), flush: true);
      await tmp.rename(f.path);
    } catch (_) {}
  }
}
