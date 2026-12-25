// (560) حارس الـplaceholders: أي نص مترجم بيتعبّى بالكامل، في الأربع لغات،
// وكل صيغة جمع (1 · 2 · 3–10 · 11+) بتتحسب في مكان واحد وبتتعبّى كلها.
//
// اللي اتكسر في ٥٥٩: «عرض {n} عمليات إضافية (+{n})» كان بيتعبّى بـ
// `replaceFirst` فيملا الأول وبس، والثاني بيوصل للشاشة «(+n)». الحارس ده
// بيمنع الصنف كله يرجع في السكوت.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/fill.dart';
import 'package:mycash/core/i18n/strings.dart';

const _langs = ['ar', 'en', 'fr', 'es'];

bool _open(String s) {
  // القيم ممكن تكون بين علامتين مفردة أو مزدوجة (الإنجليزي بيستخدم المزدوجة
  // لما فيها apostrophe: "Today's budget is used up").
  final q = s.trimLeft().startsWith('"') ? '"' : "'";
  var n = 0;
  for (var i = 0; i < s.length; i++) {
    if (s[i] == r'\') {
      i++;
      continue;
    }
    if (s[i] == q) n++;
  }
  return n.isOdd;
}

/// قيم كل اللغات من `strings.dart`. القيم ممكن تكون على أكتر من سطر،
/// فالسطر بيتجمّع لحد ما علامات التنصيص تتقفل.
Map<String, Map<String, String>> _values() {
  final lines =
      File('lib/core/i18n/strings.dart').readAsStringSync().split('\n');
  final out = <String, Map<String, String>>{};
  String? lang;
  var i = 0;
  while (i < lines.length) {
    final l = lines[i];
    final start = RegExp(r"^\s*'([a-z]{2})':\s*\{").firstMatch(l);
    if (start != null) {
      lang = start.group(1);
      out[lang!] = <String, String>{};
      i++;
      continue;
    }
    // قفلة الخريطة: بنصفّر اللغة عشان قيمة طويلة ما تاكلش السطور اللي بعدها.
    if (RegExp(r'^    \},?\s*$').hasMatch(l)) {
      lang = null;
      i++;
      continue;
    }
    final k = RegExp(r"^      '([A-Za-z0-9_]+)':\s*(.*)$").firstMatch(l);
    if (k != null && lang != null) {
      var buf = k.group(2)!;
      while (_open(buf) && i + 1 < lines.length) {
        i++;
        buf += '\n${lines[i]}';
      }
      final v = RegExp(
              "^\"((?:[^\"\\\\]|\\\\.)*)\"|^'((?:[^'\\\\]|\\\\.)*)'",
              dotAll: true)
          .firstMatch(buf.trim());
      if (v != null) {
        final raw = v.group(1) ?? v.group(2) ?? '';
        out[lang]![k.group(1)!] =
            raw.replaceAll(r"\'", "'").replaceAll(r'\"', '"');
      }
    }
    i++;
  }
  return out;
}

void main() {
  final tables = _values();

  test('560 القيم اتقرت للغات الأربعة', () {
    for (final l in _langs) {
      expect(tables[l], isNotNull, reason: 'خريطة $l');
      expect(tables[l]!.length, greaterThan(900), reason: 'خريطة $l صغيرة');
    }
  });

  test('560 كل اللغات عندها نفس الـplaceholders للمفتاح نفسه', () {
    final bad = <String>[];
    for (final key in tables['ar']!.keys) {
      final ar = placeholdersOf(tables['ar']![key]!).toSet();
      for (final l in _langs.skip(1)) {
        final v = tables[l]![key];
        if (v == null) continue; // الـparity test التاني بيتكفل بالمفاتيح
        final other = placeholdersOf(v).toSet();
        if (!ar.containsAll(other) || !other.containsAll(ar)) {
          bad.add('$key [$l] ar=$ar $l=$other');
        }
      }
    }
    expect(bad, isEmpty, reason: 'placeholders مختلفة:\n${bad.join('\n')}');
  });

  test('560 كل قالب بيتعبّى كله — مفيش {x} بيفضل بعد fill', () {
    final bad = <String>[];
    for (final l in _langs) {
      tables[l]!.forEach((key, v) {
        final vars = {for (final p in placeholdersOf(v)) p: 'X'};
        final out = fill(v, vars);
        if (hasPlaceholder(out)) bad.add('$l/$key → $out');
      });
    }
    expect(bad, isEmpty, reason: 'placeholders مش متعبّية:\n${bad.join('\n')}');
  });

  test('560 صيغة الجمع على الحدود: 0 1 2 3 4 11 100', () {
    const counts = [0, 1, 2, 3, 4, 11, 100];
    for (final n in counts) {
      final more = moreRowsLabelFor(const Tr('ar').t, n);
      // علامات الاتجاه (LRM) جوه القالب بتخلط النص، فبنشيلها قبل الفحص.
      final plain = more.replaceAll('\u200E', '').replaceAll('\u200F', '');
      expect(hasPlaceholder(more), isFalse, reason: '«عرض كمان» عند $n: $more');
      expect(plain.contains('(+$n)'), isTrue,
          reason: 'الرقم لازم يبان جوه (+…): $more');

      final since = sinceLabelFor(const Tr('ar').t, n);
      expect(hasPlaceholder(since), isFalse, reason: '«من كام شهر» عند $n: $since');
    }
    // والفرع بيتغيّر مع الرقم: ٣ ياخد few، ١١ ياخد many
    expect(pluralKey('log_more', 1), 'log_more_1');
    expect(pluralKey('log_more', 2), 'log_more_2');
    expect(pluralKey('log_more', 3), 'log_more_few');
    expect(pluralKey('log_more', 10), 'log_more_few');
    expect(pluralKey('log_more', 11), 'log_more_many');
    expect(pluralKey('log_more', 100), 'log_more_many');
  });

  test('560 مفيش تعبئة بـreplaceFirst لمفتاح متغيّر', () {
    // القالب بيتغيّر مع الرقم، فـreplaceFirst مش بيعرف يملأ التاني.
    final bad = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final src = f.readAsStringSync();
      for (final m in RegExp(r"\.t\(\s*([A-Za-z_][A-Za-z0-9_]*)\s*\)\s*\.replaceFirst\('\{")
          .allMatches(src)) {
        bad.add('${f.path}: ${m.group(1)}');
      }
    }
    expect(bad, isEmpty,
        reason: 'تعبئة مفتاح متغيّر لازم تبقى بـfill:\n${bad.join('\n')}');
  });

  test('560 replaceFirst مسموح بس لما الـplaceholder يبقى مرة واحدة', () {
    final bad = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final lines = f.readAsStringSync().split('\n');
      for (var i = 0; i < lines.length; i++) {
        final m = RegExp(r"replaceFirst\('\{([A-Za-z0-9_]+)\}'")
            .firstMatch(lines[i]);
        if (m == null) continue;
        final ph = m.group(1)!;
        // بنبص لفوق ٤ سطور: المفتاح ممكن يكون في سطر سابق (سلسلة).
        final win = lines.sublist(i > 4 ? i - 4 : 0, i + 1).join('\n');
        for (final k in RegExp(r"t\(\s*'([A-Za-z0-9_]+)'\s*\)")
            .allMatches(win)) {
          final v = tables['ar']![k.group(1)!];
          if (v == null) continue;
          final n = '{${ph}}'.allMatches(v).length;
          if (n > 1) {
            bad.add('${f.path}:${i + 1} ${k.group(1)} فيها {$ph} ×$n');
          }
        }
      }
    }
    expect(bad, isEmpty,
        reason: 'replaceFirst على placeholder متكرر:\n${bad.join('\n')}');
  });

  test('560 مفيش علامة placeholder أجنبية في النصوص', () {
    // %s · %d · %1$s · (+n) · {count} من غير ما حد يعبّيها
    final bad = <String>[];
    final foreign = RegExp(r'%[0-9$]*[sd]|\(\+n\)|\{\{|\}\}');
    for (final l in _langs) {
      tables[l]!.forEach((key, v) {
        if (foreign.hasMatch(v)) bad.add('$l/$key → $v');
      });
    }
    expect(bad, isEmpty, reason: 'علامات مش بتتعبّى:\n${bad.join('\n')}');
  });

  test('560 كل placeholder في النصوص بيتعبّى في الكود', () {
    final src = StringBuffer();
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      if (f.path.endsWith('i18n/strings.dart')) continue;
      src.write(f.readAsStringSync());
    }
    final code = src.toString();
    final missing = <String>{};
    for (final l in _langs) {
      tables[l]!.forEach((key, v) {
        for (final p in placeholdersOf(v)) {
          // التعبئة إما `replaceFirst('{x}')` أو خريطة `fill(..., {'x': ...})`.
          final byChain = code.contains('{$p}');
          final byMap = code.contains("'$p':");
          if (!byChain && !byMap) missing.add('$p ($key)');
        }
      });
    }
    expect(missing, isEmpty,
        reason: 'placeholders محدش بيعبّيها:\n${missing.join('\n')}');
  });
}
