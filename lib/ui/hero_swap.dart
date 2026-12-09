import 'package:flutter/material.dart';

import '../core/theme/display_prefs.dart';

/// (254) محتوى الكارت بيتنقل مكانه: القديم بيرتفع لفوق وبيبهت، والجديد
/// بيطلع من تحت — ٣٠٠ مللي. مع إيقاف الحركة بيبقى cross-fade عادي.
class SwapText extends StatelessWidget {
  final String text;
  final TextStyle style;
  const SwapText({super.key, required this.text, required this.style});

  @override
  Widget build(BuildContext context) {
    // البيزلاين الحقيقي بتاع النص عشان الرقم يفضل متظبط مع العملة اللي جنبه
    final tp = TextPainter(
        text: TextSpan(text: '0', style: style),
        textDirection: TextDirection.ltr)
      ..layout();
    final asc = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    return Baseline(
      baseline: asc,
      baselineType: TextBaseline.alphabetic,
      child: AnimatedSwitcher(
        duration: Duration(milliseconds: noAnim ? 0 : 300),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (cur, prev) => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: <Widget>[...prev, if (cur != null) cur],
        ),
        transitionBuilder: (child, anim) {
          final k = child.key;
          final incoming = k is ValueKey<String> && k.value == text;
          return FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: anim.drive(Tween<Offset>(
                begin: Offset(0, incoming ? 0.55 : -0.55),
                end: Offset.zero,
              )),
              child: child,
            ),
          );
        },
        child: Text(
          text,
          key: ValueKey<String>(text),
          maxLines: 1,
          softWrap: false,
          style: style,
        ),
      ),
    );
  }
}

/// (254) سطر الاسم فوق الرقم: نفس الحركة، من غير بيزلاين.
class SwapLine extends StatelessWidget {
  final String text;
  final TextStyle style;
  const SwapLine({super.key, required this.text, required this.style});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Duration(milliseconds: noAnim ? 0 : 300),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (cur, prev) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: <Widget>[...prev, if (cur != null) cur],
      ),
      transitionBuilder: (child, anim) {
        final k = child.key;
        final incoming = k is ValueKey<String> && k.value == text;
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: anim.drive(Tween<Offset>(
              begin: Offset(0, incoming ? 0.55 : -0.55),
              end: Offset.zero,
            )),
            child: child,
          ),
        );
      },
      child: Text(
        text,
        key: ValueKey<String>(text),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}
