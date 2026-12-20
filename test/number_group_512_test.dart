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

String paste(String existing, String clip) {
  const f = NumberGroupFormatter();
  final old = TextEditingValue(text: existing);
  return f
      .formatEditUpdate(
          old,
          TextEditingValue(
              text: existing + clip,
              selection: TextSelection.collapsed(offset: existing.length + clip.length)))
      .text;
}

String digitsOf(String typed, {int? max}) {
  final f = DigitsOnlyFormatter(maxLength: max);
  return f
      .formatEditUpdate(const TextEditingValue(text: ''),
          TextEditingValue(text: typed, selection: TextSelection.collapsed(offset: typed.length)))
      .text;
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

  test('513 اللصق: النص الملزوق بيتقرا صح', () {
    expect(paste('', '1,234,567.89'), '1,234,567.89');
    expect(paste('', '1234567'), '1,234,567');
    expect(paste('12', '3,456'), '123,456');
    expect(paste('', 'EGP 1,234.50'), '1,234.50');
    expect(paste('', '١٬٢٣٤'), '1,234');
  });

  test('513 حقل الأرقام (كود/PIN): أرقام بس', () {
    expect(digitsOf('12ab34'), '1234');
    expect(digitsOf('1.5'), '15');
    expect(digitsOf('-12'), '12');
    expect(digitsOf('١٢٣٤'), '1234');
    expect(digitsOf('123456', max: 4), '1234');
  });
}
