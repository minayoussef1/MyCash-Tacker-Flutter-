import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/ui/stack_carousel.dart';

/// (346) التقليب بالدوس كان بيقطع: الكنترولر كان بيشتغل، بس الليسنر بتاعه
/// كان بيحدّث _dx بس (ومش بيتنفذ لو _tween فاضي)، و_t نفسه ما كانش بيتقرا
/// من _anim.value. النتيجة: صفر حركة وبعدها المحتوى بيتبدل في فريم واحد.
///
/// (348) الحركة بقت rotateY بمنظور، فالمؤشر الصحيح للحركة بقى تحويل الكارت
/// نفسه مش إزاحة الـPositioned. التيست بيمسك الرجوع: لازم يبقى فيه فريمات
/// في النص، والمحتوى ما يتبدلش قبل الحركة ولا أكتر من مرة.
void main() {
  Matrix4? flipping(WidgetTester t) {
    for (final tr in t.widgetList<Transform>(find.byType(Transform))) {
      if (tr.transform.storage[11].abs() > 1e-9) return tr.transform;
    }
    return null;
  }

  testWidgets('346 the card flip moves instead of cutting', (t) async {
    final k = GlobalKey<StackCarouselState>();
    var pages = 0;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 360,
            height: 160,
            child: StackCarousel(
              key: k,
              count: 3,
              initial: 0,
              fraction: 1,
              peekX: 0,
              lift: 0,
              onPage: (_) => pages++,
              itemBuilder: (ctx, i) => ColoredBox(color: Colors.primaries[i]),
            ),
          ),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 16));
    expect(flipping(t), isNull, reason: 'the stack is settled before the tap');

    k.currentState!.cycle();
    await t.pump();

    var moving = 0;
    var prev = '';
    for (var f = 0; f < 10; f++) {
      await t.pump(const Duration(milliseconds: 16));
      final m = flipping(t);
      if (m == null) continue;
      final key = m.storage.join(',');
      if (key != prev) {
        moving++;
        prev = key;
      }
    }
    expect(moving, greaterThan(4),
        reason: 'the first 160ms of the flip must show real motion');
    expect(pages, 0, reason: 'the content must not swap while it is moving');

    for (var f = 0; f < 25; f++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(pages, 1);
    expect(flipping(t), isNull, reason: 'the card settles upright');
  });
}
