import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../core/models/models.dart';
import '../core/theme/app_scope.dart';

/// خلفية الصفحة (متدرجة + بقع لونية في الثيم الزجاجي، ألوان سادة في الباقي).
class PageBackground extends StatelessWidget {
  final Widget child;
  const PageBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    if (!p.glassy) return ColoredBox(color: p.page, child: child);
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: p.pageGrad,
              ),
            ),
          ),
        ),
        if (a.perf != Perf.low && p.orb1.a > 0) ...[
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.6, -1.0),
                  radius: 1.0,
                  colors: [p.orb1, p.orb1t],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-1.0, 1.0),
                  radius: 1.0,
                  colors: [p.orb2, p.orb2t],
                ),
              ),
            ),
          ),
        ],
        child,
      ],
    );
  }
}

/// كارت زجاجي. البلور بيتقفل لوحده في الأداء المنخفض.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final br = BorderRadius.circular(radius);
    final low = a.perf == Perf.low;
    final deco = BoxDecoration(
      color: color ?? p.glass,
      borderRadius: br,
      border: Border.all(color: p.line),
      gradient: (p.glassy && a.perf == Perf.high) ? p.sheen : null,
      boxShadow: low
          ? null
          : [
              BoxShadow(
                color: p.shadowColor,
                blurRadius: p.shadowBlur,
                offset: Offset(0, p.shadowDy),
              ),
            ],
    );
    final box = Container(padding: padding, decoration: deco, child: child);
    final s = a.blur;
    if (s <= 0) return box;
    return ClipRRect(
      borderRadius: br,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: s, sigmaY: s),
        child: box,
      ),
    );
  }
}

/// أزرار اختيار (زي الـ chips في نسخة HTML).
class Seg<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  const Seg({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final it in items)
          GestureDetector(
            onTap: () => onChanged(it.$1),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: it.$1 == value ? a.acc[0] : p.inp,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: it.$1 == value ? Colors.transparent : p.line,
                ),
              ),
              child: Text(
                it.$2,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: it.$1 == value ? Colors.white : p.text,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
