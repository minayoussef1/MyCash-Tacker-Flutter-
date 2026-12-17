import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/theme/palette.dart';
import 'package:mycash/core/util/memo.dart';

double _lin(double v) =>
    v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

double _lum(Color c) =>
    0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);

/// (391) النسبة الحقيقية: اللون الشفاف بيتحسب مركّب على الخلفية، مش خام.
/// قبل كده كان بيقيس 0x3C3C43 من غير ألفا، فكان بيعدّي 9:1 وهو على الشاشة
/// 3.3:1 — تست بيقيس حاجة تانية غير اللي المستخدم شايفها.
Color _over(Color fg, Color bg) {
  final a = fg.a;
  return Color.from(
    alpha: 1,
    red: fg.r * a + bg.r * (1 - a),
    green: fg.g * a + bg.g * (1 - a),
    blue: fg.b * a + bg.b * (1 - a),
  );
}

double _ratio(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  final hi = math.max(la, lb), lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('289 memo', () {
    test('the same key is computed once, a new list is a new key', () {
      var calls = 0;
      final m = Memo<int>();
      final tx = <Tx>[];
      int make() => ++calls;
      expect(m.of(tx, make), 1);
      expect(m.of(tx, make), 1, reason: 'same list, same result');
      expect(calls, 1);
      expect(m.of(<Tx>[], make), 2, reason: 'a new list is a new key');
      expect(calls, 2);
    });

    test('a changed filter value is a new key', () {
      final m = Memo<String>();
      final tx = <Tx>[];
      expect(m.of((tx, 'a'), () => 'a'), 'a');
      expect(m.of((tx, 'b'), () => 'b'), 'b');
      expect(m.of((tx, 'a'), () => 'a'), 'a');
    });
  });

  group('289 secondary text contrast', () {
    test('the light greys clear 4.5:1 on the page and on white', () {
      for (final pal in [Pal.light, Pal.glassLight]) {
        final onPage = _ratio(_over(pal.mut, pal.page), pal.page);
        final onWhite =
            _ratio(_over(pal.mut, const Color(0xFFFFFFFF)), const Color(0xFFFFFFFF));
        expect(onPage, greaterThanOrEqualTo(4.5),
            reason: 'mut on the page colour: ${onPage.toStringAsFixed(2)}:1');
        expect(onWhite, greaterThanOrEqualTo(4.5),
            reason: 'mut on white: ${onWhite.toStringAsFixed(2)}:1');
      }
    });

    // (380) اتغيّر بقرار: النص الثانوي بقى قيم أبل نفسها في الثيمين —
    // light rgba(60,60,67,.60) = 0x3C3C4399، dark rgba(235,235,245,.60) =
    // 0xEBEBF599 (colors.dart:396). ملاحظة صريحة: على #F2F2F7 النسبة
    // الفعلية للنص الثانوي الفاتح حوالي 3.3:1 لأن اللون شفاف، ودي نسبة أبل
    // نفسها مش غلطة في التست — التست بيقيس اللون المجرّد من غير ألفا.
    // (391) القاعدة مش البايت: نسبة النص الثانوي على خلفيته لازم تعدّي 4.5،
    // في الثيمين. أبل بتحط 60٪ شفافية، وده على #F2F2F7 بيطلع 3.3:1 — عشان
    // كده عندنا 73٪ في الفاتح. الرقم المسموح هو النسبة، مش اللون.
    test('secondary text clears 4.5:1 in both themes', () {
      final pairs = <(Pal, Color)>[
        (Pal.light, const Color(0xFFFFFFFF)),
        (Pal.glassLight, const Color(0xFFFFFFFF)),
        (Pal.dark, Pal.dark.panel),
      ];
      for (final (pal, surface) in pairs) {
        final r = _ratio(_over(pal.mut, surface), surface);
        expect(r, greaterThanOrEqualTo(4.5),
            reason: 'mut على السطح: ${r.toStringAsFixed(2)}:1');
      }
    });
  });

  group('290 accessibility wrappers', () {
    String read(String p) => File(p).readAsStringSync();

    test('the six places carry a Semantics or a semantic label', () {
      // (406) زرار + اتشال من الدوك، فاسمه add_tx مش موجود فيه خلاص.
      // اللي لسه مطلوب هو إن تابات الدوك ليها Semantics: كل تاب بيتعلن
      // كزرار مختار أو لأ، مش أيقونة ساكتة.
      expect(read('lib/ui/dock.dart'), contains('Semantics('));
      expect(read('lib/ui/dock.dart'), contains('excludeSemantics: true'));
      expect(read('lib/ui/ios_list.dart'), contains('toggled: value'));
      expect(read('lib/ui/kit.dart'), contains('toggled: value'));
      expect(read('lib/ui/ios_feedback.dart'), contains('liveRegion: true'));
      expect(read('lib/core/storage/attach.dart'), contains("'a11y_receipt'"));
      expect(read('lib/core/storage/attach.dart'), contains("'a11y_voice'"));
      expect(read('lib/ui/ios_list.dart'), contains("'a11y_back'"));
      expect(read('lib/ui/reports_screen.dart'), contains("t('a11y_prev')"));
      expect(read('lib/ui/tx_row.dart'), contains("t('tx_row_hint')"));
    });

    test('every new label exists in Arabic and in English', () {
      final s = read('lib/core/i18n/strings.dart');
      for (final k in [
        'a11y_back',
        'a11y_prev',
        'a11y_next',
        'a11y_receipt',
        'a11y_voice',
        'tx_row_hint',
      ]) {
        expect("'$k':".allMatches(s).length, 2,
            reason: '$k must exist in ar and en');
      }
    });
  });

  group('291 token migration', () {
    const files = [
      'lib/ui/commit_pages.dart',
      'lib/ui/home_extras.dart',
      'lib/ui/reports_screen.dart',
      'lib/ui/appearance_screens.dart',
      'lib/ui/add_screen.dart',
    ];

    test('the five biggest screens use Fs and Rd where a token is exact', () {
      for (final f in files) {
        final s = File(f).readAsStringSync();
        for (final n in [
          '11',
          '12',
          '13',
          '14',
          '15',
          '16',
          '17',
          '20',
          '24'
        ]) {
          expect(s.contains('fontSize: $n,'), isFalse,
              reason: '$f still has a raw fontSize: $n');
          expect(s.contains('fontSize: $n)'), isFalse,
              reason: '$f still has a raw fontSize: $n');
        }
        for (final n in ['8', '10', '12', '14', '16', '24']) {
          expect(s.contains('BorderRadius.circular($n)'), isFalse,
              reason: '$f still has a raw radius $n');
        }
      }
    });
  });
}
