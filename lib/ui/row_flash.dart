import 'package:flutter/material.dart';

import '../core/theme/display_prefs.dart';
import 'motion.dart';
import '../core/theme/tokens.dart';

/// (252) آخر عملية اتحفظت: السطر الجديد بيلحق يظهر في القايمة وهو لابس لون
/// تصنيفه، واللون بيبهت في نص ثانية. القيمة بتتقري مرة واحدة وبعدين بتتفضى،
/// فالسطر مش بيرجع يلمع مع أي rebuild تاني.
final ValueNotifier<String?> lastSavedTx = ValueNotifier<String?>(null);

class RowFlash extends StatefulWidget {
  final String txId;
  final Color color;
  final Widget child;
  const RowFlash(
      {super.key, required this.txId, required this.color, required this.child});

  @override
  State<RowFlash> createState() => _RowFlashState();
}

class _RowFlashState extends State<RowFlash>
    with SingleTickerProviderStateMixin {
  // (293) الكنترولر بيتعمل في initState مش بالكسولة: السطر اللي مالمعش
  // أبدًا كان بيتشال من غير ما `_c` تتعمل، فييجي dispose يعملها — ووقتها
  // الودجت بقى متشال من الشجرة، و`TickerMode` مش بيلاقي أبوه.
  late final AnimationController _c;
  bool _on = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: Mot.big, value: 1);
    lastSavedTx.addListener(_check);
    // لو القيمة كانت اتحطت قبل ما السطر يتبني (حفظ سريع) نلحقها في أول فريم
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  /// بيبدأ اللمعة لما الحفظ يعلن عن العملية — مش وقت إضافتها — عشان تبان
  /// والشيت لسه بينزل، مش وهو مستخبي وراه.
  void _check() {
    if (!mounted || lastSavedTx.value != widget.txId) return;
    lastSavedTx.value = null;
    // (402) «تقليل الحركة» بتاع النظام بيمنع اللمعة زي مفتاح التطبيق.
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
    if (!_on) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (ctx, ch) => DecoratedBox(
        decoration: BoxDecoration(
            color: widget.color.withValues(alpha: .14 * (1 - _c.value))),
        child: ch,
      ),
      child: widget.child,
    );
  }
}
