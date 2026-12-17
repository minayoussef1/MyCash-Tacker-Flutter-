import 'package:flutter/material.dart';

import '../core/theme/display_prefs.dart';
import '../core/theme/tokens.dart';
import 'motion.dart';
import 'row_flash.dart';

/// (256) السطر الجديد بيفتح مكانه في القايمة وينزل فيه من فوق.
///
/// بيقعد **بره** [RowFlash] مش جوّه، عشان [lastSavedTx] بيتبلّى (null) جوه
/// RowFlash بعد ما ياخد الإشارة. اللي برّه بيقرا القيمة قبلها ومايمسحهاش.
/// الارتفاع بيتفتح من صفر لطوله الطبيعي، فاللي تحته بينزل لوحده، والسطر نفسه
/// بينزل من فوق ٢٢ نقطة ويكبر من ٩٧٪ لواحد.
class RowDrop extends StatefulWidget {
  final String txId;
  final Widget child;
  const RowDrop({super.key, required this.txId, required this.child});

  @override
  State<RowDrop> createState() => _RowDropState();
}

class _RowDropState extends State<RowDrop>
    with SingleTickerProviderStateMixin {
  // (295) نفس باج row_flash: الكنترولر كان بيتعمل بالكسولة، فالسطر اللي
  // مالمعش بيتشال قبل ما `_c` تتوجد، وييجي dispose يعملها على ودجت متشال.
  late final AnimationController _c;
  bool _on = false;

  @override
  void initState() {
    super.initState();
    // (402) ٣٢٠ms زي باقي حركة السطر، مش ٣٨٠.
    _c = AnimationController(vsync: this, duration: Mot.row, value: 1);
    lastSavedTx.addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (!mounted || lastSavedTx.value != widget.txId) return;
    // (402) «تقليل الحركة» بتاع النظام بيمنع الحركة زي مفتاح التطبيق.
    final off = noAnim || motionOffNow();
    setState(() {
      _on = true;
      if (off) {
        _c.value = 1;
      } else {
        _c.value = 0;
        _c.forward();
      }
    });
  }

  @override
  void dispose() {
    lastSavedTx.removeListener(_check);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_on || noAnim || motionOff(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (ctx, ch) {
        final t = Mot.curve.transform(_c.value);
        final f = Curves.easeOut.transform(
            ((_c.value - .25) / .75).clamp(0.0, 1.0));
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: t,
            child: Opacity(
              opacity: f,
              child: Transform.translate(
                offset: Offset(0, -22 * (1 - f)),
                child: Transform.scale(
                  scale: .97 + .03 * t,
                  alignment: Alignment.topCenter,
                  child: ch,
                ),
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
