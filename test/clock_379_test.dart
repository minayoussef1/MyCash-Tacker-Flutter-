// (379) ساعة ١٢: ص قبل الظهر، م من الظهر، و١٢ في الحالتين.
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/util/format.dart';

void main() {
  int at(int h, int m) => DateTime(2026, 12, 17, h, m).millisecondsSinceEpoch;

  test('clockLabel: الصباح ص والمسا م، و١٢ في الحالتين', () {
    expect(clockLabel(at(0, 5), ar: true), '12:05 ص');
    expect(clockLabel(at(11, 59), ar: true), '11:59 ص');
    expect(clockLabel(at(12, 0), ar: true), '12:00 م');
    expect(clockLabel(at(13, 25), ar: true), '1:25 م');
    expect(clockLabel(at(23, 25), ar: true), '11:25 م');
    expect(clockLabel(at(11, 25), ar: false), '11:25 AM');
    expect(clockLabel(at(23, 25), ar: false), '11:25 PM');
  });

  test('clockLabel: الملي ثانية مش دقايق — عمليتين في نفس الثانية', () {
    final base = at(11, 25);
    expect(clockLabel(base + 1, ar: true), '11:25 ص');
    expect(clockLabel(base + 60000, ar: true), '11:26 ص');
    // لو القيمة اتقريت كأنها دقايق من نص الليل، ٧٢٠ كانت هتطلع ساعة غلط.
    expect(clockLabel(720, ar: true), isNot('12:00 م'));
  });
}
