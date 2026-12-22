import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/display_prefs.dart';
import '../core/theme/tokens.dart';

/// (258) طيران عنصر من مكان لمكان — بيستخدمه قفل أيقونة التصنيف (٧٠)،
/// عملة التحويل (٦٩)، وكارت التصدير (٦٨). كلهم بيقفوا مع reduce motion.
///
/// [from] و[to] بالإحداثيات العامة (global). الحجم بيتحوّل من حجم [from]
/// لحجم [to]، والمسار بيطلع قوس لفوق، وفي آخر الحركة نطة صغيرة وبعدها استقرار.
Future<void> flyItem(
  BuildContext context, {
  required Rect from,
  required Rect to,
  required Widget child,
  Duration duration = Mot.big,
  double arc = 28,
  bool overshoot = true,
  VoidCallback? onLand,
}) async {
  if (noAnim) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Flight(
      from: from,
      to: to,
      arc: arc,
      overshoot: overshoot,
      duration: duration,
      onDone: () {
        if (entry.mounted) entry.remove();
        onLand?.call();
      },
      child: child,
    ),
  );
  overlay.insert(entry);
}

class _Flight extends StatefulWidget {
  final Rect from, to;
  final double arc;
  final bool overshoot;
  final Duration duration;
  final VoidCallback onDone;
  final Widget child;
  const _Flight({
    required this.from,
    required this.to,
    required this.arc,
    required this.overshoot,
    required this.duration,
    required this.onDone,
    required this.child,
  });

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: widget.duration)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (ctx, _) {
        final t = Curves.easeOutCubic.transform(_c.value);
        final fw = widget.from.width <= 0 ? 1.0 : widget.from.width;
        final w = widget.from.width + (widget.to.width - widget.from.width) * t;
        final sc = w / fw;
        final dx = widget.from.left + (widget.to.left - widget.from.left) * t;
        var dy = widget.from.top +
            (widget.to.top - widget.from.top) * t -
            widget.arc * math.sin(math.pi * t);
        if (widget.overshoot && _c.value > .78) {
          final k = (_c.value - .78) / .22;
          dy += 5 * math.sin(k * math.pi) * (1 - k);
        }
        return Positioned(
          left: dx,
          top: dy,
          child: IgnorePointer(
            child: Transform.scale(
              scale: sc,
              alignment: Alignment.topLeft,
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}

/// (258) آخر أيقونة اتلمست في قايمة الاختيار — بيحطها منتقي البنود عشان
/// الشاشة اللي فتحته تعرف الأيقونة بتطلع من فين.
Rect? lastPickRect;
Color? lastPickColor;
String? lastPickIcon;
