import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/theme/palette.dart';

// (393) القاعدة: أي لون تمييز، لو حطينا عليه نص أبيض، لازم accentFill يرجّعه
// بلون النص الأبيض عليه يعدّي ٤.٥:١. الأزرق اللي بيعدّي أصلًا بيرجع زي ما هو.
double _vsWhite(Color c) => (1.0 + 0.05) / (c.computeLuminance() + 0.05);

void main() {
  test('393 تحت 3.0 بيتغمّق لـ3.0، وفوقها زي ما هو', () {
    final fails = <String>[];
    for (final e in kAccents.entries) {
      for (final hex in e.value) {
        final c = hexColor(hex);
        final before = _vsWhite(c);
        final f = accentFill(c);
        if (before < 3.0) {
          if (_vsWhite(f) < 3.0) {
            fails.add('${e.key} $hex لسه ${_vsWhite(f).toStringAsFixed(2)}');
          }
          if (f == c) fails.add('${e.key} $hex كان لازم يتغمّق');
        } else if (f != c) {
          fails.add('${e.key} $hex اتغمّق وهو بيعدّي (${before.toStringAsFixed(2)})');
        }
      }
    }
    expect(fails, isEmpty, reason: fails.join(', '));
  });

  test('393 الحالات الشاذة بتتغمّق: كهرماني وأخضر وتركواز', () {
    for (final hex in ['#f59e0b', '#22c55e', '#06b6d4']) {
      final c = hexColor(hex);
      expect(_vsWhite(c), lessThan(3.0));
      expect(_vsWhite(accentFill(c)), greaterThanOrEqualTo(3.0));
    }
  });

  // الأزرق بتاع كارت اليوم بره القاعدة بالاسم: 3.71 يعدّي 3.0 فهو مش هيتغيّر،
  // والقرار إن شكله متعتمد ومايتلمسش.
  test('393 الأزرق والأحمر زي ما هما', () {
    for (final hex in ['#4f7cff', '#ef4444']) {
      final c = hexColor(hex);
      expect(_vsWhite(c), greaterThanOrEqualTo(3.0));
      expect(accentFill(c), c);
    }
  });
}
