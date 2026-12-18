// (449) صيغة العدد العربي: ١ مفرد، ٢ مثنى، ٣–١٠ جمع، ١١+ مفرد.
// القاعدة كانت موجودة في arPlural؛ اللي اتضاف هنا الصيغ المعرّفة اللي
// بتتقرا بعد فعل («حفظ العمليتين») + اختبارات بتحرس القاعدة نفسها.
//   flutter test test/ar_count_449_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/util/format.dart';

void main() {
  tearDown(() => digitStyle = 'western');

  test('449 القاعدة: ١ / ٢ / ٣–١٠ / ١١+ وأخبار المية', () {
    const o = 'عملية', t = 'عمليتين', f = 'عمليات', m = 'عملية';
    expect(arPlural(1, o, t, f, m), 'عملية');
    expect(arPlural(2, o, t, f, m), 'عمليتين');
    expect(arPlural(3, o, t, f, m), 'عمليات');
    expect(arPlural(10, o, t, f, m), 'عمليات');
    expect(arPlural(11, o, t, f, m), 'عملية');
    expect(arPlural(25, o, t, f, m), 'عملية');
    // القاعدة بتتحكم بآخر رقمين: ١٠٣ زي ٣، و١١١ زي ١١.
    expect(arPlural(103, o, t, f, m), 'عمليات');
    expect(arPlural(111, o, t, f, m), 'عملية');
  });

  test('449 الصيغة اللي بعد «حفظ»: معرّفة ومثنى صحيح', () {
    digitStyle = 'arabic';
    expect(opsCountLabel(1), 'العملية');
    expect(opsCountLabel(2), 'العمليتين');
    expect(opsCountLabel(3), 'الـ٣ عمليات');
    expect(opsCountLabel(10), 'الـ١٠ عمليات');
    expect(opsCountLabel(11), 'الـ١١ عملية');
    expect(opsCountLabel(103), 'الـ١٠٣ عمليات');
  });

  test('449 إنجليزي: operation / operations', () {
    expect(opsCountLabel(1, isAr: false), '1 operation');
    expect(opsCountLabel(2, isAr: false), '2 operations');
    expect(opsCountLabel(11, isAr: false), '11 operations');
  });

  test('449 arCount بيركّب الرقم على الصيغة', () {
    digitStyle = 'arabic';
    expect(arCount(3, 'عملية', 'عمليتين', 'عمليات', 'عملية'), '٣ عمليات');
    expect(arCount(11, 'عملية', 'عمليتين', 'عمليات', 'عملية'), '١١ عملية');
  });
}
