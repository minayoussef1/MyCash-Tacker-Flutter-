// (534) قراية زمن الفريم من المحرك نفسه: آخر فريم، البناء والرستر، بالمللي.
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
    _bSum = _rSum = _bMax = _rMax = 0;
    _n = 0;
  }

  /// تصفير الذروة — بيتنادى من الشاشة لما المستخدم يبدأ سكرول جديد.
  static void resetPeak() => peak.value = FrameSample.zero;

  /// (539) الرقم اللي بيتعرض بيتحدّث ٤ مرات في التانية بدل كل فريم.
  /// قبل كده كان كل فريم بيكتب في الـnotifier، فالـHUD يتعاد بناؤه ٦٠ مرة
  /// في التانية — والأداة نفسها كانت بتضيف حمل على اللي بتقيسه.
  static const Duration window = Duration(milliseconds: 250);
  static DateTime _since = DateTime.now();
  static double _bSum = 0, _rSum = 0, _bMax = 0, _rMax = 0;
  static int _n = 0;

  static void _tick(List<FrameTiming> ts) {
    for (final t in ts) {
      final b = t.buildDuration.inMicroseconds / 1000.0;
      final r = t.rasterDuration.inMicroseconds / 1000.0;
      _bSum += b;
      _rSum += r;
      if (b > _bMax) _bMax = b;
      if (r > _rMax) _rMax = r;
      _n++;
    }
    final now = DateTime.now();
    if (_n == 0 || now.difference(_since) < window) return;
    _since = now;
    // المتوسط على النافذة: الرقم اللي بيتعرض هو تكلفة الفريم في الربع
    // ثانية الأخير، مش فريم واحد طار.
    last.value = FrameSample(_bSum / _n, _rSum / _n);
    final p = peak.value;
    if (_bMax > p.build || _rMax > p.raster) {
      peak.value = FrameSample(
          _bMax > p.build ? _bMax : p.build,
          _rMax > p.raster ? _rMax : p.raster);
    }
    _bSum = 0;
    _rSum = 0;
    _bMax = 0;
    _rMax = 0;
    _n = 0;
  }
}
