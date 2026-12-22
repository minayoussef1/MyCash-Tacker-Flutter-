// (530) النسخة اليومية: الحساب بأيام التقويم، والتحذير بعد يومين.
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/models/models.dart';
import 'package:mycash/core/storage/drive_auto.dart';

AppData _d(Map<String, dynamic> rest) => AppData(
      settings: const Settings(cur: 'ج.م', lang: 'ar', done: true, startDay: 1),
      tx: const [],
      wallets: const [],
      rest: rest,
    );

void main() {
  test('530 آخر نسخة ١١ بالليل: اليوم اللي بعده مستحق', () {
    final now = DateTime.now();
    final y = now.subtract(const Duration(days: 1));
    final last = DateTime(y.year, y.month, y.day, 23, 0);
    final d = _d({'driveAuto': 'daily', 'lastAutoBk': last.toIso8601String()});
    // لو الفرق أقل من ٢٤ ساعة كان زمانه false — دلوقتي يوم تقويم جديد = true
    expect(DriveAuto.due(d), isTrue);
  });

  test('530 نفس اليوم: مش مستحق', () {
    final now = DateTime.now();
    final last = DateTime(now.year, now.month, now.day, 0, 5);
    final d = _d({'driveAuto': 'daily', 'lastAutoBk': last.toIso8601String()});
    expect(DriveAuto.due(d), isFalse);
  });

  test('530 مفيش نسخة قبل كده: مستحق', () {
    expect(DriveAuto.due(_d({'driveAuto': 'daily'})), isTrue);
  });

  test('530 مقفول: مش مستحق ومش قديم', () {
    final d = _d({'driveAuto': 'off'});
    expect(DriveAuto.due(d), isFalse);
    expect(DriveAuto.stale(d), isFalse);
  });

  test('530 أسبوعي: مابيبقاش مستحق كل يوم', () {
    final now = DateTime.now();
    final y = now.subtract(const Duration(days: 1));
    final d = _d({
      'driveAuto': 'weekly',
      'lastAutoBk': DateTime(y.year, y.month, y.day, 23).toIso8601String()
    });
    expect(DriveAuto.due(d), isFalse);
  });

  test('530 التحذير: أكتر من يومين', () {
    final now = DateTime.now();
    final y = now.subtract(const Duration(days: 4));
    final d = _d({
      'driveAuto': 'daily',
      'lastAutoBk': DateTime(y.year, y.month, y.day, 12).toIso8601String()
    });
    expect(DriveAuto.stale(d), isTrue);
  });

  test('530 التحذير: يومين بالظبط مش قديم', () {
    final now = DateTime.now();
    final y = now.subtract(const Duration(days: 2));
    final d = _d({
      'driveAuto': 'daily',
      'lastAutoBk': DateTime(y.year, y.month, y.day, 12).toIso8601String()
    });
    expect(DriveAuto.stale(d), isFalse);
  });
}
