import 'package:flutter/material.dart';

import '../core/theme/display_prefs.dart';
import '../core/theme/tokens.dart';

/// زرار الحفظ (٢٤٩): بيصغر تحت الصباع بظل أضيق، وبعد الحفظ بيتحوّل دوايرة
/// والعلامة بتترسم خط واحد. مع reduce motion بيظهر العلامة على طول.
class SaveMorphButton extends StatefulWidget {
  const SaveMorphButton({
    super.key,
    required this.label,
    required this.color,
    required this.onCommit,
    required this.onDone,
  });

  final String label;
  final Color color;

  /// بترجع true لو الحفظ نجح. لو false الزرار بيرجع لحاله.
  final Future<bool> Function() onCommit;

  /// بتتنادى بعد ما العلامة تترسم (قفل الشاشة مثلًا).
  final VoidCallback onDone;

  @override
  State<SaveMorphButton> createState() => _SaveMorphButtonState();
}

class _SaveMorphButtonState extends State<SaveMorphButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: noAnim ? 0 : 380));

  bool _down = false;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _fire() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await widget.onCommit();
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _down = false;
      });
      return;
    }
    if (noAnim) {
      await Future<void>.delayed(const Duration(milliseconds: 240));
      if (mounted) widget.onDone();
      return;
    }
    await _c.forward();
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (c, cs) {
        final full = cs.maxWidth;
        return AnimatedBuilder(
          animation: _c,
          builder: (c, __) {
            final t = _c.value;
            final k = Curves.easeOutCubic.transform((t / .58).clamp(0.0, 1.0));
            final w = full + (56 - full) * k;
            final h = 52 + 4 * k;
            final r = 14 + 14 * k;
            final labelA = (1 - (t / .24)).clamp(0.0, 1.0);
            final chk = ((t - .30) / .70).clamp(0.0, 1.0);
            return Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: _busy ? null : (_) => setState(() => _down = true),
                onTapUp: _busy
                    ? null
                    : (_) {
                        setState(() => _down = false);
                        _fire();
                      },
                onTapCancel: _busy ? null : () => setState(() => _down = false),
                child: AnimatedScale(
                  scale: _down ? .965 : 1,
                  duration: Duration(milliseconds: noAnim ? 0 : 120),
                  curve: Curves.easeOut,
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: noAnim ? 0 : 140),
                    curve: Curves.easeOut,
                    width: w,
                    height: h,
                    decoration: BoxDecoration(
                      color: _down
                          ? (Color.lerp(widget.color, Colors.black, .06) ??
                              widget.color)
                          : widget.color,
                      borderRadius: BorderRadius.circular(r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: _down ? .18 : .12),
                          blurRadius: _down ? 8 : 18,
                          offset: Offset(0, _down ? 3 : 8),
                        ),
                      ],
                    ),
                    child: t > 0
                        ? Center(
                            child: CustomPaint(
                              size: const Size(26, 26),
                              painter: _CheckPainter(chk, Colors.white),
                            ),
                          )
                        : Center(
                            child: Opacity(
                              opacity: labelA,
                              child: Text(
                                widget.label,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: Fs.bodyL),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// العلامة: الضلع القصير الأول وبعده الطويل، بأطراف مدوّرة.
class _CheckPainter extends CustomPainter {
  _CheckPainter(this.p, this.color);

  final double p;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * .12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final w = size.width, h = size.height;
    final p0 = Offset(w * .26, h * .53);
    final p1 = Offset(w * .44, h * .70);
    final p2 = Offset(w * .76, h * .32);
    final a = (p / .45).clamp(0.0, 1.0);
    final b = ((p - .45) / .55).clamp(0.0, 1.0);
    if (a > 0) canvas.drawLine(p0, Offset.lerp(p0, p1, a)!, paint);
    if (b > 0) canvas.drawLine(p1, Offset.lerp(p1, p2, b)!, paint);
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.p != p || old.color != color;
}
