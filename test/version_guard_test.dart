import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// (301) أي رقم نسخة مكتوب بالإيد في أي شاشة = فشل.
///
/// النسخة بتتكتب في مكان واحد: `lib/core/util/build_info.dart` (والـworkflow
/// بيحدّثها من pubspec.yaml). الشاشات بتقرا من الثوابت دي. الاختبار ده بيدوّر
/// على رقم بشكل `1.0` أو `1.1.0` جوّه أي نص في `lib/ui` ويفشل لو لقاه —
/// عشان الباج اللي حصل في «عن التطبيق» و«مساعدة ودعم» ما يتكررش.
void main() {
  test('301 no hand-written version number in a screen', () {
    final reVersion = RegExp(r'(?<![\d.:])\d+\.\d+(?:\.\d+)?(?![\d:%])');
    final reString = RegExp("'([^']*)'" r'|"([^"]*)"');
    final hits = <String>[];

    final dir = Directory('lib/ui');
    expect(dir.existsSync(), isTrue, reason: 'run the test from the package root');

    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i].split('//').first;
        if (!code.contains("'") && !code.contains('"')) continue;
        for (final m in reString.allMatches(code)) {
          final raw = m.group(1) ?? m.group(2) ?? '';
          // ${...} و $var قيم كود مش نص — نشيلهم قبل الفحص
          final text = raw
              .replaceAll(RegExp(r'\$\{[^}]*\}'), '')
              .replaceAll(RegExp(r'\$[A-Za-z_][A-Za-z0-9_]*'), '');
          if (reVersion.hasMatch(text)) {
            hits.add('${f.path}:${i + 1}  «$raw»');
          }
        }
      }
    }

    expect(hits, isEmpty,
        reason: 'رقم النسخة لازم يجي من build_info.dart:\n${hits.join('\n')}');
  });
}
