import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'device_info.dart';

/// خطأ واحد زي ما بيتخزن في السجل.
class CrashEntry {
  final DateTime at;
  final String kind;
  final String error;
  final String stack;
  final String device;

  const CrashEntry({
    required this.at,
    required this.kind,
    required this.error,
    required this.stack,
    required this.device,
  });

  Map<String, dynamic> toJson() => {
        't': at.toIso8601String(),
        'k': kind,
        'e': error,
        's': stack,
        'd': device,
      };

  static CrashEntry? fromJson(Map<String, dynamic> j) {
    final t = DateTime.tryParse('${j['t'] ?? ''}');
    if (t == null) return null;
    return CrashEntry(
      at: t,
      kind: '${j['k'] ?? ''}',
      error: '${j['e'] ?? ''}',
      stack: '${j['s'] ?? ''}',
      device: '${j['d'] ?? ''}',
    );
  }

  String get head {
    final one = error.replaceAll('\n', ' ').trim();
    return one.length > 160 ? '${one.substring(0, 160)}…' : one;
  }
}

/// سجل الأخطاء: على الجهاز بس، ملف واحد بيكبر لحد حد معيّن وبعدها بيتلف
/// (القديم بيتشال). مفيش أي شبكة ومفيش أي SDK تالت.
///
/// خصوصية: بنكتب نص الخطأ والـstack بس. مفيش أي بيانات من الدفتر (مبالغ،
/// أسماء محلات، أرصدة) بتتكتب هنا أصلاً، وكمان أي رقم طويل في نص الخطأ
/// بيتحوّل لـ# قبل الكتابة.
class CrashLog {
  static const int maxBytes = 120 * 1024;
  static const int keepForUi = 20;

  static File? _file;
  static bool _busy = false;

  static Future<File> _f() async {
    final c = _file;
    if (c != null) return c;
    final d = await getApplicationDocumentsDirectory();
    final f = File('${d.path}/mycash_errors.log');
    _file = f;
    return f;
  }

  /// بيتنادى مرة واحدة في main() قبل runApp.
  static void install() {
    final prev = FlutterError.onError;
    FlutterError.onError = (details) {
      unawaited(add(details.exception, details.stack, kind: 'flutter'));
      if (prev != null) prev(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      unawaited(add(error, stack, kind: 'async'));
      return true;
    };
  }

  /// أرقام طويلة (مبالغ) بتتشال من نص الخطأ. الـstack ما بيتلمسش عشان
  /// أرقام السطور تفضل مفيدة.
  static String scrub(String s) =>
      s.replaceAllMapped(RegExp(r'\d{3,}'), (m) => '#' * 0);

  static Future<void> add(Object error, StackTrace? stack,
      {String kind = 'manual'}) async {
    if (_busy) return;
    _busy = true;
    try {
      final info = await DeviceInfo.get();
      final e = CrashEntry(
        at: DateTime.now(),
        kind: kind,
        error: scrub('$error'),
        stack: (stack ?? StackTrace.empty).toString(),
        device: DeviceInfo.line(info),
      );
      final f = await _f();
      if (await f.exists() && await f.length() > maxBytes) {
        final old = File('${f.path}.1');
        if (await old.exists()) await old.delete();
        await f.rename(old.path);
      }
      await f.writeAsString('${jsonEncode(e.toJson())}\n',
          mode: FileMode.append, flush: true);
    } catch (_) {
      // لو الكتابة نفسها فشلت، مفيش حاجة نعملها: التطبيق ما يقفش عشان السجل
    } finally {
      _busy = false;
    }
  }

  static Future<List<CrashEntry>> read({int limit = keepForUi}) async {
    try {
      final f = await _f();
      if (!await f.exists()) return const [];
      final lines = await f.readAsLines();
      final out = <CrashEntry>[];
      for (final l in lines.reversed) {
        if (out.length >= limit) break;
        final s = l.trim();
        if (s.isEmpty) continue;
        try {
          final j = jsonDecode(s);
          if (j is Map) {
            final e = CrashEntry.fromJson(Map<String, dynamic>.from(j));
            if (e != null) out.add(e);
          }
        } catch (_) {
          // سطر مقطوع (التطبيق قفل في نص الكتابة) = بنعديه
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// ملف نضيف للمشاركة: كل اللي في السجل (والملف اللي اتلف) في نص واحد.
  static Future<File> shareFile() async {
    final d = await getTemporaryDirectory();
    final out = File('${d.path}/mycash-errors.txt');
    final b = StringBuffer();
    final f = await _f();
    final old = File('${f.path}.1');
    for (final x in [old, f]) {
      if (!await x.exists()) continue;
      b.writeln('--- ${x.path.split('/').last} ---');
      b.writeln(await x.readAsString());
    }
    if (b.isEmpty) b.writeln('(empty)');
    await out.writeAsString(b.toString(), flush: true);
    return out;
  }

  static Future<void> clear() async {
    try {
      final f = await _f();
      if (await f.exists()) await f.delete();
      final old = File('${f.path}.1');
      if (await old.exists()) await old.delete();
    } catch (_) {}
  }
}
