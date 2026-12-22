import 'package:flutter/material.dart';

import '../core/models/models.dart';
import '../core/theme/display_prefs.dart';
import 'tx_row.dart';
import '../core/theme/tokens.dart';

/// آخر مستطيل اتضغط عليه طويلًا في أي سطر — بيتحسب في [TxRow] وقت الضغطة.
Rect? lastRowRect;

/// (256) قشرة «تكرار»: نسخة من السطر بتتقشر من مكانه وتطلع لفوق وتختفي،
/// والسطر الجديد بيظهر في القايمة في نفس اللحظة.
///
/// القشرة بتطلع لفوق ٥٦ نقطة وبتصغر لـ٩٦٪ وبتختفي في ٣٠٠ مللي. مش بتقيس
/// مكان السطر الجديد — ده محتاج مقياس للوجهة، ولو مطلوب نعمله بعدين.
void peelTxCopy(BuildContext context, Tx x, String cur) {
  final rect = lastRowRect;
  if (rect == null || noAnim) return;
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Peel(
      rect: rect,
      child: TxRow(tx: x, cur: cur),
      onDone: () {
        if (entry.mounted) entry.remove();
      },
    ),
  );
  overlay.insert(entry);
}

class _Peel extends StatefulWidget {
  final Rect rect;
  final Widget child;
  final VoidCallback onDone;
  const _Peel(
      {required this.rect, required this.child, required this.onDone});

  @override
  State<_Peel> createState() => _PeelState();
}

class _PeelState extends State<_Peel> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Mot.move)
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
      builder: (ctx, ch) {
        final t = Curves.easeOutCubic.transform(_c.value);
        final f = Curves.easeIn.transform(_c.value);
        return Positioned(
          left: widget.rect.left,
          top: widget.rect.top - 56 * t,
          width: widget.rect.width,
          child: IgnorePointer(
            child: Opacity(
              opacity: 1 - f,
              child: Transform.scale(
                scale: 1 - .04 * t,
                alignment: Alignment.topCenter,
                child: ch,
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
