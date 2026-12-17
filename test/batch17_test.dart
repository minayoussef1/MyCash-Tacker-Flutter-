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
    // (378) الرئيسية خرجت من القايمة: مفيش فيها بلوك رقم بقى. أرقامها
    // بقت صفوف (Fs.sub) والهيرو على Fs.huge — نفس اللي اتغيّر في الشكل
    // الواحد الجديد، ومفيش navTitle فيها برضه.
    for (final f in [
      'lib/ui/tx_detail.dart',
      'lib/ui/look_widgets.dart',
    ]) {
      final s = File(f).readAsStringSync();
      expect(s.contains('Fs.titleL'), isTrue, reason: f);
      expect(s.contains('Fs.navTitle'), isFalse, reason: f);
    }
  });

  // (378) بلوك الرقم القديم اتشال، وبدله صف. نفس التوكينز اللي كان
  // التست بيحرسها: الصف بيقرا التوكنز، وأي مقاس مكتوب بالرقم بيرجّعه.
  test('صف الأرقام في الرئيسية بيقرا التوكنز مش مقاس مكتوب', () {
    final s = File('lib/ui/home_layout.dart').readAsStringSync();
    final row = s.substring(s.indexOf('class _MetricRow'));
    expect(row.contains('fontSize: Fs.sub'), isTrue, reason: 'قيمة الصف');
    expect(row.contains('fontSize: Fs.bodyS'), isTrue, reason: 'تسمية الصف');
    expect(RegExp(r'fontSize:\s*[0-9]').hasMatch(row), isFalse,
        reason: 'مفيش مقاس ثابت في الصف');
    expect(s.contains('Fs.navTitle'), isFalse);
    // (379) رقم الرئيسية بقى في today_card.dart: ٤٤ هو مقاس الكارت نفسه من
    // المواصفة، والباقي بيقرا توكنز.
    final card = File('lib/ui/today_card.dart').readAsStringSync();
    // (383) الحجم بقى توكن Fs.p44 بدل الرقم المكتوب بالإيد.
    expect(card.contains('fontSize: Fs.p44'), isTrue, reason: 'رقم الكارت ٤٤');
    expect(card.contains('Fs.title'), isTrue, reason: 'العملة بتوكن');
    final home = File('lib/ui/home_screen.dart').readAsStringSync();
    expect(home.contains('Fs.huge'), isFalse, reason: 'رقم الهيرو القديم اتشال');
    expect(home.contains('Fs.navTitle'), isFalse);
  });

  test('الوزن واللون ما اتغيّروش: w800 و p.text على العنوانين', () {
    final nav = File('lib/ui/ios_list.dart').readAsStringSync();
    expect(nav, contains('fontSize: Fs.navTitle, fontWeight: FontWeight.w800, color: p.text'));
    final rec = File('lib/ui/receipts_screen.dart').readAsStringSync();
    expect(rec, contains('fontSize: Fs.largeTitle, fontWeight: FontWeight.w800, color: p.text'));
  });
}
