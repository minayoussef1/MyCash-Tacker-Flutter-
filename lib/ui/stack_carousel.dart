import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../core/theme/tokens.dart';

/// ستاك الويدجت على طريقة iOS: كارت قدام، وكروت ورا بتطلع من فوق وبتتصغّر.
/// بالسحب، الكارت اللي قدام بيتبع الصباع، والكارت اللي ورا بيطلع يبقى قدام.
/// لو سحبت لحد نص الكارت تقريباً (أو بسرعة) بيطير الكارت وياخد مكانه آخر الستاك.
class StackCarousel extends StatefulWidget {
  final int count;
  final int initial;
  final double fraction; // عرض الكارت كنسبة من عرض الشاشة
  final double peekSign; // اتجاه تزاح الكروت اللي ورا (+1 يمين / -1 شمال)
  /// (336) عمق الستاك زي الموك: الكارت اللي ورا بيتصغّر وينزل ويتغمّق
  final double depthScale1, depthScale2, depthDy1, depthDy2;
  final double depthDim1, depthDim2;
  /// (336) مسافة الزحف الجانبي للكروت اللي ورا (صفر = عمق رأسي بس زي الموك)
  final double peekX;
  /// (336) منحنى ومدة الاستقرار: 480ms بمنحنى أوفرشوت زي الموك
  final int settleMs;
  final Curve settleCurve;
  /// (189) سحب في اتجاه واحد بس: ناحية peekSign (للخارج). السحب للداخل
  /// بيترفض تمامًا فالكارت مستحيل يتزحلق فوق الستاك المجاور.
  final bool oneWay;
  /// (243) عادي: كارت واحد قدّام من غير طبقات ورا (الكروت «عادية» في المظهر)
  final bool flat;
  /// (336) الموك: الكارت القدام مالي الصندوق بالكامل (inset: 0)، فمفيش رفع
  /// 12pt. الستاك القديم بيفضل على 12.
  final double lift;
  final ValueChanged<int> onPage;
  final Widget Function(BuildContext, int) itemBuilder;

  const StackCarousel({
    super.key,
    required this.count,
    required this.initial,
    required this.fraction,
    this.peekSign = 1.0,
    this.depthScale1 = 0.95,
    this.depthScale2 = 0.90,
    this.depthDy1 = 10,
    this.depthDy2 = 19,
    this.depthDim1 = 0.92,
    this.depthDim2 = 0.84,
    this.peekX = 0,
    this.settleMs = 480,
    this.settleCurve = const Cubic(0.22, 1.15, 0.36, 1),
    this.oneWay = false,
    this.flat = false,
    this.lift = 12,
    required this.onPage,
    required this.itemBuilder,
  });

  @override
  State<StackCarousel> createState() => StackCarouselState();
}

class StackCarouselState extends State<StackCarousel> with SingleTickerProviderStateMixin {
  static const _flipX = 32.0, _flipY = 28.0;

  late int _front = widget.initial;
  bool _drag = false;
  // (336) الموك: التقليب مش طيران برّه الشاشة — كل الكروت بتتنقل بين المراتب
  // في نفس الوقت على نفس المنحنى. _t هو تقدّم التقليب 0→1.
  double _t = 0;
  bool _flipping = false;
  double _cardW = 0;
  double _dx = 0; // إزاحة الكارت القدام أثناء السحب (الصباع كامل)
  double _dy = 0;
  // (336) الموك: الكارت بيتبع الصباع بـ 0.45 عرضي و0.35 رأسي و0.04° لكل بكسل،
  // والحد اللي بيقلب عنده 32 أفقي و28 رأسي، واللمسة النضيفة تحت 8.
  static const _followX = 0.45, _followY = 0.35, _rotPerPx = 0.04;
  Tween<double>? _tween;
  // (285) الكنترولر بيتعمل في initState مش lazy: النسخة الـ late كانت بتتعمل
  // أول مرة وقت dispose لو الكاروسيل ما اتحركش، وده بيدور على TickerMode
  // والويدجت بقى خارج الشجرة (assert في وضع الديبج).
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.settleMs),
    )..addListener(() {
        // (346) ده كان السبب: الليسنر كان بيحدّث _dx بس ومش بيتنفذ خالص لو
        // _tween فاضي، و_tween بيتحط في مسار السحب وحده. التقليب بالدوس
        // (_flip) كان بيشغّل الكنترولر من غير ما حد يقرا _anim.value، فـ_t
        // يفضل صفر: مفيش حركة خالص لمدة 480ms وبعدين المحتوى بيتبدل في
        // فريم واحد. القياس: 0 فريم متحرك، التبديل عند 496ms.
        if (_flipping) {
          setState(() => _t = _anim.value);
          return;
        }
        final tw = _tween;
        if (tw != null) {
          setState(() => _dx =
              tw.transform(widget.settleCurve.transform(_anim.value)));
        }
      });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  /// (336) تقليب الستاك من برّه: نفس حركة الطيران بتاعة السحب، عشان دوسة
  /// على جسم الكارت تقلّب زي الموك بالظبط.
  void cycle() {
    if (_anim.isAnimating || _cardW == 0) return;
    _flip();
  }

  /// تقليب: الكارت القدام بينزل أعمق مرتبة، اللي وراه بيطلع قدام، والباقي
  /// بيتزح مرتبة — كله على 480ms بنفس منحنى الموك، ومفيش كارت بيخرج برّه.
  void _flip() {
    setState(() {
      _flipping = true;
      _t = 0;
    });
    // (348) فيبرا خفيفة عند بداية اللفة.
    HapticFeedback.lightImpact();
    // (348) الموك: 145ms للقمة و300ms إجمالي. مسار السحب بيرجع لـsettleMs.
    _anim.duration = const Duration(milliseconds: 300);
    _tween = null; // (346) ما يفضلش تويين سحب قديم يشتغل مع التقليب
    _anim.forward(from: 0).then((_) {
      if (!mounted) return;
      setState(() {
        _front = (_front + 1) % widget.count;
        _flipping = false;
        _t = 0;
        _dx = 0;
        _dy = 0;
      });
      widget.onPage(_front);
    }).catchError((_) {});
  }

  void _release(double vx, double w) {
    // (336) الموك: تقليب لو |dx| > 32 أو |dy| > 28؛ غير كده الكارت بيرجع
    // مكانه بنفس منحنى الاستقرار (480ms بأوفرشوت).
    final flip = _dx.abs() > _flipX || _dy.abs() > _flipY;
    if (flip) {
      _flip();
      return;
    }
    _dy = 0;
    _anim.duration = Duration(milliseconds: widget.settleMs);
    _tween = Tween(begin: _dx, end: 0.0);
    _anim.forward(from: 0).then((_) {
      if (!mounted) return;
      setState(() => _dx = 0);
    }).catchError((_) {});
  }

  /// كارت بترتيب k (0 = القدام). r = ترتيبه الحالي بعد السحب
  /// مرتبة الكارت كرقم عشري: 0 قدام، 1 الوسط، 2 الأعمق. أثناء التقليب
  /// الكارت القدام بينزل للأعمق، والباقي بيطلع مرتبة واحدة.
  double _depthOf(int i) => _depthWith(i, _t);

  double _depthWith(int i, double t) {
    final n = widget.count;
    final d0 = ((i - _front) % n + n) % n;
    if (!_flipping) return d0.toDouble();
    if (d0 == 0) return (n - 1) * t;
    // (348) الكروت اللي ورا ما بتتحركش غير بعد القمة: عند القمة لازم يبان
    // كارت واحد (اللي بيلف) مش اتنين فوق بعض. التبديل بيحصل والقمة بتغطيها.
    final move = t <= _peakT ? 0.0 : (t - _peakT) / (1 - _peakT);
    return d0 - move;
  }

  double _lerpSlot(double d, double a, double b, double c) {
    if (d <= 1) return a + (b - a) * d;
    return b + (c - b) * (d - 1);
  }

  /// (348) منحنى الحركة زي الموك: قمة عند 145ms من 300، ورجوع بتباطؤ.
  double _bell(double t) {
    const peak = 145 / 300;
    if (t <= peak) {
      return Curves.easeOutCubic.transform((t / peak).clamp(0.0, 1.0));
    }
    final back = ((t - peak) / (1 - peak)).clamp(0.0, 1.0);
    return 1 - Curves.easeInCubic.transform(back);
  }

  static const double _peakT = 145 / 300;

  /// (348) كارت الموك: rotateY صغير (يطلع انضغاط عرض 2.6%) + انضغاط رأسي
  /// 1.7% + نزول ~10px على إطار 576. المحتوى بيتبدّل عند القمة بالظبط، والوش
  /// التاني بياخد الزاوية بالسالب عشان ما يتقراش من ضهره.
  Widget _flipCard(int i, double cardW, double w, double h) {
    final n = widget.count;
    final b = _bell(_t);
    final swapped = _t >= 145 / 300;
    final deg = 13.1 * b; // 13.1° -> cos = 0.974 أي -2.6% عرض
    final angle = deg * math.pi / 180;
    final faceAngle = swapped ? -angle : angle;
    // (348) الانضغاط الرأسي مقيس مش محسوب: مع perspective 0.001 الحرف القريب
    // بيكبر فالطول بيزيد، فبنضغط 7.3% عشان الـbbox المقيس يطلع 232 زي الموك.
    final scY = 1 - .052 * b;
    final dy = cardW * (8 / 531) * b;
    // (348) المنظور بيميل الـbbox لليمين (الحرف القريب بيكبر): على 531 عرض
    // الإزاحة المقيسة 8px. بنعوّضها عشان الصندوق المرسوم يفضل زي الموك
    // متماثل حول نفس المركز (31..547).
    final dx = -cardW * (8 / 531) * b;
    final faceOpacity = 1 - .15 * b;
    final m = Matrix4.identity()
      ..setEntry(3, 2, .0006)
      ..rotateY(faceAngle);
    return Positioned(
      left: (w - cardW) / 2,
      top: widget.lift,
      width: cardW,
      height: h - widget.lift,
      child: RepaintBoundary(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // ظل بيتوسّع ويلين عند القمة
            Positioned.fill(
              child: IgnorePointer(
                child: Opacity(
                  opacity: b.clamp(0.0, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Rd.xxl),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .18),
                          blurRadius: 40,
                          spreadRadius: 5,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Opacity(
                opacity: faceOpacity,
                child: Transform.translate(
                  offset: Offset(dx, dy),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: m,
                    child: Transform.scale(
                      scaleY: scY,
                      scaleX: 1.0,
                      child: widget.itemBuilder(
                          context, swapped ? (i + 1) % n : i),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(int i, double cardW, double w, double h, double p) {
    // (348) كارت الموك: rotateY صغير + انضغاط رأسي 1.7% + نزول 10px، والقمة
    // عند 145ms والرجوع عند 300ms، والمحتوى بيتبدّل عند القمة.
    if (_flipping && i == _front) return _flipCard(i, cardW, w, h);
    final d = _depthOf(i);
    final isFront = d < 0.001;
    // الموك: الترانسفورم 0.48s والشفافية/الفلتر 0.38s ease — التغميق بيوصل
    // قبل الترانسفورم بشوية.
    final td = _flipping
        ? Curves.ease.transform((_t * 480 / 380).clamp(0.0, 1.0))
        : _t;
    final dDim = _flipping ? _depthWith(i, td) : d;
    final scale = _lerpSlot(d, 1, widget.depthScale1, widget.depthScale2);
    final dy = _lerpSlot(d, 0, widget.depthDy1, widget.depthDy2);
    final dim = _lerpSlot(dDim, 1, widget.depthDim1, widget.depthDim2);
    final x = widget.peekSign * widget.peekX * d;
    final live = isFront && _drag;
    // الكارت اللي الصباع ماسكه بيتبع الصباع؛ وأول ما تسيبه بيتحرّك من مكانه
    // ده بالظبط للمرتبة الجديدة (مفيش قفزة).
    final dragX = _dx * _followX * (1 - _t);
    final dragY = _dy * _followY * (1 - _t);
    return Positioned(
      left: (w - cardW) / 2 + x,
      top: widget.lift + dy,
      width: cardW,
      height: h - widget.lift,
      child: Transform.translate(
        offset: Offset(live || _flipping ? dragX : 0, live || _flipping ? dragY : 0),
        child: Transform.rotate(
          angle: (live || _flipping) ? _dx * _rotPerPx * math.pi / 180 * (1 - _t) : 0,
          child: Transform.scale(
            scale: scale,
            // (336) كل كارت في طبقة رسم لوحده: قلب كارت مش بيعيد رسم الصفحة.
            child: RepaintBoundary(
              child: Stack(
                children: [
                  Positioned.fill(child: widget.itemBuilder(context, i)),
                  if (d > 0.01)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: (1 - dim).clamp(0.0, 1.0)),
                            borderRadius: BorderRadius.circular(Rd.xxl),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        final cardW = w * widget.fraction;
        _cardW = cardW;
        final p = (_dx.abs() / cardW).clamp(0.0, 1.0).toDouble();
        final depth = widget.flat ? 0 : math.min(widget.count - 1, 2);
        // الكروت الأبعد الأول، والقدام آخراً عشان يبقى فوق
        final order = [
          for (var k = 0; k <= depth; k++)
            if (!(_flipping && k == 0)) (_front + k) % widget.count
        ]..sort((a, b) => _depthOf(b).compareTo(_depthOf(a)));
        final children = <Widget>[
          for (final i in order) _card(i, cardW, w, h, p),
          // (348) الكارت اللي بيلف فوق الكل
          if (_flipping) _card(_front, cardW, w, h, p),
        ];
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          // (336) سحب أفقي بس: لو استخدمنا pan، أي سحبة رأسية تبدأ على الكارت
          // بتاخد الجستة من القايمة وتمنع الاسكرول. الرأسي بيتتبع جوه السحب
          // الأفقي عشان الكارت يتبع الصباع في الاتجاهين.
          onHorizontalDragStart: (_) {
            _anim.stop();
            setState(() {
              _drag = true;
              _dx = 0;
              _dy = 0;
            });
          },
          onHorizontalDragUpdate: (d) => setState(() {
            _dx += d.delta.dx;
            _dy += d.delta.dy;
            // oneWay: الكارت يتحرك للخارج بس — أي سحب عكسي بيتقصّ على الصفر.
            if (widget.oneWay) {
              _dx = widget.peekSign >= 0
                  ? math.max(0.0, _dx)
                  : math.min(0.0, _dx);
            }
          }),
          onHorizontalDragEnd: (d) {
            setState(() => _drag = false);
            _release(d.primaryVelocity ?? 0, cardW);
          },
          child: Stack(clipBehavior: Clip.none, children: children),
        );
      },
    );
  }
}
