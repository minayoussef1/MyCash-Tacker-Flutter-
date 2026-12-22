import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// (322) ما فيش أزرار مادة ولا شيتات مادة في الشاشات اللي اتحوّلت.
void main() {
  const converted = [
    'lib/ui/sms_sheets.dart',
    'lib/ui/env_diag_card.dart',
    'lib/ui/drive_backup_screen.dart',
    'lib/ui/tour_screen.dart',
    'lib/core/security/app_lock.dart',
    'lib/ui/onboarding_screen.dart',
    'lib/ui/consent_screen.dart',
    'lib/ui/add_screen.dart',
    'lib/ui/reminders_screen.dart',
    'lib/ui/wallets_screen.dart',
  ];

  test('مفيش TextButton/FilledButton/OutlinedButton/IconButton في الشاشات دي',
      () {
    for (final f in converted) {
      final s = File(f).readAsStringSync();
      for (final w in [
        'TextButton(',
        'FilledButton(',
        'OutlinedButton',
        'IconButton('
      ]) {
        expect(s.contains(w), isFalse, reason: '$f لسه فيه $w');
      }
    }
  });

  test('showAppSheet بيرجّع نتيجة (عشان شيت الفلتر)', () {
    final s = File('lib/ui/stack_menu.dart').readAsStringSync();
    expect(s, contains('Future<T?> showAppSheet<T>('));
    expect(s, contains('PageRouteBuilder<T?>'));
    expect(s, contains('push<T?>'));
    // شيت الفلتر لسه بيرجع نفس الـtuple من ٧
    final log = File('lib/ui/log_screen.dart').readAsStringSync();
    // (335) المقارنة بعد شيل المسافات عشان الـformatter يقدر يكسر الـgeneric
    // على أكتر من سطر من غير ما الاختبار يقع.
    expect(
        log.replaceAll(RegExp(r'\s+'), ''),
        contains(
            'showAppSheet<(String,String,String,String,String,String,String,String,String,String,String)>'));
    // (530) الفلتر بقى بيرجّع ١١: التسعة + فيه مرفق + نوع الفاتورة
    expect(log, contains('r.\$10'));
    expect(log, contains('r.\$11'));
    // (335) الفلتر بقى بيرجّع ٩: السبعة القديمة + الفترة من/إلى
    expect(log, contains('r.\$7'));
    expect(log, contains('r.\$8'));
    expect(log, contains('r.\$9'));
  });

  test('الـCTA متطابق مع اللي كان: ٥٠ ارتفاع، ٢٦ حافة، نفس التعطيل', () {
    for (final f in [
      'lib/ui/onboarding_screen.dart',
      'lib/ui/consent_screen.dart'
    ]) {
      final s = File(f).readAsStringSync();
      expect(s, contains('height: 50'), reason: f);
      expect(s, contains('BorderRadius.circular(26)'), reason: f);
      expect(s, contains('withValues(alpha: .35)'), reason: f);
      expect(s, contains('withValues(alpha: .38)'), reason: f);
    }
  });
}
