// (531) الدوك الجديد — أرقام موك مينا بالحرف:
//  - عايم: ١٦ من كل جنب، ٢٤ من تحت، ارتفاع ٥٨، نصف قطر كامل.
//  - سطح: أبيض ٨٦٪ (صلب، من غير BackdropFilter)، حافة داخلية شعرة بيضاء ٩٠٪،
//    وظلين ناعمين (0 12 32 / 8%) + (0 2 6 / 4%).
//  - حشو داخلي ٦. الكبسولة النشطة ٦ من فوق ومن تحت، #007AFF، وظل أزرق.
//  - ٤ تابات flex 1 والنشط flex 1.85، الأيقونات ٢١ والنشطة scale 1.05.
//  - الاسم على المختار بس، أبيض، وعرضه محجوز دايمًا — بيتغيّر بالتلاشي بس،
//    مفيش قصّ عرض (ده اللي كان بيخلّي الكبسولة تبقى دايرة في نص الحركة).
//  - الكبسولة وعرض التاب بيتحركوا بأنيميشن واحد: ٤٢٠ms
//    cubic-bezier(0.34, 1.35, 0.64, 1). مفيش أنيميشنين متوازيين.
//  - ضغط مطوّل ١٨٠ms: الكبسولة تتبع الصباع تاب تاب، وتستقر لما تسيب.
//
// اللي اتشال من الملف القديم: مسار الزجاج والعدسة بالكامل (liquid_glass_easy)،
// _Bubble، _BlurBar، _RefBar، _GlassBar، _LensBar، _DropLens، _BarShell،
// _ClosedBar، _Slot، dockLensDiag.
import 'dart:async';

import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/tokens.dart';
import 'sf_tab_icons.dart';

const double _kBarH = 58;
const double _kSide = 16;
const double _kPad = 6;
const double _kCapH = _kBarH - _kPad * 2;
const double _kIcon = 21;

/// وزن التاب النشط من وزن التاب العادي.
const double _kSelFlex = 1.85;

/// مدة ومنحنى الحركة — واحد للكبسولة وعرض التاب مع بعض.
const Duration _kMove = Duration(milliseconds: 420);
const Cubic _kCurve = Cubic(0.34, 1.35, 0.64, 1);

/// ضغط مطوّل قبل ما الكبسولة تبدأ تمشي مع الصباع.
const Duration _kHold = Duration(milliseconds: 180);

/// (339/487) مساحة الدوك تحت أي شاشة.
double dockClearance(double inset) {
  final bottomPad = inset > 0 ? 8.0 : 24.0;
  return inset + bottomPad + _kBarH + 10 + 16;
}

/// (530) سحب الصباع بين التابات متفعّل.
bool get dockDragEnabled => true;


/// فلتر الزجاج بتاع شريط «تراجع» (HUD) — لسه مستخدم في status_bar.dart.
/// الدوك نفسه مابيستعملوش: سطحه صلب.
ImageFilter glassFilter({double blurScale = 1}) => ImageFilter.compose(
      outer: ColorFilter.matrix(_satMatrix(1.5)),
      inner: ImageFilter.blur(sigmaX: 14 * blurScale, sigmaY: 14 * blurScale),
    );

List<double> _satMatrix(double s) {
  final r = (1 - s) * .213;
  final g = (1 - s) * .715;
  final b = (1 - s) * .072;
  return <double>[
    r + s, g, b, 0, 0, //
    r, g + s, b, 0, 0, //
    r, g, b + s, 0, 0, //
    0, 0, 0, 1, 0, //
  ];
}

class AppDock extends StatefulWidget {
  final int index;
  final ValueChanged<int> onTap;

  /// للتوافق: الدوك الجديد مالوش بلور يتقفل وقت السكرول.
  final ValueListenable<bool>? scrolling;

  const AppDock({
    super.key,
    required this.index,
    required this.onTap,
    this.scrolling,
  });

  @override
  State<AppDock> createState() => _AppDockState();
}

class _AppDockState extends State<AppDock> with SingleTickerProviderStateMixin {
  static const List<SfTab> _kinds = [
    SfTab.home,
    SfTab.chart,
    SfTab.doc,
    SfTab.gear,
  ];
  static const List<String> _keys = [
    'nav_home',
    'nav_reports',
    'nav_log',
    'nav_settings',
  ];

  /// موضع الكبسولة كرقم عشري من 0 لـ 3.
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );

  double _animFrom = 0;
  double _animTo = 0;

  List<double> _lefts = const [0, 0, 0, 0];
  List<double> _widths = const [0, 0, 0, 0];

  int _hover = 0;
  bool _dragging = false;
  double _downX = 0;
  Timer? _hold;

  @override
  void initState() {
    super.initState();
    _animFrom = _animTo = widget.index.toDouble();
    _hover = widget.index;
    _pos.addListener(_tick);
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(AppDock old) {
    super.didUpdateWidget(old);
    if (widget.index != old.index && !_dragging) {
      _go(widget.index.toDouble());
    }
  }

  @override
  void dispose() {
    _hold?.cancel();
    _pos.removeListener(_tick);
    _pos.dispose();
    super.dispose();
  }

  /// أنيميشن واحد للكبسولة وعرض التاب مع بعض.
  void _go(double target) {
    _animFrom = _pos.value;
    _animTo = target;
    _hover = target.round();
    if (noAnim) {
      _pos.value = target;
      setState(() {});
      return;
    }
    _pos.animateTo(target, duration: _kMove, curve: _kCurve);
    setState(() {});
  }

  double _localX(BuildContext ctx, Offset global) {
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null) return 0;
    return box.globalToLocal(global).dx;
  }

  int _slotAt(double dx) {
    var best = 0;
    var bestD = double.infinity;
    for (var i = 0; i < 4; i++) {
      final l = _lefts[i];
      final r = l + _widths[i];
      if (dx >= l && dx <= r) return i;
      final d = dx < l ? l - dx : dx - r;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return best;
  }

  void _follow(double dx) {
    final i = _slotAt(dx);
    if (i != _hover) {
      HapticFeedback.selectionClick();
      _go(i.toDouble());
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    final dark = p.brightness == Brightness.dark;
    final accent = a.acc[0];

    final labels = [for (final k in _keys) t(k)];
    final labelStyle = TextStyle(
      fontSize: Fs.sub,
      height: 1.0,
      fontWeight: FontWeight.w600,
      color: Colors.white,
    );

    final pos = _pos.value.clamp(0.0, 3.0);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_kSide, 0, _kSide, 0),
        child: LayoutBuilder(builder: (context, box) {
          final barW = box.maxWidth;
          final contentW = barW - _kPad * 2;
          // مجموع الأوزان ثابت (4 + 0.85) فالبار عرضه ما بيتغيّرش.
          final unit = contentW / (4 + (_kSelFlex - 1));

          final widths = List<double>.filled(4, unit);
          for (var i = 0; i < 4; i++) {
            final e = (1 - (i - pos).abs()).clamp(0.0, 1.0).toDouble();
            widths[i] = unit * (1 + (_kSelFlex - 1) * e);
          }
          // RTL: التاب 0 على اليمين. LTR: على الشمال (نفس ترتيب آبل).
          final rtl = Directionality.of(context) == TextDirection.rtl;
          final lefts = List<double>.filled(4, 0);
          var acc = _kPad;
          for (var i = 0; i < 4; i++) {
            lefts[i] = rtl ? barW - acc - widths[i] : acc;
            acc += widths[i];
          }
          _lefts = lefts;
          _widths = widths;

          final i0 = pos.floor().clamp(0, 3);
          final i1 = (i0 + 1).clamp(0, 3);
          final f = (pos - i0).clamp(0.0, 1.0).toDouble();
          final capLeft = lefts[i0] + (lefts[i1] - lefts[i0]) * f;
          // عرض الكبسولة ثابت = عرض التاب النشط. عمره ما بيصغر في نص الحركة.
          final capW = unit * _kSelFlex;

          final fromI = _animFrom.round().clamp(0, 3);
          final toI = _animTo.round().clamp(0, 3);
          final span = _animTo - _animFrom;
          final u = span.abs() < 1e-6
              ? 1.0
              : ((pos - _animFrom) / span).clamp(0.0, 1.0).toDouble();
          final same = fromI == toI;
          final showFrom = same || u < .5;
          final labelI = showFrom ? fromI : toI;
          final labelA = same
              ? 1.0
              : (u < .5
                      ? (1 - u / .35).clamp(0.0, 1.0)
                      : ((u - .65) / .35).clamp(0.0, 1.0))
                  .toDouble();

          final surface =
              dark ? const Color(0xEB2C2C2E) : const Color(0xDBFFFFFF);
          final rim =
              dark ? const Color(0x33FFFFFF) : const Color(0xE6FFFFFF);
          final idle = p.mut;

          final bar = Container(
            key: const ValueKey('dock-bar'),
            width: barW,
            height: _kBarH,
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(Rd.pill),
              border: Border.all(color: rim, width: .5),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 32,
                    offset: Offset(0, 12)),
                BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 6,
                    offset: Offset(0, 2)),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < 4; i++)
                  Positioned(
                    left: lefts[i] + widths[i] / 2 - _kIcon / 2,
                    top: _kPad + (_kCapH - _kIcon) / 2,
                    width: _kIcon,
                    height: _kIcon,
                    child: Semantics(
                      button: true,
                      excludeSemantics: true,
                      selected: i == widget.index,
                      label: labels[i],
                      child: Transform.scale(
                        scale: (1 - (i - pos).abs()).clamp(0.0, 1.0).toDouble() *
                                .05 +
                            1,
                        child: SfTabIcon(_kinds[i], size: _kIcon, color: idle),
                      ),
                    ),
                  ),
                // الكبسولة.
                Positioned(
                  left: capLeft,
                  top: _kPad,
                  width: capW,
                  height: _kCapH,
                  child: Container(
                    key: const ValueKey('dock-capsule'),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(Rd.pill),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x59007AFF),
                            blurRadius: 14,
                            offset: Offset(0, 4)),
                      ],
                    ),
                  ),
                ),
                // أيقونة + اسم المختار جوه الكبسولة.
                Positioned(
                  left: capLeft,
                  top: _kPad,
                  width: capW,
                  height: _kCapH,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: ClipRRect(
                      borderRadius: BorderRadius.circular(Rd.pill),
                      child: OverflowBox(
                        minWidth: 0,
                        maxWidth: double.infinity,
                        alignment: Alignment.center,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Transform.scale(
                            scale: 1.05,
                            child: SfTabIcon(_kinds[labelI],
                                size: _kIcon, color: Colors.white),
                          ),
                          const SizedBox(width: Sp.x6),
                          Opacity(
                            opacity: labelA,
                            child: Text(
                              key: const ValueKey('dock-label'),
                              labels[labelI],
                              maxLines: 1,
                              softWrap: false,
                              style: labelStyle,
                            ),
                          ),
                        ]),
                      ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );

          final insetB = MediaQuery.paddingOf(context).bottom;
          final kbUp = MediaQuery.viewInsetsOf(context).bottom > 0;
          final bottomPad =
              kbUp ? 8.0 : (insetB > 0 ? 8.0 : 24.0);

          return Padding(
            padding: EdgeInsets.only(bottom: bottomPad),
            child: Builder(builder: (ctx) => Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                _downX = _localX(ctx, e.position);
                _hold?.cancel();
                _hold = Timer(_kHold, () {
                  _dragging = true;
                  HapticFeedback.mediumImpact();
                  _follow(_downX);
                });
              },
              onPointerMove: (e) {
                if (_dragging) _follow(_localX(ctx, e.position));
              },
              onPointerUp: (e) {
                _hold?.cancel();
                if (_dragging) {
                  _dragging = false;
                  final i = _hover;
                  if (i != widget.index) widget.onTap(i);
                  _go(i.toDouble());
                  return;
                }
                final i = _slotAt(_localX(ctx, e.position));
                if (i != widget.index) {
                  HapticFeedback.lightImpact();
                  widget.onTap(i);
                }
                _go(i.toDouble());
              },
              onPointerCancel: (e) {
                _hold?.cancel();
                if (!_dragging) return;
                _dragging = false;
                final i = _hover;
                if (i != widget.index) widget.onTap(i);
                _go(i.toDouble());
              },
              child: bar,
            )),
          );
        }),
      ),
    );
  }
}
