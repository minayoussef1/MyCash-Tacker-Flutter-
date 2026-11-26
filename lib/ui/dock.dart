import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/sic_data.dart';
import '../core/models/models.dart';
import 'widgets.dart';

/// الدوك: كبسولة زجاج + فقاعة تحت التاب المختار + زرار + في النص.
/// بالسحب: الفقاعة بتتبع الصباع، والتاب اللي تحتها بيتلوّن، وفوقها عدسة مكبّرة.
/// لما الفقاعة تقف فوق أيقونة بتتموّج، ولما تشيل الصباع بتتزحلق للتاب.
class AppDock extends StatefulWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onFab;
  const AppDock({super.key, required this.index, required this.onTap, required this.onFab});

  @override
  State<AppDock> createState() => _AppDockState();
}

/// تحميل shader العدسة مرة واحدة
class _Lens {
  static FragmentProgram? prog;
  static Future<void>? _loading;
  static Future<void> load() => _loading ??= FragmentProgram.fromAsset('shaders/lens.frag').then((p) {
        prog = p;
      });
}

class _AppDockState extends State<AppDock> with SingleTickerProviderStateMixin {
  /// مركز الصباع على الدوك أثناء السحب (null = مش بيتسحب)
  double? _dragCx;

  /// تموج الفقاعة لما تقف فوق أيقونة
  late final AnimationController _wob =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  Timer? _settle;

  @override
  void dispose() {
    _settle?.cancel();
    _wob.dispose();
    super.dispose();
  }

  void _startSettle() {
    _settle?.cancel();
    // لو الصباع وقف 140 ملي ثانية، الفقاعة "وقفت" فوق التاب
    _settle = Timer(const Duration(milliseconds: 140), () {
      if (mounted && _dragCx != null) _wob.forward(from: 0);
    });
  }

  void _endDrag() {
    _settle?.cancel();
    _wob.reset();
  }

  /// الفلتر حسب الأداء: high = shader انكسار، mid = blur خفيف، low = مفيش فلتر خالص
  ImageFilter? _bubbleFilter(Perf perf, double w, double h, double strength) {
    if (perf == Perf.low) return null;
    if (perf == Perf.mid) return ImageFilter.blur(sigmaX: 6, sigmaY: 6);
    final prog = _Lens.prog;
    if (prog == null) return ImageFilter.blur(sigmaX: 14, sigmaY: 14);
    final sh = prog.fragmentShader()
      ..setFloat(0, w)
      ..setFloat(1, h)
      ..setFloat(2, strength)
      ..setFloat(3, _wob.value * math.pi * 2);
    return ImageFilter.shader(sh);
  }

  /// العدسة: في low بتترسم من غير فلتر، وفي mid/high بفلتر الانكسار
  Widget _lensFx(Perf perf, double w, Widget child) {
    final f = _bubbleFilter(perf, w, 70, 0.45);
    return f == null ? child : BackdropFilter(filter: f, child: child);
  }

  Widget _wobble(Widget child) => AnimatedBuilder(
        animation: _wob,
        child: child,
        builder: (_, c) {
          final t = _wob.value;
          // ارتداد ناعم واحد يتلاشى (زي نقطة مية بتستقر)، من غير تذبذب
          final amp = (1 - t) * 0.04;
          final s = math.sin(t * math.pi);
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(1 + amp * s, 1 - amp * s * 0.6, 1),
            child: c,
          );
        },
      );

  Widget _icon(int i, bool on, Color c) {
    switch (i) {
      case 0:
        return AppIcon.raw(on ? kHomeFilled : kHomeOutline, size: 25, color: c, stroke: 1.7, filled: on);
      case 1:
        return PngIcon('nav_rep', size: 26, color: c);
      case 2:
        return PngIcon('nav_log', size: 26, color: c);
      default:
        return AppIcon.raw(on ? kGearFilled : kGearOutline, size: 25, color: c, stroke: 1.7, filled: on);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    final perf = a.perf;
    if (perf == Perf.high && _Lens.prog == null) {
      _Lens.load().then((_) {
        if (mounted) setState(() {});
      });
    }
    const keys = ['nav_home', 'nav_reports', 'nav_log', 'nav_settings'];
    const fabSlot = 0.0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Row(
          textDirection: TextDirection.ltr, // الكبسولة يسار و+ يمين دايماً
          children: [
            Expanded(
              child: _Glass(
          radius: 38,
          color: p.nav,
          padding: EdgeInsets.zero,
          child: SizedBox(
            height: 76,
            child: LayoutBuilder(
              builder: (context, box) {
                final maxW = box.maxWidth;
                final w = (maxW - fabSlot) / 4; // عرض كل تاب
                final bw = w - 4; // عرض الفقاعة وهي ساكنة (كبسولة أعرض شوية زي iOS 26)
                final bwDrag = bw + 16; // عرضها وهي متمدّدة بالسحب
                // مكان كل تاب: التابين اليمين قبل الزرار، والشمال بعده
                final rtl = Directionality.of(context) == TextDirection.rtl;
                double slotLeft(int i) => i < 2 ? i * w : 2 * w + fabSlot + (i - 2) * w;
                // في العربي الصف بيتعكس، فنعكس مكان الفقاعة عشان تطابق التاب الصح
                double visLeft(int i) => rtl ? maxW - slotLeft(i) - w : slotLeft(i);
                double restLeft(int i) => visLeft(i) + 5;
                double centerOf(int i) => visLeft(i) + w / 2;

                final dragging = _dragCx != null;
                final cx = _dragCx ?? 0;

                // التاب اللي تحت الصباع (أثناء السحب) أو المختار
                var active = widget.index;
                if (dragging) {
                  var bd = double.infinity;
                  for (var i = 0; i < 4; i++) {
                    final dd = (centerOf(i) - cx).abs();
                    if (dd < bd) {
                      bd = dd;
                      active = i;
                    }
                  }
                }

                Widget item(int i) {
                  final on = active == i;
                  final c = on ? a.acc[0] : p.mut;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onTap(i),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _icon(i, on, c),
                          const SizedBox(height: 3),
                          Text(t(keys[i]),
                              maxLines: 1,
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c)),
                        ],
                      ),
                    ),
                  );
                }

                // العدسة المكبّرة: أيقونة التاب اللي تحت الفقاعة بتتكبّر جوه الفقاعة
                final lensLeft = cx - bwDrag / 2;
                final iconX = centerOf(active) - lensLeft;
                const iconY = 27.0;
                const r = BorderRadius.all(Radius.circular(30));

                return Stack(
                  children: [
                    AnimatedPositioned(
                      // أثناء السحب الفقاعة بتتبع الصباع فوراً، وبعده بتتزحلق للتاب
                      duration: dragging ? Duration.zero : const Duration(milliseconds: 420),
                      curve: Curves.easeOutBack,
                      left: dragging ? lensLeft : restLeft(widget.index),
                      top: dragging ? 3 : 6,
                      width: dragging ? bwDrag : bw,
                      height: dragging ? 70 : 64,
                      child: _wobble(_Bubble(
                        color: a.acc[0],
                        lifted: dragging,
                        perf: perf,
                        filter: _bubbleFilter(perf, dragging ? bwDrag : bw, dragging ? 70 : 64, dragging ? 0.45 : 0.3),
                      )),
                    ),
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragStart: (_) {
                          setState(() => _dragCx = restLeft(widget.index) + bw / 2);
                          _startSettle();
                        },
                        onHorizontalDragUpdate: (d) {
                          final lo = 5 + bwDrag / 2;
                          final hi = maxW - 5 - bwDrag / 2;
                          final v = (_dragCx ?? centerOf(widget.index)) + d.delta.dx;
                          setState(() => _dragCx = v < lo ? lo : (v > hi ? hi : v));
                          _startSettle();
                        },
                        onHorizontalDragEnd: (_) {
                          final x = _dragCx;
                          _endDrag();
                          if (x == null) return;
                          var best = widget.index;
                          var bestD = double.infinity;
                          for (var i = 0; i < 4; i++) {
                            final dd = (x - centerOf(i)).abs();
                            if (dd < bestD) {
                              bestD = dd;
                              best = i;
                            }
                          }
                          setState(() => _dragCx = null);
                          if (best != widget.index) {
                            HapticFeedback.selectionClick();
                            widget.onTap(best);
                          }
                        },
                        onHorizontalDragCancel: () {
                          _endDrag();
                          setState(() => _dragCx = null);
                        },
                        child: Row(
                          children: [
                            Expanded(child: item(0)),
                            Expanded(child: item(1)),
                            Expanded(child: item(2)),
                            Expanded(child: item(3)),
                          ],
                        ),
                      ),
                    ),
                    if (dragging)
                      Positioned(
                        left: lensLeft,
                        top: 3,
                        width: bwDrag,
                        height: 70,
                        child: _wobble(
                          IgnorePointer(
                            child: ClipRRect(
                              borderRadius: r,
                              child: _lensFx(
                                perf,
                                bwDrag,
                                Stack(
                                  children: [
                                    // حافة العدسة بتتغمّق شوية زي الزجاج المكبّر
                                    const Positioned.fill(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius: r,
                                          gradient: RadialGradient(
                                            colors: [Color(0x00FFFFFF), Color(0x59FFFFFF)],
                                            stops: [0.55, 1],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      left: iconX - 40,
                                      top: 0,
                                      width: 80,
                                      height: 70,
                                      child: Center(
                                        child: Transform.scale(
                                          scale: 1.2,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              _icon(active, true, a.acc[0]),
                                              const SizedBox(height: 3),
                                              Text(t(keys[active]),
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w700,
                                                      color: a.acc[0])),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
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
        onTap: widget.onFab,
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

/// الكبسولة الزجاجية على طريقة iOS 26: تنعيم + حافة بيضا رفيعة + ظل ناعم + blur حسب الأداء
class _Glass extends StatelessWidget {
  final double radius;
  final Color color;
  final EdgeInsets padding;
  final Widget child;
  const _Glass({required this.radius, required this.color, required this.padding, required this.child});

  @override
  Widget build(BuildContext context) {
    final perf = AppScope.of(context).perf;
    final r = BorderRadius.circular(radius);
    final body = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: perf == Perf.low ? .8 : .5),
            color.withValues(alpha: .82),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: .95), width: 1.2),
        boxShadow: perf == Perf.low
            ? null
            : [BoxShadow(color: Colors.black.withValues(alpha: .16), blurRadius: 32, offset: const Offset(0, 14))],
      ),
      child: child,
    );
    if (perf == Perf.low) return ClipRRect(borderRadius: r, child: body);
    final sg = perf == Perf.high ? 20.0 : 8.0;
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: sg, sigmaY: sg), child: body),
    );
  }
}

/// الفقاعة الزجاجية بثلاث مستويات:
/// high: blur/انكسار + ظل قوي + لمعة. mid: blur خفيف + ظل أخف. low: لون وحافة بس (خفيف على الرام 2).
class _Bubble extends StatelessWidget {
  final Color color;
  final bool lifted;
  final Perf perf;
  final ImageFilter? filter;
  const _Bubble({required this.color, this.lifted = false, required this.perf, this.filter});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(30);
    final body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: perf == Perf.low
              ? [color.withValues(alpha: .34), color.withValues(alpha: .14)]
              : [color.withValues(alpha: .34), color.withValues(alpha: .12)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: .9), width: 1.6),
        boxShadow: perf == Perf.low
            ? null
            : [
                BoxShadow(
                  color: color.withValues(alpha: perf == Perf.high ? (lifted ? .28 : .18) : .10),
                  blurRadius: perf == Perf.high ? (lifted ? 26 : 18) : 10,
                  offset: Offset(0, perf == Perf.high ? (lifted ? 10 : 6) : 4),
                ),
              ],
      ),
      child: perf == Perf.low
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: r,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [
                    Colors.white.withValues(alpha: lifted ? .75 : .6),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
    );
    if (perf == Perf.low) return body;
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: filter ?? ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: body,
      ),
    );
  }
}
