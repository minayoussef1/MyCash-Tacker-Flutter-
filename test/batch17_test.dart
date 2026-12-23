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

  // (378) بلوك الرقم القديم اتشال، وبدله صف. (526) صف الأرقام نفسه اتشال
  // مع `home_layout.dart` — الجزء الحي اللي فضل هو اللي بيتحرس هنا: رقم
  // الكارت والرئيسية بيقروا توكنز مش مقاس مكتوب بالإيد.
  test('رقم الكارت والرئيسية بيقروا توكنز', () {
    final card = File('lib/ui/today_card.dart').readAsStringSync();
    // (487) رقم الكارت كبر من p44 لـ p62 في الشكل الجديد (الرقم هو بطل
    // الكارت الأزرق). الحارس لسه شغال: الرقم بيتقرا من توكن، مش مقاس إيد.
    expect(card.contains('fontSize: Fs.p62'), isTrue, reason: 'رقم الكارت ٦٢');
    // (488) العملة كبرت مع الرقم لما الهيرو بقى p62، فبقت على Fs.big.
    // الحارس على إنها بتتقرا من توكن، مش على اسم التوكن نفسه.
    expect(card.contains('Fs.big'), isTrue, reason: 'العملة بتوكن');
    final home = File('lib/ui/home_screen.dart').readAsStringSync();
    expect(home.contains('Fs.huge'), isFalse, reason: 'رقم الهيرو القديم اتشال');
    expect(home.contains('Fs.navTitle'), isFalse);
  });

  test('الوزن واللون ما اتغيّروش: w800 و p.text على العنوانين', () {
    final nav = File('lib/ui/ios_list.dart').readAsStringSync();
    expect(nav, contains('fontSize: Fs.navTitle, fontWeight: FontWeight.w800, color: p.text'));
  });
}
