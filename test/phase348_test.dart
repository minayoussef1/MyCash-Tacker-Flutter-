import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/ui/stack_carousel.dart';

/// (348) تقليب كارت الرصيد زي الموك: rotateY صغير بمنظور، قمة عند 145ms
/// ورجوع عند 300ms، التبديل عند القمة، ومفيش فريم بيبان فيه نص معكوس.
void main() {
  Widget harness(GlobalKey<StackCarouselState> k, void Function(int) onPage) =>
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 531,
              height: 236,
              child: StackCarousel(
                key: k,
                count: 3,
                initial: 0,
                fraction: 1,
                peekX: 0,
                lift: 0,
                onPage: onPage,
                itemBuilder: (ctx, i) => ColoredBox(color: Colors.primaries[i]),
              ),
            ),
          ),
        ),
      );

  // كارت اللف هو الوحيد اللي تحويله فيه منظور: بعد rotateY المدخل بيساوي
  // 0.0006*cos، فبنشوفه بأي قيمة مش صفر.
  Matrix4? flipping(WidgetTester t) {
    for (final tr in t.widgetList<Transform>(find.byType(Transform))) {
      if (tr.transform.storage[11].abs() > 1e-9) return tr.transform;
    }
    return null;
  }

  testWidgets('348 the card flip rotates on real frames, upright', (t) async {
    final k = GlobalKey<StackCarouselState>();
    var pages = 0;
    await t.pumpWidget(harness(k, (_) => pages++));
    await t.pump(const Duration(milliseconds: 16));
    expect(flipping(t), isNull, reason: 'no 3D transform while idle');

    k.currentState!.cycle();
    await t.pump();

    var rotationFrames = 0;
    int? firstFrame;
    var prev = '';
    var sawMirror = false;
    for (var f = 0; f < 30; f++) {
      await t.pump(const Duration(milliseconds: 16));
      final m = flipping(t);
      if (m == null) continue;
      final key = m.storage.join(',');
      if (key != prev) {
        rotationFrames++;
        firstFrame ??= f + 1;
        prev = key;
      }
      // rotateY: storage[0] = cos(angle). سالب = الوش بيتقرا من ضهره.
      if (m.storage[0] < -1e-6) sawMirror = true;
    }

    // ignore: avoid_print
    print('FLIP348 rotation_frames=$rotationFrames first_frame=$firstFrame');

    // 300ms على 16ms = 18-19 فريم؛ بنطلب 12 على الأقل عشان سماحية التوقيت.
    expect(rotationFrames, greaterThanOrEqualTo(12));
    expect(firstFrame, lessThanOrEqualTo(2));
    expect(sawMirror, isFalse, reason: 'no frame may show a mirrored face');
    expect(pages, 1, reason: 'the content must swap exactly once');
    expect(flipping(t), isNull, reason: 'the card settles upright');
  });

  testWidgets('348 the content swaps at the peak, not at the end', (t) async {
    final k = GlobalKey<StackCarouselState>();
    var pages = 0;
    await t.pumpWidget(harness(k, (_) => pages++));
    await t.pump(const Duration(milliseconds: 16));
    k.currentState!.cycle();
    await t.pump();

    // عند 145ms (9 فريمات) الوش الظاهر لازم يكون بقى الكارت اللي بعده، والكارت
    // نفسه لسه مايل (مش مسطح) — يعني التبديل حصل جوه الحركة مش بعدها.
    for (var f = 0; f < 9; f++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    final atPeak = flipping(t);
    expect(atPeak, isNotNull, reason: 'the card is still rotated at the peak');
    expect(atPeak!.storage[0], lessThan(0.999),
        reason: 'the card is visibly rotated at the peak, not flat');
    final colors = [
      for (final c in t.widgetList<ColoredBox>(find.byType(ColoredBox)))
        c.color
    ];
    expect(colors.contains(Colors.primaries[1]), isTrue,
        reason: 'the second card\'s face is on screen at the peak');

    // وبعد ما الحركة تخلص المحتوى اتغيّر مرة واحدة بس
    for (var f = 0; f < 20; f++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(pages, 1);
  });
}
