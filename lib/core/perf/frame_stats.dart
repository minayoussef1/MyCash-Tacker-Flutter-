// (534) قراية زمن الفريم من المحرك نفسه: البناء والرستر بالمللي.
// مينا: «التطبيق بطيء» — الرقم لازم يتقاس على جهازه، مش يتخمّن.
// showPerformanceOverlay مابيشتغلش في release، فبنقرا من
// SchedulerBinding.addTimingsCallback اللي شغال في الريليز عادي.
//
// (540) الأداة بقت صامتة: المسجّل بيخزّن آخر ٦٠٠ فريم في ring buffer من
// غير ما يرسم أي حاجة على الشاشة. مفيش رقم بيتغيّر وانت بتقيس، فمفيش حمل
// من الأداة على اللي بتقيسه. الشريحة الحية بقت اختيار تاني بيتغذّى من نفس
// التسجيل، والافتراضي إنها مقفولة.
import 'dart:math' as math;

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

/// فريم مسجّل، ومعاه الشاشة اللي كان عليها، والتنقّل لو كان جوّه نافذة
/// انتقال.
@immutable
class FrameRec {
  final double build;
  final double raster;
  final String screen;
  final String? nav;
  const FrameRec(this.build, this.raster, this.screen, this.nav);
}

/// ملخص مجموعة فريمات: العدد، الوسيط، التسعين، وأسوأ فريم (كلها رستر).
@immutable
class FrameSummary {
  final int n;
  final double p50;
  final double p90;
  final double worst;
  const FrameSummary(this.n, this.p50, this.p90, this.worst);
  static const empty = FrameSummary(0, 0, 0, 0);
  bool get isEmpty => n == 0;
}

class FrameStats {
  /// آخر ٦٠٠ فريم — حوالي ١٠ ثواني على ٦٠ هرتز.
  static const int cap = 600;

  /// نافذة الانتقال: كل فريم بيتسجّل في أول ٩٠٠ مللي بعد تغيير تاب
  /// بيتحسب على التنقّل ده.
  static const Duration navWindow = Duration(milliseconds: 900);

  static final List<FrameRec> _buf = <FrameRec>[];
  static bool _on = false;
  static String _screen = 'nav_home';
  static String? _nav;
  static DateTime? _navUntil;

  static bool get on => _on;
  static String get screen => _screen;
  static List<FrameRec> get records => List<FrameRec>.unmodifiable(_buf);

  /// (540) للتستات والصور بس: تغذية المسجّل بفريمات معروفة.
  @visibleForTesting
  static void debugFeed(List<FrameRec> rs) {
    _buf.addAll(rs);
    while (_buf.length > cap) {
      _buf.removeAt(0);
    }
  }

  @visibleForTesting
  static void debugClear() => _buf.clear();

  static void setScreen(String key) => _screen = key;

  /// (540) بيتنادى من الشل عند تغيير التاب: «nav_home>nav_log».
  static void markNavigation(String label) {
    _nav = label;
    _navUntil = DateTime.now().add(navWindow);
  }

  static void start() {
    if (_on) return;
    _on = true;
    _buf.clear();
    SchedulerBinding.instance.addTimingsCallback(_tick);
  }

  static void stop() {
    if (!_on) return;
    _on = false;
    SchedulerBinding.instance.removeTimingsCallback(_tick);
    last.value = FrameSample.zero;
    peak.value = FrameSample.zero;
  }

  // ---- الشريحة الحية (اختيار تاني، مقفولة افتراضيًا) ----
  static final ValueNotifier<FrameSample> last = ValueNotifier(FrameSample.zero);
  static final ValueNotifier<FrameSample> peak = ValueNotifier(FrameSample.zero);
  static DateTime _since = DateTime.now();
  static double _bSum = 0, _rSum = 0, _bMax = 0, _rMax = 0;
  static int _n = 0;

  static void resetPeak() => peak.value = FrameSample.zero;

  static void _tick(List<FrameTiming> ts) {
    final now = DateTime.now();
    final until = _navUntil;
    if (until != null && now.isAfter(until)) {
      _nav = null;
      _navUntil = null;
    }
    for (final t in ts) {
      final b = t.buildDuration.inMicroseconds / 1000.0;
      final r = t.rasterDuration.inMicroseconds / 1000.0;
      _buf.add(FrameRec(b, r, _screen, _nav));
      if (_buf.length > cap) _buf.removeAt(0);
      _bSum += b;
      _rSum += r;
      if (b > _bMax) _bMax = b;
      if (r > _rMax) _rMax = r;
      _n++;
    }
    if (_n == 0 || now.difference(_since) < const Duration(milliseconds: 250)) {
      return;
    }
    _since = now;
    last.value = FrameSample(_bSum / _n, _rSum / _n);
    final p = peak.value;
    if (_bMax > p.build || _rMax > p.raster) {
      peak.value = FrameSample(
          math.max(_bMax, p.build), math.max(_rMax, p.raster));
    }
    _bSum = 0;
    _rSum = 0;
    _bMax = 0;
    _rMax = 0;
    _n = 0;
  }

  // ---- الملخص ----
  static FrameSummary summarize(Iterable<FrameRec> rs) {
    final v = rs.map((e) => e.raster).toList()..sort();
    if (v.isEmpty) return FrameSummary.empty;
    double at(double q) => v[math.min(v.length - 1, (q * (v.length - 1)).round())];
    return FrameSummary(v.length, at(.5), at(.9), v.last);
  }

  static Map<String, FrameSummary> byScreen() {
    final m = <String, List<FrameRec>>{};
    for (final r in _buf) {
      (m[r.screen] ??= <FrameRec>[]).add(r);
    }
    return {for (final e in m.entries) e.key: summarize(e.value)};
  }

  static Map<String, FrameSummary> byNav() {
    final m = <String, List<FrameRec>>{};
    for (final r in _buf) {
      final k = r.nav;
      if (k == null) continue;
      (m[k] ??= <FrameRec>[]).add(r);
    }
    return {for (final e in m.entries) e.key: summarize(e.value)};
  }
}
