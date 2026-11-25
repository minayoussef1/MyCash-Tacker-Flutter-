import 'dart:math' as math;

import 'package:flutter/material.dart';

/// كاروسيل كروت متراكبة: الكارت اللي قدام دايماً فوق، والجيران ورا بيتصغّروا شوية.
/// بالسحب، الكارت اللي بيتحرك بيعدّي فوق الجار بشكل ثابت من غير ما يتقلب الترتيب حسب الاتجاه.
class StackCarousel extends StatefulWidget {
  final int count;
  final int initial;
  final double fraction; // عرض كل كارت كنسبة من عرض الشاشة
  final ValueChanged<int> onPage;
  final Widget Function(BuildContext, int) itemBuilder;

  const StackCarousel({
    super.key,
    required this.count,
    required this.initial,
    required this.fraction,
    required this.onPage,
    required this.itemBuilder,
  });

  @override
  State<StackCarousel> createState() => _StackCarouselState();
}

class _StackCarouselState extends State<StackCarousel> with SingleTickerProviderStateMixin {
  late double _page = widget.initial.toDouble();
  Tween<double>? _tween;
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..addListener(() {
      final tw = _tween;
      if (tw != null) {
        setState(() => _page = tw.transform(Curves.easeOutCubic.transform(_anim.value)));
      }
    });

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _settle(double target) {
    final to = target.round().clamp(0, widget.count - 1).toDouble();
    _tween = Tween(begin: _page, end: to);
    _anim.forward(from: 0).then((_) {
      if (mounted) widget.onPage(to.toInt());
    }).catchError((_) {});
  }

  Widget _item(int i, double cardW, double spacing, double h, double sign, double maxW) {
    final d = i - _page;
    final dist = math.min(d.abs(), 2.0);
    final x = sign * d * spacing;
    final drop = 12.0 * dist; // الكروت اللي ورا بتطلع من تحت شوية
    return Positioned(
      left: maxW / 2 + x - cardW / 2,
      top: drop,
      width: cardW,
      height: h - drop,
      child: Transform.scale(
        scale: 1 - 0.07 * dist,
        child: Stack(
          children: [
            Positioned.fill(child: widget.itemBuilder(context, i)),
            if (dist > 0.01)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.14 * dist),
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
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sign = rtl ? -1.0 : 1.0;
    return LayoutBuilder(
      builder: (context, box) {
        final cardW = box.maxWidth * widget.fraction;
        final spacing = cardW * 0.7; // تداخل الكروت: اللي ورا باين من الجوانب
        final h = box.maxHeight;
        // الأبعد الأول، والأقرب آخراً عشان يبقى فوق
        final order = List<int>.generate(widget.count, (i) => i)
          ..sort((x, y) => (y - _page).abs().compareTo((x - _page).abs()));
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: (_) => _anim.stop(),
          onHorizontalDragUpdate: (d) {
            final v = _page - sign * d.delta.dx / spacing;
            setState(() => _page = v.clamp(-0.25, widget.count - 0.75).toDouble());
          },
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            _settle(_page - sign * v / (spacing * 4));
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final i in order)
                if ((i - _page).abs() < 2.2) _item(i, cardW, spacing, h, sign, box.maxWidth),
            ],
          ),
        );
      },
    );
  }
}
