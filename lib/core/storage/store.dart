import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/models.dart';

/// تخزين محلي في ملف JSON واحد (نفس فكرة النسخة القديمة، بدون مكتبات ثقيلة).
class Store {
  static Timer? _timer;

  static Future<File> _file() async {
    final d = await getApplicationDocumentsDirectory();
    return File('${d.path}/mycash.json');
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

  static void saveSoon(AppData d) {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), () => _write(d));
  }

  static Future<void> _write(AppData d) async {
    try {
      final f = await _file();
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(jsonEncode(d.toJson()), flush: true);
      await tmp.rename(f.path);
    } catch (_) {}
  }
}
