import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/log/crash_log.dart';

void main() {
  test('log: amounts are masked out of the error text', () {
    final s = CrashLog.scrub('FormatException: could not read 1234567.50 for كارفور');
    expect(s.contains('1234567'), isFalse);
    expect(s.contains('50'), isTrue, reason: 'a 2-digit run is allowed to stay');
    expect(s.contains('كارفور'), isTrue);
  });

  test('log: short numbers stay readable', () {
    expect(CrashLog.scrub('index 5 out of range'), 'index 5 out of range');
  });

  test('log: the entry head is one line and bounded', () {
    final e = CrashEntry(
      at: DateTime(2026, 12, 10, 17, 30),
      kind: 'flutter',
      error: 'boom\nsecond line ${'x' * 400}',
      stack: '#0 main',
      device: 'Pixel · Android 14',
    );
    expect(e.head.contains('\n'), isFalse);
    expect(e.head.length <= 161, isTrue);
  });

  test('log: an entry round-trips through json', () {
    final e = CrashEntry(
      at: DateTime(2026, 12, 10, 17, 30),
      kind: 'async',
      error: 'boom',
      stack: '#0 main',
      device: 'Pixel',
    );
    final back = CrashEntry.fromJson(e.toJson());
    expect(back, isNotNull);
    expect(back!.error, 'boom');
    expect(back.at, e.at);
  });
}
