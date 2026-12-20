// (514) اتجاه الأرقام: عربي (ar_EG) وغربي (en_US) من نفس الدوال.
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/util/format.dart';

void main() {
  test('514 عربي: فاصل ٬ وكسر ٫ وأرقام هندية', () {
    digitStyle = 'arabic';
    expect(fmtNum(1200), '١٬٢٠٠');
    expect(fmtNum(1234567), '١٬٢٣٤٬٥٦٧');
    expect(fmtNum(12345.5), '١٢٬٣٤٥٫٥٠');
    expect(fmtPctNum(10), '١٠');
    expect(fmtPctNum(2.5), '٢٫٥');
    expect(amtText(1500, 'ج.م'), '١٬٥٠٠ ج.م');
  });

  test('514 غربي: نفس القيم بفواصل إنجليزية', () {
    digitStyle = 'western';
    expect(fmtNum(1200), '1,200');
    expect(fmtNum(1234567), '1,234,567');
    expect(fmtNum(12345.5), '12,345.50');
    expect(fmtPctNum(10), '10');
    expect(fmtPctNum(2.5), '2.5');
    expect(amtText(1500, 'ج.م'), '1,500 ج.م');
  });

  test('514 السالب في الاتجاهين', () {
    digitStyle = 'western';
    expect(fmtNum(-1200).contains('1,200'), isTrue);
    digitStyle = 'arabic';
    expect(fmtNum(-1200).contains('١٬٢٠٠'), isTrue);
    digitStyle = 'western';
  });
}
