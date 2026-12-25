import 'package:flutter/material.dart';
import '../core/util/format.dart';

import '../core/theme/display_prefs.dart';

/// (252) عدّاد المبلغ: كل رقم في عمود لوحده. لما الرقم يتغيّر، العمود بيلف —
/// القديم بيطلع لفوق بره السطر والجديد بييجي من تحت — ٢٦٠ مللي، و٣٠ مللي بين
/// كل عمود والتاني (من اليمين، عمود الوحدات الأول). مع إيقاف الحركة الرقم
/// بيتغيّر على طول من غير لف.
class DigitRoll extends StatelessWidget {
  final String text;
  final TextStyle style;

  /// (551) مدة اللفة. ٢٦٠ هي الافتراضية لكل المبالغ في التطبيق؛ البادج في
  /// الجرس بيلف أسرع (١٨٠) عشان الحركة بتاعته أقصر.
  final int ms;
  const DigitRoll(
      {super.key, required this.text, required this.style, this.ms = 260});

  @override
  Widget build(BuildContext context) {
    final chars = text.split('');
    // (253) ارتفاع العمود ثابت، فبنقول للـ Row اللي حوالينا البيزلاين الحقيقي
    // بتاع النص جوه العمود — عشان الرقم يفضل متظبط مع العملة اللي جنبه.
    final tp = TextPainter(
        text: TextSpan(text: '0', style: style),
        textDirection: TextDirection.ltr)
      ..layout();
    final asc = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    return Baseline(
      baseline: asc,
      baselineType: TextBaseline.alphabetic,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        children: [
          for (var i = 0; i < chars.length; i++)
            _RollColumn(
              ch: chars[i],
              style: style,
              ms: ms,
              index: chars.length - 1 - i,
            ),
        ],
      ),
    );
  }
}

class _RollColumn extends StatefulWidget {
  final String ch;
  final TextStyle style;
  final int ms;
  final int index;
  const _RollColumn(
      {required this.ch, required this.style, required this.ms, required this.index});

  @override
  State<_RollColumn> createState() => _RollColumnState();
}

class _RollColumnState extends State<_RollColumn>
    with SingleTickerProviderStateMixin {
  late String _prev = widget.ch;
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: noAnim ? 0 : widget.ms),
      value: 1);

  @override
  void didUpdateWidget(covariant _RollColumn old) {
    super.didUpdateWidget(old);
    if (old.ch == widget.ch) return;
    _prev = old.ch;
    if (noAnim) {
      _c.value = 1;
      return;
    }
    _c.value = 0;
    Future<void>.delayed(Duration(milliseconds: widget.index * 30), () {
      if (mounted && _c.value == 0) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// عرض العمود = عرض رقم واحد بنفس الخط، عشان الأعمدة ما تتزحلقش
  double _colW() {
    final tp = TextPainter(
        // (402) الصفر من نفس دالة الأرقام بدل حرف عربي مكتوب في اليد.
              text: TextSpan(text: d2a('0'), style: widget.style),
        textDirection: TextDirection.ltr)
      ..layout();
    return tp.width;
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.style;
    final h = (st.fontSize ?? 16) * 1.5;
    return SizedBox(
      width: _colW(),
      height: h,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _c,
          builder: (ctx, _) {
            final t = Curves.easeOutCubic.transform(_c.value);
            return Stack(
              children: [
                if (t < 1)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: -t * h,
                    child: Text(_prev,
                        style: st,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        softWrap: false),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: (1 - t) * h,
                  child: Text(widget.ch,
                      style: st,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      softWrap: false),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
