import 'package:flutter/material.dart';

import '../core/util/format.dart';
import 'motion.dart';

/// (258) رقم بيعّد لوحده من قيمته القديمة للجديدة — رصيد المحفظة بعد التحويل.
/// مع reduce motion بيظهر على طول بالقيمة النهائية.
///
/// (402) بقى على [AnimNum]: نفس السلوك، ومعاه احترام «تقليل الحركة» بتاع
/// النظام مش بس مفتاح التطبيق.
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
  Widget build(BuildContext context) => AnimNum(
        value: value,
        duration: duration,
        builder: (c, v) => Text('${fmtNum(v.round())} $cur'.trim(), style: style),
      );
}
