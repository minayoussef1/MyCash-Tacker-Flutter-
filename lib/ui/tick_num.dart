import 'package:flutter/material.dart';

import '../core/theme/display_prefs.dart';
import '../core/util/format.dart';

/// (258) رقم بيعّد لوحده من قيمته القديمة للجديدة — رصيد المحفظة بعد التحويل.
/// مع reduce motion بيظهر على طول بالقيمة النهائية.
class TickNum extends StatelessWidget {
  final num value;
  final String cur;
  final TextStyle style;
  final Duration duration;
  const TickNum(
      {super.key,
      required this.value,
      required this.cur,
      this.style = const TextStyle(),
      this.duration = const Duration(milliseconds: 700)});

  @override
  Widget build(BuildContext context) {
    final s = style;
    if (noAnim) return Text('${fmtNum(value.round())} $cur'.trim(), style: s);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (c, v, _) =>
          Text('${fmtNum(v.round())} $cur'.trim(), style: s),
    );
  }
}
