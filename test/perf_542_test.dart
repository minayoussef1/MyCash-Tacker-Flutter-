// (542) التجميع تراكمي على الجلسة كلها: تاب اتقاس الأول مابيختفيش لما
// الـring buffer يمسح فريماته.
import 'package:flutter_test/flutter_test.dart';
import 'package:mycash/core/perf/frame_stats.dart';

void main() {
  setUp(FrameStats.debugClear);

  test('542 الرئيسية بتفضل في التجميع بعد ٧٠٠ فريم على تاب تاني', () {
    FrameStats.debugFeed([
      for (var i = 0; i < 5; i++) const FrameRec(2, 40, 'nav_home', null),
      for (var i = 0; i < 700; i++) const FrameRec(2, 18, 'nav_reports', null),
    ]);
    final s = FrameStats.byScreen();
    expect(s.keys.toSet(), {'nav_home', 'nav_reports'});
    expect(s['nav_home']!.n, 5);
    expect(s['nav_home']!.p50, 40);
    expect(s['nav_reports']!.n, 700);
    // الـring نفسه لسه بيقف عند ٦٠٠ — ده للشريحة الحية بس
    expect(FrameStats.records.length, FrameStats.cap);
  });

  test('542 التنقّل كمان بيتراكم مش بيتمسح', () {
    FrameStats.debugFeed([
      for (var i = 0; i < 3; i++)
        const FrameRec(2, 60, 'nav_settings', 'nav_home>nav_settings'),
      for (var i = 0; i < 650; i++)
        const FrameRec(2, 15, 'nav_log', 'nav_settings>nav_log'),
    ]);
    final n = FrameStats.byNav();
    expect(n['nav_home>nav_settings']!.n, 3);
    expect(n['nav_home>nav_settings']!.worst, 60);
    expect(n['nav_settings>nav_log']!.n, 650);
  });

  test('542 فريم/ث بيتحسب على الجلسة كلها', () {
    // ٧٠١ فريم على ٧ ثواني
    final rs = [for (var i = 0; i < 701; i++) const FrameRec(2, 20, 'nav_home', null)];
    final ts = [for (var i = 0; i < 701; i++) i * 10];
    FrameStats.debugFeedTimes(rs, ts);
    final r = FrameStats.runStats()!;
    expect(r.fps, closeTo(100, 1));
    expect(r.summary.n, 701);
  });
}
