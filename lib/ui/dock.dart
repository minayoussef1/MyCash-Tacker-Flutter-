import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/models/models.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/sic_data.dart';

/// الدوك على طريقة iOS (نفس ستايل تطبيق Cherry): شريط عائم مبوّب بزوايا مدوّرة،
/// والتاب المختار ليه كبسولة بتنزلق بين التابات وبتتسحب بالصباع يمين وشمال.
class AppDock extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onFab;
  const AppDock({super.key, required this.index, required this.onTap, required this.onFab});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    const keys = ['nav_home', 'nav_reports', 'nav_log', 'nav_settings'];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Row(
          textDirection: TextDirection.ltr, // الكبسولة يسار و+ يمين دايماً
          children: [
            Expanded(
              child: _Bar(
                index: index,
                labels: [for (final k in keys) t(k)],
                onTap: onTap,
              ),
            ),
            const SizedBox(width: 10),
            _addBtn(a),
          ],
        ),
      ),
    );
  }

  /// زرار + الدائري على اليمين (نفس مهمة زرار الإضافة القديم)
  Widget _addBtn(AppScope a) => GestureDetector(
        onTap: onFab,
        child: SizedBox(
          width: 76,
          height: 76,
          child: Center(
            child: Container(
              width: 62,
              height: 62,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [a.acc[0], a.acc[0].withValues(alpha: .7)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: a.acc[0].withValues(alpha: .38),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const AppIcon('plus', size: 28, color: Colors.white, stroke: 2.4),
            ),
          ),
        ),
      );
}

/// الكبسولة الزجاجية: blur حسب مستوى الأداء، وحافة رفيعة، وكبسولة مختارة بتتحرك بالسحب
class _Bar extends StatefulWidget {
  final int index;
  final List<String> labels;
  final ValueChanged<int> onTap;
  const _Bar({required this.index, required this.labels, required this.onTap});

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  /// مركز الكبسولة أثناء السحب (بكسل من الشمال الفعلي، null = مش بيتسحب)
  double? _dragX;

  /// آخر تاب وقفنا فوقه أثناء السحب (عشان الهابتك ميتكررش)
  int _hover = -1;

  void _select(int i) {
    if (i == widget.index) return;
    HapticFeedback.selectionClick();
    widget.onTap(i);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final perf = a.perf;
    final r = BorderRadius.circular(32);

    // ضبط لكل وضع زي iOS: الداكن زجاج غامق بحد فاتح، والفاتح أبيض بحد غامق خفيف وظل ناعم
    final dark = p.brightness == Brightness.dark;
    // كل مستوى أداء ليه شكله المقصود: خفيف = شريط مصمت كامل (نفس الشكل ببلاش)،
    // متوسط = blur خفيف وشفافية أقل، عالي = blur كامل وأعلى شفافية
    final barAlpha = switch (perf) {
      Perf.low => 1.0,
      Perf.mid => dark ? .88 : .93,
      Perf.high => dark ? .85 : .9,
    };

    return LayoutBuilder(
      builder: (context, box) {
        final W = box.maxWidth;
        final slotW = (W - 12) / 4; // عرض التاب (6 بادينج من كل ناحية)
        final rtl = Directionality.of(context) == TextDirection.rtl;

        // مكان التاب i بالبكسل من الشمال الفعلي (العربي بيعكس الترتيب)
        double leftOf(int i) => 6 + (rtl ? 3 - i : i) * slotW;
        // أقرب تاب لنقطة x
        int indexAt(double x) {
          final iL = ((x - 6) / slotW).floor().clamp(0, 3).toInt();
          return rtl ? 3 - iL : iL;
        }

        final dragging = _dragX != null;
        final active = dragging ? indexAt(_dragX!) : widget.index;
        final pillLeft = dragging
            ? (_dragX! - slotW / 2).clamp(6.0, W - 6 - slotW).toDouble()
            : leftOf(widget.index);
        final pillColor =
            a.acc[0].withValues(alpha: dark ? .22 : .14);

        final stack = Stack(
          children: [
            // الكبسولة المختارة: بتنزلق مع التاب الجديد وبتتبع الصباع أثناء السحب
            AnimatedPositioned(
              duration: dragging ? Duration.zero : const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              left: pillLeft,
              top: 6,
              width: slotW,
              height: 52,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: pillColor,
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
              ),
            ),
            // التابات
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Row(
                  children: [
                    for (var i = 0; i < 4; i++)
                      Expanded(
                        child: _Slot(
                          i: i,
                          label: widget.labels[i],
                          selected: i == active,
                          onTap: () => _select(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // طبقة السحب فوق الكل: الضغط العادي بيوصل للتابات، والسحب الأفقي بيحرك الكبسولة
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: (_) {
                  _hover = widget.index;
                  setState(() => _dragX = leftOf(widget.index) + slotW / 2);
                },
                onHorizontalDragUpdate: (d) {
                  var v = (_dragX ?? (leftOf(widget.index) + slotW / 2)) + d.delta.dx;
                  final lo = 6 + slotW / 2, hi = W - 6 - slotW / 2;
                  v = v < lo ? lo : (v > hi ? hi : v);
                  final h = indexAt(v);
                  if (h != _hover) {
                    _hover = h;
                    HapticFeedback.selectionClick();
                  }
                  setState(() => _dragX = v);
                },
                onHorizontalDragEnd: (_) {
                  final x = _dragX;
                  setState(() => _dragX = null);
                  if (x == null) return;
                  final target = indexAt(x);
                  // الهابتك اتعمل وهو بيعدّي على التاب، فهنا بنبدّل بس
                  if (target != widget.index) widget.onTap(target);
                },
                onHorizontalDragCancel: () => setState(() => _dragX = null),
              ),
            ),
          ],
        );

        final bar = Container(
          height: 64,
          decoration: BoxDecoration(
            color: dark ? p.nav.withValues(alpha: barAlpha) : Colors.white.withValues(alpha: barAlpha),
            borderRadius: r,
            border: Border.all(
              color: dark ? p.line : Colors.black.withValues(alpha: .10),
              width: 0.5,
            ),
            boxShadow: [
              BoxShadow(
                color: dark
                    ? Colors.black.withValues(alpha: perf == Perf.low ? .4 : .28)
                    : Color(perf == Perf.low ? 0x1F101828 : 0x14101828),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: stack,
        );

        if (perf == Perf.low) return ClipRRect(borderRadius: r, child: bar);
        final sg = perf == Perf.high ? 24.0 : 12.0;
        return ClipRRect(
          borderRadius: r,
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: sg, sigmaY: sg), child: bar),
        );
      },
    );
  }
}

/// تاب واحد: ضغطة بتصغّره لحظياً، والمختار أيقونته بتنط (الكبسولة نفسها في _Bar)
class _Slot extends StatefulWidget {
  final int i;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Slot({required this.i, required this.label, required this.selected, required this.onTap});

  @override
  State<_Slot> createState() => _SlotState();
}

class _SlotState extends State<_Slot> {
  bool _pressed = false;

  Widget _icon(bool on, Color c) {
    switch (widget.i) {
      case 0:
        return AppIcon.raw(on ? kHomeFilled : kHomeOutline, size: 24, color: c, stroke: 1.7, filled: on);
      case 1:
        return PngIcon('nav_rep', size: 24, color: c);
      case 2:
        return PngIcon('nav_log', size: 24, color: c);
      default:
        return AppIcon.raw(on ? kGearFilled : kGearOutline, size: 24, color: c, stroke: 1.7, filled: on);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final on = widget.selected;
    final c = on ? a.acc[0] : p.mut;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.9 : 1.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: on ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: _icon(on, c),
            ),
            const SizedBox(height: 2),
            Text(
              widget.label,
              maxLines: 1,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: c),
            ),
          ],
        ),
      ),
    );
  }
}
