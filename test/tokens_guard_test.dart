import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// (308) التوكنز مصدر واحد: أي رقم مكتوب بالإيد ومساوي لتوكن موجود = فشل.
/// التحويل الميكانيكي بس — الأرقام اللي ملهاش توكن بتفضل زي ما هي.
void main() {
  const fs = {11: 'Fs.cap', 12: 'Fs.small', 13: 'Fs.sub', 14: 'Fs.bodyS',
    15: 'Fs.body', 16: 'Fs.bodyL', 17: 'Fs.title', 20: 'Fs.titleL',
    24: 'Fs.big', 30: 'Fs.huge'};
  const rd = {8: 'Rd.xs', 10: 'Rd.s', 12: 'Rd.m', 14: 'Rd.l', 16: 'Rd.xl', 24: 'Rd.xxl'};
  const sp = {2: 'Sp.x2', 3: 'Sp.x3', 4: 'Sp.x4', 6: 'Sp.x6', 8: 'Sp.x8',
    10: 'Sp.x10', 12: 'Sp.x12', 14: 'Sp.x14', 16: 'Sp.x16', 18: 'Sp.x18',
    20: 'Sp.x20', 24: 'Sp.x24', 28: 'Sp.x28', 30: 'Sp.x30'};

  test('308 مفيش رقم مساوي لتوكن مكتوب بالإيد في الشاشات', () {
    final hits = <String>[];
    final dir = Directory('lib');
    expect(dir.existsSync(), isTrue, reason: 'شغّل التست من جذر المشروع');

    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      if (f.path.contains('theme/tokens.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i];
        if (code.trimLeft().startsWith('//')) continue;
        for (final m in RegExp(r'fontSize: ([0-9]+)(?![\d.])').allMatches(code)) {
          final v = int.tryParse(m.group(1)!);
          if (v != null && fs.containsKey(v)) {
            hits.add('${f.path}:${i + 1}  fontSize: $v  →  ${fs[v]}');
          }
        }
        for (final m in RegExp(r'(?:BorderRadius|Radius)\.circular\(([0-9]+)\)').allMatches(code)) {
          final v = int.tryParse(m.group(1)!);
          if (v != null && rd.containsKey(v)) {
            hits.add('${f.path}:${i + 1}  circular($v)  →  ${rd[v]}');
          }
        }
        for (final m in RegExp(r'EdgeInsets\.(?:all|symmetric|only|fromLTRB)\(([^()]*)\)')
            .allMatches(code)) {
          for (final n in RegExp(r'(?<![\w.])([0-9]+)(?![\w.])').allMatches(m.group(1)!)) {
            final v = int.tryParse(n.group(1)!);
            if (v != null && sp.containsKey(v)) {
              hits.add('${f.path}:${i + 1}  EdgeInsets … $v  →  ${sp[v]}');
            }
          }
        }
      }
    }

    expect(hits, isEmpty, reason: 'أرقام لسه مكتوبة بالإيد:\n${hits.join('\n')}');
  });
}
