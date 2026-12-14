import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/theme/tokens.dart';

/// (323) مقياس الخط: عنوان التنقل ١٧ والعنوان الكبير ٣٤ زي iOS، من غير ما
/// الأرقام والإيموجي اللي بتشارك التوكنز القديمة تتحرك.
void main() {
  test('التوكنز الجديدة بالمقاس الصح', () {
    expect(Fs.navTitle, 17);
    expect(Fs.largeTitle, 34);
  });

  test('titleL و huge ما اتغيّروش (الأرقام والإيموجي)', () {
    expect(Fs.titleL, 20);
    expect(Fs.huge, 30);
  });

  test('شريط التنقل بيقرا navTitle', () {
    final s = File('lib/ui/ios_list.dart').readAsStringSync();
    expect(s, contains('fontSize: Fs.navTitle'));
    // عنوان IosSubHeader مش titleL خلاص
    final i = s.indexOf('class IosSubHeader');
    final j = s.indexOf('class IosBackButton');
    final head = s.substring(i, j);
    expect(head.contains('Fs.navTitle'), isTrue);
    expect(head.contains('Fs.titleL'), isFalse);
  });

  test('العناوين الكبيرة التلاتة بتقرا largeTitle', () {
    for (final f in [
      'lib/ui/wallets_screen.dart',
      'lib/ui/receipts_screen.dart',
      'lib/ui/plan_screen.dart',
    ]) {
      final s = File(f).readAsStringSync();
      expect(s.contains('Fs.largeTitle'), isTrue, reason: f);
    }
  });

  test('الأرقام لسه على titleL (مش اتغيّرت مع العنوان)', () {
    // يوم في شريط الأيام، رقم في tile، رقم في تفاصيل حركة
    // (325) add_screen خرج من القايمة: عنوان الهيدر فيه بقى navTitle زي أي
    // شريط تنقل، والأرقام اللي جواه لسه على titleL.
    for (final f in [
      'lib/ui/home_screen.dart',
      'lib/ui/tx_detail.dart',
      'lib/ui/look_widgets.dart',
    ]) {
      final s = File(f).readAsStringSync();
      expect(s.contains('Fs.titleL'), isTrue, reason: f);
      expect(s.contains('Fs.navTitle'), isFalse, reason: f);
    }
  });

  test('الوزن واللون ما اتغيّروش: w800 و p.text على العنوانين', () {
    final nav = File('lib/ui/ios_list.dart').readAsStringSync();
    expect(nav, contains('fontSize: Fs.navTitle, fontWeight: FontWeight.w800, color: p.text'));
    final rec = File('lib/ui/receipts_screen.dart').readAsStringSync();
    expect(rec, contains('fontSize: Fs.largeTitle, fontWeight: FontWeight.w800, color: p.text'));
  });
}
