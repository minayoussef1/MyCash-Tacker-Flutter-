import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// (309) عيلة أيقونات واحدة: مفيش `Icons.` (Material) في الكود.
/// البصمة ليها أيقونة مخصصة في `app_icons.dart` لأن CupertinoIcons مفيهاش بصمة.
void main() {
  test('309 مفيش أيقونة Material في lib', () {
    final hits = <String>[];
    final dir = Directory('lib');
    expect(dir.existsSync(), isTrue, reason: 'شغّل التست من جذر المشروع');

    final re = RegExp(r'(?<!Cupertino)\bIcons\.([a-zA-Z0-9_]+)');
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('//')) continue;
        for (final m in re.allMatches(lines[i])) {
          hits.add('${f.path}:${i + 1}  Icons.${m.group(1)}');
        }
      }
    }

    expect(hits, isEmpty,
        reason: 'أيقونات Material لسه موجودة (استخدم CupertinoIcons أو FingerprintIcon):\n${hits.join('\n')}');
  });
}
