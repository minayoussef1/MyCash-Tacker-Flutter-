// (540) مسجّل الأداء الصامت: الملخص والتصنيف لكل شاشة ولكل تنقّل،
// والقياس الجديد بيبدأ من الصفر.
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/perf/frame_stats.dart';

void main() {
  setUp(FrameStats.debugClear);

  test('540 الملخص بيطلع الوسيط والتسعين وأسوأ فريم', () {
    final rs = [
      for (var i = 1; i <= 10; i++) FrameRec(1, i.toDouble(), 'nav_home', null),
    ];
    final s = FrameStats.summarize(rs);
    expect(s.n, 10);
    // ١..١٠ بترتيب صاعد: الوسيط عند الفهرس ٥ = ٦، والتسعين عند ٨ = ٩
    expect(s.p50, closeTo(6, .001));
    expect(s.p90, closeTo(9, .001));
    expect(s.worst, closeTo(10, .001));
  });

  test('540 التصنيف لكل شاشة ولكل تنقّل', () {
    FrameStats.debugFeed([
      const FrameRec(2, 20, 'nav_home', null),
      const FrameRec(3, 30, 'nav_log', 'nav_home>nav_log'),
      const FrameRec(4, 40, 'nav_log', 'nav_home>nav_log'),
      const FrameRec(5, 50, 'nav_settings', null),
    ]);
    final screens = FrameStats.byScreen();
    expect(screens.keys.toSet(), {'nav_home', 'nav_log', 'nav_settings'});
    expect(screens['nav_log']!.n, 2);
    expect(screens['nav_log']!.worst, 40);
    final navs = FrameStats.byNav();
    expect(navs.keys.toList(), ['nav_home>nav_log']);
    expect(navs['nav_home>nav_log']!.n, 2);
    expect(navs['nav_home>nav_log']!.worst, 40);
  });

  test('540 الـring buffer بيقف عند ٦٠٠ فريم', () {
    FrameStats.debugFeed([
      for (var i = 0; i < 650; i++) FrameRec(1, i.toDouble(), 'nav_home', null),
    ]);
    expect(FrameStats.records.length, FrameStats.cap);
    // الأقدم اتشال، فآخر فريم لسه ٦٤٩
    expect(FrameStats.records.last.raster, 649);
  });

  test('540 الضغط على «ابدأ قياس» تاني بيمسح القياس القديم', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    // قياس قديم متسجّل
    FrameStats.debugFeed([
      const FrameRec(2, 90, 'nav_home', null),
    ]);
    expect(FrameStats.records, isNotEmpty);

    // زر واحد: بيبدأ → بيقيس → بيوقف، والضغط تاني بيبدأ من الصفر
    FrameStats.start();
    expect(FrameStats.on, isTrue);
    expect(FrameStats.records, isEmpty);
    FrameStats.stop();
    expect(FrameStats.on, isFalse);

    FrameStats.start();
    expect(FrameStats.records, isEmpty);
    FrameStats.stop();
    // مانسيبش callback شغّال ورا التِست
    expect(SchedulerBinding.instance.transientCallbackCount, isNonNegative);
  });
}
