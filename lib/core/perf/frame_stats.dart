// (498) قراية زمن الفريم من المحرك نفسه: آخر فريم، البناء والرستر، بالمللي.
// مينا: «التطبيق بطيء» — الرقم لازم يتقاس على جهازه، مش يتخمّن.
// showPerformanceOverlay مابيشتغلش في release، فبنقرا من
// SchedulerBinding.addTimingsCallback اللي شغال في الريليز عادي.
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// فريم واحد: ms للبناء وms للرستر.
@immutable
class FrameSample {
  final double build;
  final double raster;
  const FrameSample(this.build, this.raster);
  static const zero = FrameSample(0, 0);
}

/// قراية حيّة لآخر فريم. بتشتغل بس لما المفتاح يكون مفتوح.
class FrameStats {
  /// آخر فريم — الويدجت بتسمع عليه لوحده، فمفيش rebuild للشجرة.
  static final ValueNotifier<FrameSample> last = ValueNotifier(FrameSample.zero);

  /// أعلى قيمة اتقاست من آخر تصفير (عشان الرقم اللي بيطير ميتفوتش).
  static final ValueNotifier<FrameSample> peak = ValueNotifier(FrameSample.zero);

  static bool _on = false;
  static bool get on => _on;

  static void start() {
    if (_on) return;
    _on = true;
    SchedulerBinding.instance.addTimingsCallback(_tick);
  }

  static void stop() {
    if (!_on) return;
    _on = false;
    SchedulerBinding.instance.removeTimingsCallback(_tick);
    last.value = FrameSample.zero;
    peak.value = FrameSample.zero;
  }

  /// تصفير الذروة — بيتنادى من الشاشة لما المستخدم يبدأ سكرول جديد.
  static void resetPeak() => peak.value = FrameSample.zero;

  static void _tick(List<FrameTiming> ts) {
    if (ts.isEmpty) return;
    final t = ts.last;
    final b = t.buildDuration.inMicroseconds / 1000.0;
    final r = t.rasterDuration.inMicroseconds / 1000.0;
    last.value = FrameSample(b, r);
    final p = peak.value;
    if (b > p.build || r > p.raster) {
      peak.value = FrameSample(b > p.build ? b : p.build, r > p.raster ? r : p.raster);
    }
  }
}
