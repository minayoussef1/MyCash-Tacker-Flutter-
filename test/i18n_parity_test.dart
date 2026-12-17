import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/cats.dart';

// (391) حارس الجدول: اللغتين لازم يكونوا نفس المفاتيح بالظبط، وكل مفتاح
// مستخدم في الكود لازم يكون موجود في الاتنين. ده اللي بيمنع إن مفتاح ينضاف
// بالعربي بس، أو يتشال من لغة ويفضل في التانية، ويظهر عربي لواحد إنجليزي.
//
// الاستثناءات المسموحة: مفيش. لو احتجنا واحد، يتكتب هنا بسبب في سطر.
const allowMissing = <String>{};

Map<String, Set<String>> _tables() {
  final lines = File('lib/core/i18n/strings.dart').readAsLinesSync();
  final out = <String, Set<String>>{};
  String? cur;
  for (final l in lines) {
    final start = RegExp(r"^    '([a-z]{2})': \{").firstMatch(l);
    if (start != null) {
      cur = start.group(1);
      out[cur!] = <String>{};
      continue;
    }
    final key = RegExp(r"^      '([A-Za-z0-9_]+)':").firstMatch(l);
    if (key != null && cur != null) out[cur]!.add(key.group(1)!);
  }
  return out;
}

void main() {
  test('391 ar و en نفس المفاتيح بالظبط', () {
    final t = _tables();
    final ar = t['ar']!, en = t['en']!;
    final onlyAr = ar.difference(en).difference(allowMissing);
    final onlyEn = en.difference(ar).difference(allowMissing);
    expect(onlyAr, isEmpty, reason: 'مفاتيح عربي بس: ${onlyAr.toList()..sort()}');
    expect(onlyEn, isEmpty, reason: 'مفاتيح إنجليزي بس: ${onlyEn.toList()..sort()}');
  });

  test('391 كل مفتاح مستخدم في الكود موجود في اللغتين', () {
    final t = _tables();
    final used = <String>{};
    final re = RegExp(r"""\bt\(\s*'([A-Za-z0-9_]+)'\s*\)""");
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      if (f.path.endsWith('i18n/strings.dart')) continue;
      for (final m in re.allMatches(f.readAsStringSync())) {
        used.add(m.group(1)!);
      }
    }
    expect(used.length, greaterThan(200), reason: 'الفحص مش لاقي مفاتيح — الشكل اتغيّر');
    final missingAr = used.difference(t['ar']!).difference(allowMissing);
    final missingEn = used.difference(t['en']!).difference(allowMissing);
    expect(missingAr, isEmpty, reason: 'مستخدم ومش في ar: ${missingAr.toList()..sort()}');
    expect(missingEn, isEmpty, reason: 'مستخدم ومش في en: ${missingEn.toList()..sort()}');
  });

  // (397) فئة مدمجة جديدة ما ينفعش تنزل من غير ترجمة: الاسم هو المفتاح
  // المخزّن، والترجمة بتحصل وقت العرض في catLabel.
  test('397 كل فئة مدمجة ليها ترجمة إنجليزي', () {
    final missing = <String>[];
    for (final c in [...kExpenseCats, ...kIncomeCats]) {
      final name = c.$2;
      final en = catLabel(name, 'en');
      if (en.trim().isEmpty || en == name) missing.add(name);
      if (catLabel(name, 'ar') != name) missing.add('$name (ar)');
    }
    expect(missing, isEmpty, reason: 'فئات من غير ترجمة: ${missing.toList()}');
  });
}
