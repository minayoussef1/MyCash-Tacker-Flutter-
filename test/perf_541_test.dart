// (541) فريم/ث ونسبة «ساكن» من أوقات الفريمات، وتلات حالات الزجاج.
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/perf/frame_stats.dart';
import 'package:mycash/core/theme/display_prefs.dart';

void main() {
  setUp(FrameStats.debugClear);
  tearDown(() => glassLevel = 0);

  test('541 فريم كل ١٠٠ مللي = ١٠ فريم/ث ومفيش وقت ساكن', () {
    final rs = [
      for (var i = 0; i < 11; i++) FrameRec(1, 10 + i.toDouble(), 'nav_home', null)
    ];
    final ts = [for (var i = 0; i < 11; i++) i * 100];
    FrameStats.debugFeedTimes(rs, ts);
    final r = FrameStats.runStats()!;
    expect(r.fps, closeTo(10, .001));
    expect(r.stillPct, closeTo(0, .001));
    expect(r.summary.p50, closeTo(15, .001));
  });

  test('541 الفجوة بين الفريمات بتتحسب وقت ساكن', () {
    // ٠،١٠٠ ثم فجوة ٨٠٠ ثم ٩٠٠،١٠٠٠ → ٣ فريم/ث، و٤ نوافذ مشغولة من ١١
    final rs = [
      for (var i = 0; i < 4; i++) FrameRec(1, 20, 'nav_home', null)
    ];
    FrameStats.debugFeedTimes(rs, [0, 100, 900, 1000]);
    final r = FrameStats.runStats()!;
    expect(r.fps, closeTo(3, .001));
    expect(r.stillPct, closeTo((1 - 4 / 11) * 100, .5));
  });

  test('541 الزجاج: كامل ١، أخف 8/14، بدون صفر', () {
    glassLevel = 0;
    expect(glassSigma, 1.0);
    glassLevel = 1;
    expect(glassSigma, closeTo(8 / 14, .0001));
    glassLevel = 2;
    expect(glassSigma, 0);
  });
}
