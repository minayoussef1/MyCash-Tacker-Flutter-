import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/util/build_info.dart';

/// (300) النسخة اللي بتتعرض في «عن التطبيق» لازم تكون هي نفسها اللي في
/// pubspec.yaml. الخطوة دي بتمسك أي بناء يدوي من غير الـworkflow.
void main() {
  test('300 build info the about version comes from pubspec', () {
    final pub = File('pubspec.yaml').readAsStringSync();
    final m = RegExp(r'^version:\s*([0-9][0-9.]*)\+([0-9]+)',
            multiLine: true)
        .firstMatch(pub);
    expect(m, isNotNull, reason: 'pubspec.yaml has no "version: x.y.z+N" line');
    expect(kAppVersion, m!.group(1));
    expect(kBuildNumber, int.parse(m.group(2)!));
  });

  test('300 build info the phase label is built from the two numbers', () {
    expect(kBuildPhase, '$kAppVersion+$kBuildNumber');
  });
}
