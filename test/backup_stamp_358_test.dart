import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/i18n/strings.dart';
import 'package:mycash/core/util/backup_stamp.dart';
import 'package:mycash/core/util/format.dart';

void main() {
  const ar = Tr('ar');
  const en = Tr('en');
  final now = DateTime(2026, 12, 16, 15, 5);

  group('358 ختم آخر نسخة', () {
    test('الختم الجديد فيه وقت', () {
      final s = backupStampNow(DateTime(2026, 12, 15, 21, 40));
      expect(s.contains('T'), isTrue);
      expect(DateTime.tryParse(s), isNotNull);
      expect(backupStampHasTime(s), isTrue);
    });

    test('الختم القديم (تاريخ بس) بيتقرأ من غير وقت', () {
      const old = '2026-12-15';
      expect(backupStampHasTime(old), isFalse);
      expect(DateTime.tryParse(old), isNotNull);
      expect(backupWhenLabel(old, ar.t, 'ar', now: now), 'امبارح');
    });

    test('الختم الجديد بيتعرض بالوقت المحلي', () {
      final raw = DateTime(2026, 12, 15, 21, 40).toIso8601String();
      expect(backupWhenLabel(raw, ar.t, 'ar', now: now), 'امبارح 9:40 م');
      expect(backupWhenLabel(raw, en.t, 'en', now: now), 'Yesterday 9:40 PM');
    });

    test('اليوم الحالي بيتعرض «النهارده» + الوقت', () {
      final raw = DateTime(2026, 12, 16, 9, 5).toIso8601String();
      expect(backupWhenLabel(raw, ar.t, 'ar', now: now), 'النهارده 9:05 ص');
    });

    test('الأقدم من امبارح بيتعرض بالتاريخ', () {
      expect(backupWhenLabel('2026-12-01', ar.t, 'ar', now: now), '1 ديسمبر');
      final raw = DateTime(2026, 12, 1, 13, 0).toIso8601String();
      expect(backupWhenLabel(raw, ar.t, 'ar', now: now), '1 ديسمبر 1:00 م');
    });

    test('مفيش نسخة خالص', () {
      expect(backupWhenLabel(null, ar.t, 'ar', now: now), 'لسه مفيش نسخة');
      expect(backupWhenLabel('', ar.t, 'ar', now: now), 'لسه مفيش نسخة');
    });

    test('قيمة مش مفهومة بترجع زي ما هي مش بتختفي', () {
      expect(backupWhenLabel('مش تاريخ', ar.t, 'ar', now: now), 'مش تاريخ');
    });

    test('الترحيل: القيمة القديمة اللي كتبها isoDay لسه بتتحول لختم كامل', () {
      final old = isoDay(DateTime(2026, 12, 15, 21, 40));
      expect(old.length, 10);
      expect(backupStampHasTime(old), isFalse);
      final parsed = DateTime.tryParse(old)!;
      expect(parsed.year, 2026);
      expect(parsed.month, 12);
      expect(parsed.day, 15);
    });
  });
}
