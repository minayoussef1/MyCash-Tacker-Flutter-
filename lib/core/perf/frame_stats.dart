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
import 'dart:ui' show FramePhase;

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

/// (541) إحصائية الجلسة كلها: كام فريم في الثانية، ونسبة الوقت اللي
/// مافيهوش أي فريم خالص («ساكن»). لو الساكن عالي يبقى مفيش حاجة بتترسم
/// وانت واقف، ولو صفر يبقى فيه حاجة بتلف.
@immutable
class RunStats {
  final double fps;
  final double stillPct;
  final FrameSummary summary;
  const RunStats(this.fps, this.stillPct, this.summary);
}

class FrameStats {
  /// آخر ٦٠٠ فريم — حوالي ١٠ ثواني على ٦٠ هرتز.
  static const int cap = 600;

  /// نافذة الانتقال: كل فريم بيتسجّل في أول ٩٠٠ مللي بعد تغيير تاب
  /// بيتحسب على التنقّل ده.
  static const Duration navWindow = Duration(milliseconds: 900);

  static final List<FrameRec> _buf = <FrameRec>[];

  /// (541) وقت كل فريم بالمللي من أول القياس، بنفس ترتيب _buf.
  static final List<int> _times = <int>[];
  /// (554) بداية القياس بميكروثانية من vsyncStart بتاع أول فريم. وقت
  /// الدفعة نفسه مش صالح: كل فريمات الدفعة كانوا بياخدوا نفس الطابع
  /// الزمني، فالمسافة بين الفريمات جوه الدفعة كانت بتختفي والـfps بيطلع
  /// أعلى من الحقيقة.
  static int? _t0us;

  /// (542) تراكم الجلسة كلها. الـring buffer بيمسح أقدم فريم بعد ٦٠٠،
  /// فالشاشة اللي اتقاست الأول (الرئيسية) كانت بتختفي من الكارت قبل ما
  /// يوقف القياس. الأرقام اللي في الكارت بقت من التراكم ده، والـring
  /// بيفضل للشريحة الحية بس.
  static const int cumCap = 40000;
  static final List<double> _cumRaster = <double>[];
  static final List<int> _cumTimes = <int>[];
  static final Map<String, List<double>> _cumScreen = <String, List<double>>{};
  static final Map<String, List<double>> _cumNav = <String, List<double>>{};

  static void _cumAdd(double raster, int ms, String screen, String? nav) {
    _cumRaster.add(raster);
    _cumTimes.add(ms);
    final sc = (_cumScreen[screen] ??= <double>[])..add(raster);
    if (sc.length > cumCap) sc.removeAt(0);
    if (nav != null) {
      final nv = (_cumNav[nav] ??= <double>[])..add(raster);
      if (nv.length > cumCap) nv.removeAt(0);
    }
    if (_cumRaster.length > cumCap) {
      _cumRaster.removeAt(0);
      _cumTimes.removeAt(0);
    }
  }

  static void _cumClear() {
    _builds = 0;
    _cumRaster.clear();
    _cumTimes.clear();
    _cumScreen.clear();
    _cumNav.clear();
  }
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
    for (final r in rs) {
      _cumAdd(r.raster, 0, r.screen, r.nav);
    }
  }

  @visibleForTesting
  static void debugClear() {
    _buf.clear();
    _times.clear();
    _cumClear();
  }

  /// (541) للتستات: فريمات بوقت معروف. من غير أوقات، الإحصائية بترجع null.
  @visibleForTesting
  static void debugFeedTimes(List<FrameRec> rs, List<int> times) {
    _buf.addAll(rs);
    _times.addAll(times);
    while (_buf.length > cap) {
      _buf.removeAt(0);
      _times.removeAt(0);
    }
    for (var i = 0; i < rs.length; i++) {
      _cumAdd(rs[i].raster, i < times.length ? times[i] : 0, rs[i].screen,
          rs[i].nav);
    }
  }

  static void setScreen(String key) => _screen = key;

  /// (544) كام مرة اتبنت شاشة الرئيسية من أول القياس — بيتقسم على عدد
  /// الفريمات في الكارت. أكتر من ١ معناها rebuild كل فريم.
  static int _builds = 0;
  static int get builds => _builds;
  static void noteBuild() => _builds++;

  /// (540) بيتنادى من الشل عند تغيير التاب: «nav_home>nav_log».
  static void markNavigation(String label) {
    _nav = label;
    _navUntil = DateTime.now().add(navWindow);
  }

  static void start() {
    if (_on) return;
    _on = true;
    _buf.clear();
    _times.clear();
    _cumClear();
    _t0us = null;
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
      // (554) وقت الفريم من vsyncStart بتاعه هو، مش وقت وصول الدفعة.
      final us = t.timestampInMicroseconds(FramePhase.vsyncStart);
      final base = _t0us ??= us;
      final ms = (us - base) ~/ 1000;
      final b = t.buildDuration.inMicroseconds / 1000.0;
      final r = t.rasterDuration.inMicroseconds / 1000.0;
      _buf.add(FrameRec(b, r, _screen, _nav));
      _times.add(ms);
      _cumAdd(r, ms, _screen, _nav);
      if (_buf.length > cap) {
        _buf.removeAt(0);
        _times.removeAt(0);
      }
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
  static FrameSummary summarize(Iterable<FrameRec> rs) =>
      summarizeRaster(rs.map((e) => e.raster));

  static FrameSummary summarizeRaster(Iterable<double> vals) {
    final v = vals.toList()..sort();
    if (v.isEmpty) return FrameSummary.empty;
    double at(double q) => v[math.min(v.length - 1, (q * (v.length - 1)).round())];
    return FrameSummary(v.length, at(.5), at(.9), v.last);
  }

  /// (541) فريم/ث ونسبة «ساكن» للجلسة كلها. نافذة ١٠٠ مللي: أي نافذة
  /// فيها فريم واحد على الأقل بتحسب مشغولة، والفاضية بتحسب ساكنة.
  static RunStats? runStats() {
    if (_cumRaster.length < 2 || _cumTimes.length != _cumRaster.length) {
      return null;
    }
    final span = _cumTimes.last - _cumTimes.first;
    if (span <= 0) return null;
    const win = 100;
    final total = span ~/ win + 1;
    final used = <int>{for (final t in _cumTimes) (t - _cumTimes.first) ~/ win};
    final still = (1 - used.length / total) * 100;
    return RunStats(
      (_cumRaster.length - 1) * 1000 / span,
      still.clamp(0, 100).toDouble(),
      summarizeRaster(_cumRaster),
    );
  }

  /// (542) من التراكم مش من الـring: كل تاب فضل في القياس حتى لو عدّى
  /// عليه أكتر من ٦٠٠ فريم.
  static Map<String, FrameSummary> byScreen() => {
        for (final e in _cumScreen.entries)
          e.key: summarizeRaster(e.value),
      };

  static Map<String, FrameSummary> byNav() => {
        for (final e in _cumNav.entries) e.key: summarizeRaster(e.value),
      };
}
