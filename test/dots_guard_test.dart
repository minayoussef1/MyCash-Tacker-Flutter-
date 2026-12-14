import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// (313) النقطة في آخر النص: مفيش نص بيظهر للمستخدم بيخلص بنقطة.
///
/// محمد طلب إن النقطة تتشال من آخر أي جملة، والنقط اللي بين الجمل تفضل.
/// التست ده بيمنعها ترجع: بيفشل لو أي قيمة في `strings.dart` (كل اللغات)
/// أو أي نص مكتوب جوّه ويدجت خلص بنقطة واحدة.
///
/// اللي بيتسيبه بقصد: النقاط الثلاث (…)، الأرقام العشرية، الاختصارات
/// (زي `lun.` و`janv.` في أسماء الشهور الفرنساوي والألماني، و`co.` في
/// تنضيف أسماء المحلات)، وأي نقطة جزء من مسار ملف أو إصدار.
void main() {
  const stringsPath = 'lib/core/i18n/strings.dart';

  /// الاختصارات اللي النقطة جزء منها، مش آخر جملة.
  const abbrevFiles = {'lib/core/i18n/names.dart', 'lib/core/notif/capture_cat.dart'};

  bool endsWithSentenceDot(String v) {
    final s = v.trimRight();
    if (s.length < 2) return false;
    if (!s.endsWith('.')) return false;
    if (s.endsWith('..')) return false; // نقاط ثلاث
    if (s.endsWith('\\.')) return false; // نقطة مهربة في ريجيكس
    return true;
  }

  /// بترجع (line, literal) لكل نص بين علامتي تنصيص في الملف.
  List<(int, String, bool)> literals(String src) {
    final out = <(int, String, bool)>[];
    var i = 0, line = 1;
    while (i < src.length) {
      final c = src[i];
      if (c == '\n') {
        line++;
        i++;
        continue;
      }
      if (src.startsWith('//', i)) {
        final j = src.indexOf('\n', i);
        i = j < 0 ? src.length : j;
        continue;
      }
      if (src.startsWith('/*', i)) {
        final j = src.indexOf('*/', i + 2);
        final seg = j < 0 ? src.substring(i) : src.substring(i, j);
        line += '\n'.allMatches(seg).length;
        i = j < 0 ? src.length : j + 2;
        continue;
      }
      if (c == "'" || c == '"') {
        final raw = i > 0 && (src[i - 1] == 'r' || src[i - 1] == 'R');
        var j = i + 1;
        while (j < src.length) {
          if (src[j] == '\\') {
            j += 2;
            continue;
          }
          if (src[j] == c || src[j] == '\n') break;
          j++;
        }
        if (j < src.length && src[j] == c) {
          out.add((line, src.substring(i + 1, j), raw));
          i = j + 1;
          continue;
        }
      }
      i++;
    }
    return out;
  }

  test('313 مفيش قيمة في strings.dart بتخلص بنقطة', () {
    final file = File(stringsPath);
    expect(file.existsSync(), isTrue, reason: 'شغّل التست من جذر المشروع');
    final startRe = RegExp(r"^\s*'([a-z]{2})':\s*\{\s*$");
    final keyRe = RegExp("^(\\s*'([A-Za-z0-9_]+)':\\s*)(['\"])(.*)\\3(,\\s*)\$");

    final hits = <String>[];
    String? lang;
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      final s = startRe.firstMatch(l);
      if (s != null) {
        lang = s.group(1);
        continue;
      }
      if (lang == null) continue;
      if (RegExp(r'^\s*\},?\s*$').hasMatch(l)) {
        lang = null;
        continue;
      }
      final m = keyRe.firstMatch(l);
      if (m == null) continue;
      if (endsWithSentenceDot(m.group(4)!)) {
        hits.add('$lang.${m.group(2)}  →  ${m.group(4)}');
      }
    }
    expect(hits, isEmpty, reason: 'قيم لسه بتخلص بنقطة:\n${hits.join('\n')}');
  });

  test('313 مفيش نص في ويدجت بيخلص بنقطة', () {
    final hits = <String>[];
    final dir = Directory('lib');
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final p = f.path.replaceAll('\\', '/');
      if (p == stringsPath) continue; // مغطّى في التست اللي فوق
      if (abbrevFiles.contains(p)) continue; // اختصارات النقطة جزء منها
      final src = f.readAsStringSync();
      for (final (line, text, raw) in literals(src)) {
        if (raw) continue;
        if (endsWithSentenceDot(text)) hits.add('$p:$line  →  $text');
      }
    }
    expect(hits, isEmpty, reason: 'نصوص لسه بتخلص بنقطة:\n${hits.join('\n')}');
  });

  test('313 اللي ليه معنى فضل زي ما هو', () {
    final s = File(stringsPath).readAsStringSync();
    // الأرقام العشرية
    expect(s, contains('2.5%'));
    // مسار ملف وامتداده
    expect(s, contains('assets/fonts'));
    expect(s, contains('PingAR-Medium.ttf'));
    // النقاط الثلاث
    expect(s, contains('موبايل...'));
    expect(s, contains('بنجهّز الملف…'));
    // النقطة بين جملتين فضلت
    expect(s, contains('بياناتك على جهازك بس'));
    expect(s, contains('الاحتياطي. بياناتك'));
    // الاختصارات
    final names = File('lib/core/i18n/names.dart').readAsStringSync();
    expect(names, contains("'lun.'"));
    expect(names, contains("'janv.'"));
    final cats = File('lib/core/notif/capture_cat.dart').readAsStringSync();
    expect(cats, contains("'co.'"));
  });
}
