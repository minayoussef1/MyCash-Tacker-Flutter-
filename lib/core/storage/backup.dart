import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../i18n/strings.dart';
import '../models/cats.dart';
import '../models/models.dart';
import '../util/format.dart';

/// نسخ احتياطي واستيراد: JSON بنفس شكل النسخة القديمة + CSV + نسخ تلقائي جوه التطبيق.
class Backup {
  static String exportJson(AppData d) => jsonEncode(d.toJson());

  /// يقبل نسخة التطبيق القديم أو نسخة التطبيق ده. بيرجع null لو النص مش صحيح.
  static AppData? parse(String text) {
    try {
      final j = jsonDecode(text.trim());
      if (j is Map && j['tx'] is List) {
        final m = Map<String, dynamic>.from(j);
        m.remove('photos'); // صور النسخة القديمة (ثقيلة) مش بتتنقل دلوقتي
        m.remove('gid');
        m.remove('drive');
        return AppData.fromJson(m);
      }
    } catch (_) {}
    return null;
  }

  static String exportCsv(AppData d, Tr tr) {
    String q(Object v) => '"${'$v'.replaceAll('"', '""')}"';
    final first = d.wallets.isEmpty ? null : d.wallets.first;
    String wname(Tx t) {
      final id = t.w ?? first?.id;
      for (final w in d.wallets) {
        if (w.id == id) return w.name;
      }
      return '';
    }

    final rows = <List<Object>>[
      [tr.t('csv_date'), tr.t('csv_type'), tr.t('csv_cat'), tr.t('csv_note'),
        tr.t('csv_amount'), tr.t('csv_cur'), tr.t('csv_wallet')],
    ];
    final sorted = [...d.tx]..sort((a, b) => a.date.compareTo(b.date));
    for (final t in sorted) {
      rows.add([
        t.date,
        tr.t('type_${t.type}'),
        t.cat,
        t.note,
        '${signOf(t.type) > 0 ? '' : '-'}${t.amt}',
        d.settings.cur,
        wname(t),
      ]);
    }
    return '\uFEFF${rows.map((r) => r.map(q).join(',')).join('\r\n')}';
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
      await File('${dir.path}/prev.json').writeAsString(exportJson(d), flush: true);
    } catch (_) {}
  }

  static Future<AppData?> readPrev() async {
    try {
      final f = File('${(await _dir('backups')).path}/prev.json');
      if (await f.exists()) return parse(await f.readAsString());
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
      if (await f.exists()) return parse(await f.readAsString());
    } catch (_) {}
    return null;
  }

  /// بيحفظ نسخة تلقائية ويحتفظ بآخر 3 بس
  static Future<bool> saveAuto(AppData d) async {
    try {
      final dir = await _dir('autobackups');
      final name = 'ab-${isoDay(DateTime.now())}.json';
      await File('${dir.path}/$name').writeAsString(exportJson(d), flush: true);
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
