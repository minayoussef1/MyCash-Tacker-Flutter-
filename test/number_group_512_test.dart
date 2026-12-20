// (512) منسّق الأرقام: فاصل واحد، وكسرين بالكتير، والفاصل بيتحط وأنت بتكتب.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/ui/field_dec.dart';

String type(List<String> keys) {
  const f = NumberGroupFormatter();
  var v = const TextEditingValue(text: '');
  for (final k in keys) {
    final next = TextEditingValue(
      text: v.text + k,
      selection: TextSelection.collapsed(offset: v.text.length + k.length),
    );
    v = f.formatEditUpdate(v, next);
  }
  return v.text;
}

void main() {
  test('512 الخانات بتتجمّع وأنت بتكتب', () {
    expect(type(['1', '2', '3', '4', '5', '6', '7']), '1,234,567');
    expect(type(['9', '9', '9']), '999');
    expect(type(['1', '0', '0', '0']), '1,000');
  });

  test('512 فاصلة عشرية واحدة وكسرين بالكتير', () {
    expect(type(['1', '2', '.', '3', '4', '5']), '12.34');
    expect(type(['1', '2', '.', '3', '.', '4']), '12.34');
    expect(type(['1', '2', '.', '3']), '12.3');
  });

  test('512 الفاصلة لوحدها مسموحة والكتابة بعدها شغالة', () {
    expect(type(['1', '2', '.']), '12.');
    expect(type(['1', '2', '.', '0', '5']), '12.05');
  });

  test('512 الحروف مش بتدخل، والفاضي بيفضل فاضي', () {
    expect(type(['a', 'b']), '');
    expect(type(['1', 'a', '2']), '12');
  });

  test('512 السالب بيتحفظ', () {
    expect(type(['-', '1', '2', '3', '4']), '-1,234');
  });
}
