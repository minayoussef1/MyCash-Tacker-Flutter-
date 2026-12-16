import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/theme/palette.dart';

/// (356) قرار المستخدم: شيب الأيقونات الرمادي #8E8E93 بقى لون التمييز،
/// والنص الملوّن لازم يوصل ٤.٥:١ على سطحه.
double _ratio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('356 no grey #8E8E93 chips are left in the tree', () {
    final hits = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].toUpperCase().contains('0xFF8E8E93')) {
          hits.add('${f.path}:${i + 1}');
        }
      }
    }
    expect(hits, isEmpty, reason: 'شيب رمادي لسه:\n${hits.join('\n')}');
  });

  test('356 accent text reaches 4.5:1 on the light and dark surfaces', () {
    final light = accentTextOn(Pal.light, const Color(0xFF4F7CFF));
    expect(_ratio(light, const Color(0xFFFFFFFF)), greaterThanOrEqualTo(4.5));
    for (final hex in kAccents.values) {
      final c = hexColor(hex[0]);
      final onLight = accentTextOn(Pal.light, c);
      expect(
          _ratio(onLight, const Color(0xFFFFFFFF)), greaterThanOrEqualTo(4.5),
          reason: hex[0]);
      final onDark = accentTextOn(Pal.dark, c);
      final darkSurface = Pal.dark.card ?? Pal.dark.inp;
      expect(_ratio(onDark, darkSurface), greaterThanOrEqualTo(4.5),
          reason: '${hex[0]} على الداكن');
    }
    // لون التمييز الصريح نفسه ما اتغيّرش (الأيقونات والشيبان)
    expect(accentText(const Color(0xFF306B60), const Color(0xFFFFFFFF)),
        const Color(0xFF306B60));
  });

  test('356 semantic income/expense text stays readable on white', () {
    expect(_ratio(incText(Pal.light), const Color(0xFFFFFFFF)),
        greaterThanOrEqualTo(4.5));
    expect(_ratio(expText(Pal.light), const Color(0xFFFFFFFF)),
        greaterThanOrEqualTo(4.5));
  });
}
