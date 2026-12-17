
import 'package:flutter/material.dart';

import '../core/models/models.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import 'kit.dart';

/// خلفية الصفحة (متدرجة + بقع لونية في الثيم الزجاجي، ألوان سادة في الباقي).
class PageBackground extends StatelessWidget {
  final Widget child;
  const PageBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    // Perf.low (مفتاح إيقاف التمويه): خلفية مسطحة تمامًا — من غير ما نرسم
    // ولا نعمل layout لأي من طبقات التدرج أصلًا
    if (!p.glassy || a.perf == Perf.low) return ColoredBox(color: p.page, child: child);
    return Stack(
      fit: StackFit.expand,
      children: [
        // تدرجات الخلفية (٣ طبقات بحجم الشاشة) معزولة في RepaintBoundary
        // عشان ما تترسمش تاني مع كل rebuild أو سكرول
        Positioned.fill(
          child: RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: p.pageGrad,
                    ),
                  ),
                ),
                if (a.perf != Perf.low && p.orb1.a > 0) ...[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.6, -1.0),
                        radius: 1.0,
                        colors: [p.orb1, p.orb1t],
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-1.0, 1.0),
                        radius: 1.0,
                        colors: [p.orb2, p.orb2t],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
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
    this.padding = const EdgeInsets.all(Sp.x16),
    this.radius = 20,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    // سطح iOS: أبيض مستدير بدون حدود ولا blur
    final surf = p.text.computeLuminance() > 0.5
        ? Colors.white.withValues(alpha: .08)
        : Colors.white;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? surf,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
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
          // (377) مساحة الدوس ٤٤ والكبسولة زي ما هي في النص.
          TapArea(
            onTap: () => onChanged(it.$1),
            button: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 9),
              decoration: BoxDecoration(
                color: it.$1 == value
                    ? a.acc[0]
                    : (p.text.computeLuminance() > 0.5
                        ? Colors.white.withValues(alpha: .08)
                        : Colors.white),
                borderRadius: BorderRadius.circular(18),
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
