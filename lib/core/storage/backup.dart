import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../i18n/strings.dart';
import '../models/cats.dart';
import '../models/models.dart';
import '../sms/sms_unread.dart';
import '../util/format.dart';
import 'xlsx.dart';

/// نتيجة قراءة ملف استيراد: بنفرّق بين الأنواع عشان الرسالة تبقى واضحة،
/// ومفيش حالة واحدة عامة "مش قادر أقرا".
enum ImportKind { ok, empty, wrongType, corrupt }

class ImportResult {
  final ImportKind kind;
  final AppData? data;

  /// ملف من إصدار أقدم (مفيهوش الإعدادات أو rest) — بيتقرا عادي، بس بنقول.
  final bool older;

  const ImportResult(this.kind, {this.data, this.older = false});

  bool get ok => kind == ImportKind.ok && data != null;
}

/// نسخ احتياطي واستيراد: JSON بنفس شكل النسخة القديمة + Excel + نسخ تلقائي جوه التطبيق.
class Backup {
  static String exportJson(AppData d) => jsonEncode(withoutSmsText(d.toJson()));

  /// (559) نص رسائل البنك اللي مقدرناش نقراها بيفضل على التليفون.
  /// أي نسخة بتطلع من التطبيق — الدرايف المشفّر، ملف النسخة، الكليبورد —
  /// بتشيل نص الرسالة من كل صف وبنسيب المرسل والوقت والسبب. اللي بيطلع
  /// محدد في [SmsUnread.exportKeys]، فأي مفتاح جديد في الصف مش بيطلع
  /// غير لما يتضاف هناك بقرار.
  static Map<String, dynamic> withoutSmsText(Map<String, dynamic> j) {
    final list = j[SmsUnread.key];
    if (list is! List) return j;
    final rows = <Map<String, dynamic>>[];
    for (final e in list) {
      if (e is! Map) continue;
      rows.add({
        for (final k in SmsUnread.exportKeys)
          if (e.containsKey(k)) k: e[k],
      });
    }
    return {...j, SmsUnread.key: rows};
  }

  /// يقبل نسخة التطبيق القديم أو نسخة التطبيق ده. بيرجع null لو النص مش صحيح.
  static AppData? parse(String text) {
    try {
      final j = jsonDecode(text.trim());
      if (j is Map && j['tx'] is List) {
        final m = Map<String, dynamic>.from(j);
        m.remove('photos'); // صور النسخة القديمة (ثقيلة) مش بتتنقل دلوقتي
        m.remove('gid');
        m.remove('drive');
        m.remove('files');
        return AppData.fromJson(m);
      }
    } catch (_) {}
    return null;
  }

  /// قراءة ملف استيراد بنتيجة مفصّلة: فاضي / نوع غلط / تالف / تمام.
  /// ما بتلمسش أي بيانات موجودة — القراءة بس.
  static ImportResult readText(String text) {
    final s = text.trim();
    if (s.isEmpty) return const ImportResult(ImportKind.empty);
    dynamic j;
    try {
      j = jsonDecode(s);
    } catch (_) {
      return const ImportResult(ImportKind.corrupt);
    }
    if (j is! Map || j['tx'] is! List) {
      return const ImportResult(ImportKind.wrongType);
    }
    final m = Map<String, dynamic>.from(j);
    final older = m['rest'] is! Map || m['settings'] is! Map;
    m.remove('photos');
    m.remove('gid');
    m.remove('drive');
    m.remove('files');
    try {
      final d = AppData.fromJson(m);
      return ImportResult(ImportKind.ok, data: d, older: older);
    } catch (_) {
      return const ImportResult(ImportKind.corrupt);
    }
  }

  /// نسخة كاملة فيها المرفقات (صور وصوت) مكتوبة base64 جوه الـ JSON.
  static Future<String> exportFull(AppData d) async {
    final j = withoutSmsText(Map<String, dynamic>.from(d.toJson()));
    final files = <String, String>{};
    final txs = j['tx'];
    if (txs is List) {
      for (final t in txs) {
        if (t is! Map) continue;
        for (final k in const ['img', 'voice']) {
          final p = t[k];
          if (p is! String) continue;
          final f = File(p);
          if (!await f.exists()) continue;
          final rel = _rel(p);
          files[rel] = base64Encode(await f.readAsBytes());
        }
      }
    }
    j['files'] = files;
    return jsonEncode(j);
  }

  /// يرجّع المرفقات من النسخة الكاملة لمكانها الجديد، ويصلّح المسارات، وبعدين يعمل parse.
  static Future<AppData?> parseFull(String text) async {
    try {
      final j = jsonDecode(text.trim());
      if (j is! Map || j['tx'] is! List) return null;
      final files = j['files'] is Map ? Map<String, dynamic>.from(j['files']) : <String, dynamic>{};
      if (files.isNotEmpty) {
        final base = await getApplicationDocumentsDirectory();
        for (final t in (j['tx'] as List)) {
          if (t is! Map) continue;
          for (final k in const ['img', 'voice']) {
            final old = t[k];
            if (old is! String) continue;
            final rel = _rel(old);
            final data = files[rel];
            if (data is! String) continue;
            final dst = File('${base.path}/$rel');
            await dst.parent.create(recursive: true);
            await dst.writeAsBytes(base64Decode(data), flush: true);
            t[k] = dst.path;
          }
        }
      }
      return parse(jsonEncode(j));
    } catch (_) {
      return null;
    }
  }

  /// آخر مجلد + اسم الملف (مثلاً receipts/123.jpg)، عشان المسار يشتغل على أي جهاز.
  static String _rel(String p) {
    final seg = p.split(RegExp(r'[\\/]')).where((e) => e.isNotEmpty).toList();
    if (seg.length < 2) return seg.isEmpty ? p : seg.last;
    return '${seg[seg.length - 2]}/${seg.last}';
  }

  /// تصدير كل الحركات كملف Excel حقيقي (xlsx) بيتفتح في إكسل وشيتس
  static Uint8List exportXlsx(AppData d, Tr tr) {
    final first = d.wallets.isEmpty ? null : d.wallets.first;
    String wname(Tx t) {
      final id = t.w ?? first?.id;
      for (final w in d.wallets) {
        if (w.id == id) return w.name;
      }
      return '';
    }

    final rows = <List<Object?>>[
      [tr.t('xl_date'), tr.t('xl_type'), tr.t('xl_cat'), tr.t('xl_note'),
        tr.t('xl_amount'), tr.t('xl_cur'), tr.t('xl_wallet')],
    ];
    final sorted = [...d.tx]..sort((a, b) => a.date.compareTo(b.date));
    for (final t in sorted) {
      rows.add([
        t.date,
        tr.t('type_${t.type}'),
        catLabel(t.cat, tr.lang),
        t.note,
        signOf(t.type) > 0 ? t.amt : -t.amt,
        d.settings.cur,
        wname(t),
      ]);
    }
    return Xlsx.build(
      sheet: tr.t('xl_sheet'),
      rows: rows,
      widths: [12, 10, 14, 30, 12, 8, 16],
    );
  }

  // ---------- ملفات داخل التطبيق ----------
  static Future<Directory> _dir(String sub) async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/$sub');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// نسخة أمان بتتاخد قبل أي استرجاع
  static Future<void> savePrev(AppData d) async {
    try {
      final dir = await _dir('backups');
      await File('${dir.path}/prev.json').writeAsString(await exportFull(d), flush: true);
    } catch (_) {}
  }

  static Future<AppData?> readPrev() async {
    try {
      final f = File('${(await _dir('backups')).path}/prev.json');
      if (await f.exists()) return parseFull(await f.readAsString());
    } catch (_) {}
    return null;
  }

  static Future<List<(String, int)>> listAuto() async {
    try {
      final dir = await _dir('autobackups');
      final out = <(String, int)>[];
      await for (final e in dir.list()) {
        if (e is File && e.path.endsWith('.json')) {
          out.add((e.uri.pathSegments.last, await e.length()));
        }
      }
      out.sort((a, b) => b.$1.compareTo(a.$1));
      return out;
    } catch (_) {
      return [];
    }
  }

  static Future<AppData?> readAuto(String name) async {
    try {
      final f = File('${(await _dir('autobackups')).path}/$name');
      if (await f.exists()) return parseFull(await f.readAsString());
    } catch (_) {}
    return null;
  }

  /// بيحفظ نسخة تلقائية ويحتفظ بآخر 3 بس
  static Future<bool> saveAuto(AppData d) async {
    try {
      final dir = await _dir('autobackups');
      final name = 'ab-${isoDay(DateTime.now())}.json';
      await File('${dir.path}/$name').writeAsString(await exportFull(d), flush: true);
      final all = await listAuto();
      for (var i = 3; i < all.length; i++) {
        try {
          await File('${dir.path}/${all[i].$1}').delete();
        } catch (_) {}
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// نسخة تلقائية أسبوعية (لو متفعّلة ومر أسبوع من آخر نسخة)
  static Future<void> autoIfDue(AppData d) async {
    if (d.rest['autoBak'] != true || d.tx.isEmpty) return;
    final all = await listAuto();
    if (all.isNotEmpty) {
      final last = DateTime.tryParse(all.first.$1.substring(3, 13));
      if (last != null && DateTime.now().difference(last).inDays < 7) return;
    }
    await saveAuto(d);
  }
}
