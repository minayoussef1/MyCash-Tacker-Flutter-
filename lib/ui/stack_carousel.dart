import 'dart:math' as math;

import 'package:flutter/material.dart';

/// ستاك الويدجت على طريقة iOS: كارت قدام، وكروت ورا بتطلع من فوق وبتتصغّر.
/// بالسحب، الكارت اللي قدام بيتبع الصباع، والكارت اللي ورا بيطلع يبقى قدام.
/// لو سحبت لحد نص الكارت تقريباً (أو بسرعة) بيطير الكارت وياخد مكانه آخر الستاك.
class StackCarousel extends StatefulWidget {
  final int count;
  final int initial;
  final double fraction; // عرض الكارت كنسبة من عرض الشاشة
  final double peekSign; // اتجاه تزاح الكروت اللي ورا (+1 يمين / -1 شمال)
  /// (189) سحب في اتجاه واحد بس: ناحية peekSign (للخارج). السحب للداخل
  /// بيترفض تمامًا فالكارت مستحيل يتزحلق فوق الستاك المجاور.
  final bool oneWay;
  /// (243) عادي: كارت واحد قدّام من غير طبقات ورا (الكروت «عادية» في المظهر)
  final bool flat;
  final ValueChanged<int> onPage;
  final Widget Function(BuildContext, int) itemBuilder;

  const StackCarousel({
    super.key,
    required this.count,
    required this.initial,
    required this.fraction,
    this.peekSign = 1.0,
    this.oneWay = false,
    this.flat = false,
    required this.onPage,
    required this.itemBuilder,
  });

  @override
  State<StackCarousel> createState() => _StackCarouselState();
}

class _StackCarouselState extends State<StackCarousel> with SingleTickerProviderStateMixin {
  static const _lift = 12.0; // المسافة من فوق للكارت القدام
  static const _peekX = 14.0; // كل كارت ورا بيتزاح ناحية الحرف بالقدر ده
  static const _down = 8.0; // وبينزل تحت اللي قبله بالقدر ده

  late int _front = widget.initial;
  double _dx = 0; // إزاحة الكارت القدام أثناء السحب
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
      duration: const Duration(milliseconds: 300),
    )..addListener(() {
        final tw = _tween;
        if (tw != null) {
          setState(
              () => _dx = tw.transform(Curves.easeOutCubic.transform(_anim.value)));
        }
      });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _release(double vx, double w) {
    // oneWay: القرار من مسافة السحب بس (مفيش طيران بسرعة عكسية)، والاتجاه
    // دايمًا للخارج. غير كده: السلوك القديم (اتجاهين).
    final fly = _dx.abs() > w * 0.22 || (!widget.oneWay && vx.abs() > 700);
    final dir = widget.oneWay
        ? (widget.peekSign >= 0 ? 1.0 : -1.0)
        : ((vx.abs() > 700 ? vx : _dx) < 0 ? -1.0 : 1.0);
    _tween = Tween(begin: _dx, end: fly ? dir * w * 1.1 : 0.0);
    _anim.forward(from: 0).then((_) {
      if (!mounted) return;
      if (fly) {
        setState(() {
          _front = (_front + 1) % widget.count;
          _dx = 0;
        });
        widget.onPage(_front);
      }
    }).catchError((_) {});
  }

  /// كارت بترتيب k (0 = القدام). r = ترتيبه الحالي بعد السحب
  Widget _card(int i, int k, double cardW, double w, double h, double p) {
    final isFront = k == 0;
    final r = isFront ? 0.0 : (k - p);
    final x = isFront ? _dx : widget.peekSign * _peekX * r;
    final scale = 1 - 0.06 * r;
    return Positioned(
      left: (w - cardW) / 2 + x,
      top: _lift + _down * r,
      width: cardW,
      height: h - _lift,
      child: Transform.scale(
        scale: scale,
        child: Stack(
          children: [
            Positioned.fill(child: widget.itemBuilder(context, i)),
            if (r > 0.01)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.20 * r),
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                ),
              ),
          ],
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
        final p = (_dx.abs() / cardW).clamp(0.0, 1.0).toDouble();
        final depth = widget.flat ? 0 : math.min(widget.count - 1, 2);
        // الكروت الأبعد الأول، والقدام آخراً عشان يبقى فوق
        final children = <Widget>[
          for (var k = depth; k >= 0; k--)
            _card((_front + k) % widget.count, k, cardW, w, h, p),
        ];
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: (_) => _anim.stop(),
          onHorizontalDragUpdate: (d) => setState(() {
            _dx += d.delta.dx;
            // oneWay: الكارت يتحرك للخارج بس — أي سحب عكسي بيتقصّ على الصفر.
            if (widget.oneWay) {
              _dx = widget.peekSign >= 0
                  ? math.max(0.0, _dx)
                  : math.min(0.0, _dx);
            }
          }),
          onHorizontalDragEnd: (d) => _release(d.primaryVelocity ?? 0, cardW),
          child: Stack(clipBehavior: Clip.none, children: children),
        );
      },
    );
  }
}
