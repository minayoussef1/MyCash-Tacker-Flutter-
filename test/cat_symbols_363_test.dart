import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/ui/category_symbols.dart';

/// (363) مصدر واحد للرمز: مدمج من الماب، مخصص من الاسم، وإلا tag_fill.
void main() {
  test('363 كل تصنيف مدمج بياخد نفس رمز الشيت', () {
    for (final e in builtinCategorySymbols.entries) {
      expect(categorySymbolOf(e.key), e.value, reason: e.key);
    }
  });

  test('363 المخصص بياخد رمزه من الاسم', () {
    expect(categorySymbolOf('تسويق'), CupertinoIcons.chart_bar_fill);
    expect(categorySymbolOf('سفر الصيف'), CupertinoIcons.paperplane_fill);
    expect(categorySymbolOf('قهوة الشغل'), CupertinoIcons.flame_fill);
    expect(categorySymbolOf('اشتراكات نت'), CupertinoIcons.repeat);
  });

  test('363 اللي مفيش له كلمة مفتاحية بياخد tag_fill', () {
    expect(categorySymbolOf('حاجة غريبة'), CupertinoIcons.tag_fill);
  });
}
