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
//
// (563) رجع من الملف القديم: عدسة ٢١٩ (LiquidGlassLens) على الشريط الحالي —
// الانكسار بس. لسه مشيلين: تمطيط الكبسولة السائل، دايرة الـ+ بره الشريط،
// وشادر الموجة.

import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../core/theme/app_scope.dart';
import '../core/models/models.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/theme/app_icons.dart' show AppIcon;
import '../core/theme/sic_data.dart'
    show kNavHomeFilled, kNavLogFilled, kNavReportFilled, kNavGearFilled;

// (531) مينا اختار ٨٢ على الشيت الكبير: «دي أحسنهم». ٨٢px @3x =
// ٢٧٫٣٣pt — الحجم اللي هو عايزه، مش الـ٣٠٫٨٪ بتاعت المرجع.
// للمرجع بالظبط: ارتفاع/عرض ٠٫١٦٠ (٥٨ على عرضنا ٣٦١)، الكبسولة ٨٢٫٤٪ من
// الشريط (٤٨)، والأيقونة ٣٠٫٨٪ من ارتفاع الشريط (١٨).
const double _kBarH = 58;
const double _kSide = 16;
// حشو رأسي ٥ (الكبسولة ٤٨ = ٨٢٫٨٪ من الشريط، المرجع ٨٢٫٤٪) وحشو أفقي ٦
// (١٠٫٣٪، المرجع ١٠٫٧٪) — المرجع مش زي بعضه في الاتجاهين.
// (488) بادينج متساوي على الأربع جهات: ٨. بكبسولة ٦ كان ركن الكبسولة
// بيطلع برّه قوس الشريط عند الركن، فكانت بتبان كأنها سايبة الشريط.
const double _kPad = 8;
const double _kPadH = 8;
const double _kCapH = _kBarH - _kPad * 2;
const double _kIcon = 82 / 3;

/// وزن التاب النشط من وزن التاب العادي.
const double _kSelFlex = 1.85;

/// (531) مينا اختار التابات المتساوية: الكبسولة هي اللي بتاخد عرض الاسم،
/// والأيقونات ما بتتحركش. توسيع التاب المختار ١.٨٥× بقى خلف فلاج
/// --dart-define=SELWIDE=true للمقارنة بس.
const bool _kSelWide = bool.fromEnvironment('SELWIDE');

/// مدة ومنحنى الحركة — واحد للكبسولة وعرض التاب مع بعض.
// (531) حركة الكبسولة سبرينج حقيقي زي أبل: ω = 2π/0.4، ζ = 0.85.
// m = 1 و k = ω² = 246.74، والتخميد ٠.٨٥.
// (546) قرار مينا 24 ديسمبر: التنقّل ٤٢٠ ← ٣٠٠ بصلابة أعلى.
// ω = 2π/0.3، ζ = 0.85 زي ما هي — أسرع من غير ما يبقى مرتد.
const double _kOmega = 2 * 3.141592653589793 / 0.3;
const double _kStiff = _kOmega * _kOmega;
const double _kZeta = 0.85;
// الرفعة عند اللمس: ١.١٣٥× ارتفاع الكبسولة، بتطلع فوق حد الشريط.
const double _kPressLift = 0.135;
const Duration _kPressIn = Duration(milliseconds: 120);
// (546) قرار مينا 24 ديسمبر: رجوع الرفعة ٤٠٠ ← ٢٦٠.
const Duration _kPressOut = Duration(milliseconds: 260);

/// ضغط مطوّل قبل ما الكبسولة تبدأ تمشي مع الصباع.

/// (339/487) مساحة الدوك تحت أي شاشة.
double dockClearance(double inset) {
  final bottomPad = inset > 0 ? 8.0 : 24.0;
  return inset + bottomPad + _kBarH + 10 + 16;
}

/// (530) سحب الصباع بين التابات متفعّل.
bool get dockDragEnabled => true;

/// (533) حرف الشريط من تحت الشاشة: الحشو + ارتفاع الشريط (+ الكيبورد لما
/// تطلع، لأن الشل بيرفع الشريط بنفس المسافة). التلاشي اللي فوق الشريط
/// بيتحسب من الرقم ده عشان يفضل ملزوق في حرفه بالظبط.
double dockBarTop(BuildContext c) {
  final insetB = MediaQuery.paddingOf(c).bottom;
  final kb = MediaQuery.viewInsetsOf(c).bottom;
  final bottomPad = kb > 0 ? 8.0 : (insetB > 0 ? 8.0 : 24.0);
  // Sp.x20: الحشو اللي تحت الشريط جوه SafeArea (شفنا الحرف بالمسطرة عند
  // ٧٦٦ = ٨٦ من تحت الشاشة = ٢٠ + ٨ + ٥٨).
  return Sp.x20 + bottomPad + _kBarH + (kb > 0 ? kb : 0);
}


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

/// (531) زجاج ٢١٩: تعبئة ٩٢٪ + لمعة radial من فوق + تدرّج + حرف ١px،
/// والبلور تحتها لما البلور مفتوح. نفس أرقام ٢١٩ بالحرف.
class _GlassBar extends StatelessWidget {
  final double radius;
  final Perf perf;
  final bool dark;
  final Pal pal;
  final bool blurOn;
  final double blurScale;
  const _GlassBar({
    required this.radius,
    required this.perf,
    required this.dark,
    required this.pal,
    required this.blurOn,
    required this.blurScale,
  });

  @override
  Widget build(BuildContext context) {
    final base = switch (perf) {
      // (533) مينا: الشريط كان بيقرا كبسولة بيضاء مسطحة «مش زجاج بيكسر
      // اللي وراه». السبب في الأداء المنخفض: تعبئة مصمتة تمامًا ومن غير
      // بلور، فأي حاجة وراه بتختفي. دلوقتي ٦٦٪ شفافة برضه (من غير بلور)
      // — المحتوى بيبان من وراها، مش بيتقطع على حرفها.
      Perf.low => dark
          ? const Color(0xFF1C1C1F).withValues(alpha: .66)
          : Colors.white.withValues(alpha: .66),
      // (531) ٥٥٪ بدل ٩٢٪: البلور لازم يبان من ورا الشريط، و٩٢٪ كانت
      // بتخلي الزجاج والصلب شكلهم واحد — وده اللي مينا لاحظه.
      _ => dark
          ? const Color(0xFF1C1C1F).withValues(alpha: .40)
          : Colors.white.withValues(alpha: .40),
    };
    final rim = dark
        ? Colors.white.withValues(alpha: perf == Perf.low ? .16 : .30)
        : Colors.white.withValues(alpha: perf == Perf.low ? .60 : .95);

    final content = DecoratedBox(
      decoration: BoxDecoration(color: base),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (perf != Perf.low)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1.25),
                  radius: 1.15,
                  colors: [
                    Colors.white.withValues(alpha: dark ? .14 : .34),
                    Colors.white.withValues(alpha: 0),
                  ],
                  stops: const [0, 1],
                ),
              ),
            ),
          if (perf != Perf.low)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: dark ? .06 : .10),
                    Colors.white.withValues(alpha: 0),
                  ],
                  stops: const [0, .75],
                ),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: rim, width: 1),
            ),
          ),
          // (562) الظل الداخلي: القرار (٢٤ ديسمبر) كان أربع حاجات —
          // تعبئة شفافة + حرف + لمعة + ظل داخلي، من غير انكسار. التلاتة
          // الأولى كانوا موجودين، وده الرابع. تدرّج واحد بيلزق في الحرف
          // السفلي ويدّي الشريط سماكة، من غير أي فلتر أو saveLayer.
          DecoratedBox(
            key: const ValueKey('dock-inner-shadow'),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0),
                  Colors.black.withValues(alpha: dark ? .20 : .07),
                ],
                stops: const [.62, 1],
              ),
            ),
          ),
          if (perf != Perf.low)
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 1.5,
                margin: EdgeInsets.symmetric(horizontal: radius),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0),
                      Colors.white.withValues(alpha: dark ? .45 : .95),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    if (!blurOn) return content;
    return BackdropFilter(
      // (535) sigma ٧ → ٣٫٥: تكلفة البلور بتزيد مع مربع نصف القطر تقريبًا،
      // فالنص هنا بيربّع التكلفة لربعها تقريبًا. الفرق بالعين على شريط
      // ٥٨pt شبه مش باين — الزجاج لسه بيكسر اللي وراه.
      filter: ImageFilter.blur(
          sigmaX: 3.5 * blurScale * glassSigma,
          sigmaY: 3.5 * blurScale * glassSigma),
      child: content,
    );
  }
}

// (564) أرقام عدسة الشريط — مكان واحد، تتعدّل من غير ما نلمس الجسم.
// blur 0.4 = بلور خفيف جدًا: كفاية إن الشريط يقرا زجاج مش شفاف، ومش كفاية
// يضبّب اللي تحته (كان ٢.٠ في ٥٦٣ فبقى يقرا بلور). الباند ٣٠ = الحرف العريض
// اللي بيحنـي اللي تحت، والباقي بيسيب النص زي ما هو. index 1.2 = انحناء باين
// من غير ما يشدّ ألوان اللي ورا الشريط.
const double _kLensBlur = 0.4;
const double _kLensBand = 30;
const double _kLensIndex = 1.2;

/// (563) بوابة عدسة الدوك — نفس شروط ٢١٩ بالحرف: مفتاح الزجاج + التمويه +
/// الشادر اتحمّل فعلًا + الجهاز بيدعم شادر الفلتر + مش أداء منخفض. مقفولة =
/// زجاج ٥٦٢ زي ما هو (fallback، مش رمي).
@visibleForTesting
bool dockLensOn({
  required bool glass,
  required bool blur,
  required bool shaderLoaded,
  required bool filterOk,
  required Perf perf,
}) =>
    glass && blur && shaderLoaded && filterOk && perf != Perf.low;

/// (563) عدسة ٢١٩ على الشريط الحالي: شادر انكسار بيقرا اللي ورا الشريط ويحنيه
/// في باند عند الحرف، فالمحتوى اللي بيسكرول تحته بيتكسر. الصبغة ٨٪ وسبيكولار
/// وجلو زي ٢١٩، والفصل اللوني صفر (هو اللي كان بيعمل اللطخات الحمرا والزرقا).
///
/// (564) الأرقام اللي بتتحكم في قوة الانكسار بقت ثوابت فوق الملف:
/// `_kLensBlur` و`_kLensBand` و`_kLensIndex`. التمويه نزل من ٢.٠ لـ٠.٤ لأن
/// الضباب كان بيغطي معظم الشريط فالشكل بيقرا بلور مش عدسة (وطلب مينا: نسبة
/// صغيرة جدًا مش صفر عشان ما يبانش شفاف)، والباند اتوسّع من ١٨ لـ٣٠ عشان الحرف
/// هو اللي يبان بيتكسّر.
///
/// والحرف الواضح فوق الشادر: شادر الزجاج بياخد لون اللي وراه فبيختفي على خلفية
/// فاتحة أو غامقة، فخط ١px هو اللي بيعرّف حدود الشريط (أبيض ٢٢٪ في الداكن،
/// أسود ٧٪ في الفاتح) + لمعة رفيعة فوق زي شريط آيفون.
///
/// اللي مش هنا (طلب مينا): مفيش تمطيط سائل للكبسولة، مفيش دايرة +، مفيش شادر
/// موجة. الكبسولة والأيقونات والحركة بتاعة ٥٦٢ زي ما هي.
class DockLens extends StatelessWidget {
  final double radius;
  final bool dark;
  const DockLens({super.key, required this.radius, required this.dark});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        LiquidGlassLens(
          key: const ValueKey('dock-lens'),
          style: LiquidGlassStyle(
            shape: LiquidGlassShape.roundedRectangle(cornerRadius: radius),
            refractionIndex: _kLensIndex,
            refractionWidth: _kLensBand,
            blur: _kLensBlur,
            saturation: 1.12,
            dispersion: 0,
            color: dark ? const Color(0x140C0C10) : const Color(0x14FFFFFF),
            specular: const LiquidGlassLight.specular(
              thickness: 2.0,
              sharpness: 0.55,
              angle: 39,
              spread: 0.95,
              intensity: 1.6,
            ),
            glow: const LiquidGlassLight.glow(
              thickness: 12,
              angle: 90,
              spread: 0.55,
              intensity: 0.6,
            ),
          ),
        ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: dark
                    ? Colors.white.withValues(alpha: .22)
                    : Colors.black.withValues(alpha: .07),
                width: 1,
              ),
            ),
          ),
        ),
        IgnorePointer(
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: 1.2,
              margin: EdgeInsets.symmetric(horizontal: radius),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0),
                    Colors.white.withValues(alpha: dark ? .38 : .92),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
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

class _AppDockState extends State<AppDock> with TickerProviderStateMixin {
  /// (531) أيقونات 529ak زي ما هي — مستنية أيقونات مينا الجديدة.
  // (531) أيقونات مينا الأربعة: مسارات مقفولة مرسومة على شبكة ٢٤، وبتترسم
  // بـAppIcon.raw(filled) عشان تفضل لون واحد صلب في اللايت والدارك.
  Widget _dockIcon(int i, bool on, Color c) => AppIcon.raw(
        _art[i],
        size: _kIcon,
        color: c,
        filled: true,
      );

  static const List<String> _art = [
    kNavHomeFilled,
    kNavReportFilled,
    kNavLogFilled,
    kNavGearFilled,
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

  double _animTo = 0;

  List<double> _lefts = const [0, 0, 0, 0];
  List<double> _widths = const [0, 0, 0, 0];

  double _downX = 0;

  /// سبرينج الحركة الحالي — بنقرا منه السرعة عشان الكبسولة تتمدد.
  Simulation? _sim;
  int? _pressI;
  late final AnimationController _press = AnimationController(
      vsync: this, duration: _kPressIn, reverseDuration: _kPressOut);

  /// سرعة الكبسولة دلوقتي بوحدات التاب/ثانية.
  double get _vel {
    final s = _sim;
    final d = _pos.lastElapsedDuration;
    if (s == null || d == null || !_pos.isAnimating) return 0;
    return s.dx(d.inMicroseconds / 1e6);
  }

  @override
  void initState() {
    super.initState();
    _animTo = widget.index.toDouble();
    _pos.addListener(_tick);
    _press.addListener(_tick);
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(AppDock old) {
    super.didUpdateWidget(old);
    if (widget.index != old.index) {
      _go(widget.index.toDouble());
    }
  }

  @override
  void dispose() {
    _pos.removeListener(_tick);
    _press.removeListener(_tick);
    _press.dispose();
    _pos.dispose();
    super.dispose();
  }

  /// أنيميشن واحد للكبسولة وعرض التاب مع بعض.
  void _go(double target) {
    _animTo = target;
    if (noAnim) {
      _pos.value = target;
      setState(() {});
      return;
    }
    final from = _pos.value;
    final v0 = _vel;
    _sim = SpringSimulation(
      SpringDescription.withDampingRatio(
          mass: 1, stiffness: _kStiff, ratio: _kZeta),
      from,
      target,
      v0,
    );
    _pos.animateWith(_sim!);
    setState(() {});
  }

  /// (546) رجوع الرفعة على ٢٦٠ms بقرار مينا، والمحتوى يفضل مصغّر لحد ما تخلص.
  void _release() {
    if (_pressI == null) return;
    _press.reverse().whenComplete(() {
      if (mounted) setState(() => _pressI = null);
    });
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

    // (487ج) الدوك بيقف ٢٠pt فوق حرف الشاشة بدل ما يسيب ٣٤pt فراغ
    // (منطقة الـhome indicator) اللي كانت بتقرا شاشة ناقصة.
    // (533) المنطقة اللي تحت الشريط (٢٠ + حشو) كانت بتبيّن المحتوى اللي
    // بيسكرول ورا الدوك، فالصف اللي بيعدّي من تحت كان بيتقطع على حرفه
    // السفلي بنفس شكل القطع اللي فوق. بلوك بلون الصفحة بيتحط تحت الشريط
    // بالظبط (قبل ما الشريط نفسه يترسم، فظله بيفضل باين) والمحتوى بيمر
    // من وراه من غير ما يبان.
    final insetB = MediaQuery.paddingOf(context).bottom;
    final kbUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    final bottomPad = kbUp ? 8.0 : (insetB > 0 ? 8.0 : 24.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -_kSide,
          right: -_kSide,
          bottom: 0,
          height: Sp.x20 + bottomPad,
          child: IgnorePointer(child: ColoredBox(color: p.page)),
        ),
        SafeArea(
      top: false,
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_kSide, 0, _kSide, Sp.x20),
        child: LayoutBuilder(builder: (context, box) {
          final barW = box.maxWidth;
          final contentW = barW - _kPadH * 2;
          // مجموع الأوزان ثابت (4 + 0.85) فالبار عرضه ما بيتغيّرش.
          final flex = _kSelWide ? _kSelFlex : 1.0;
          final unit = contentW / (4 + (flex - 1));

          final widths = List<double>.filled(4, unit);
          for (var i = 0; i < 4; i++) {
            final e = (1 - (i - pos).abs()).clamp(0.0, 1.0).toDouble();
            widths[i] = unit * (1 + (flex - 1) * e);
          }
          // RTL: التاب 0 على اليمين. LTR: على الشمال (نفس ترتيب آبل).
          final rtl = Directionality.of(context) == TextDirection.rtl;
          final lefts = List<double>.filled(4, 0);
          var acc = _kPadH;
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
          // عرض الكبسولة = عرض التاب النشط، بيتمدد في اتجاه الحركة مع السرعة.
          final pa = _press.value;
          final stretch = (_vel.abs() * 0.014).clamp(0.0, 0.30).toDouble();
          final capBase = _kSelWide
              ? unit * _kSelFlex
              : (_kIcon + Sp.x6 + 41 + 18).clamp(0.0, unit).toDouble();
          final capW = capBase * (1 + stretch);
          // الرفعة: الارتفاع ×١.١٣٥ وبتطلع فوق حد الشريط شوية.
          final capH = _kCapH * (1 + _kPressLift * pa);
          final capTop = _kPad - (capH - _kCapH) - 2.5 * pa;
          final capLeftS = capLeft - (capW - capBase) / 2;

          final toI = _animTo.round().clamp(0, 3);
          // (531) الكبسولة بتشيل أيقونة واسم واحد بس في أي لحظة — بتاع
          // الوجهة، بيتغيّر فوراً أول ما الحركة تبدأ. مفيش fade ولا blank.
          final labelI = toI;

          // (531) البلور مفتوح → شريط زجاج ٢١٩. مقفول → السطح الصلب ٨٦٪
          // بتاع 529ak، ومن غير أي فلتر ولا شادر خالص.
          // (533) الزجاج مش مربوط بمفتاح البلور: لو البلور مقفول، الشريط
          // بيفضل زجاج شفاف من غير تمويه — أحسن من إنه يرجع سطح مصمت
          // يقطع اللي وراه.
          final glassOn = liquidGlass;
          // (541) glassSigma = 1 كامل، 8/14 أخف، 0 بدون — صفر معناها مفيش
          // فلتر خالص، مش sigma صفر (الطبقة الفاضية بتتكلف برضه).
          final blurOn =
              glassOn && blurScale > 0 && glassSigma > 0 && a.perf != Perf.low;
          // (563) عدسة ٢١٩: بتشتغل مكان مادة ٥٦٢ بالظبط. مقفولة (تمويه مقفول،
          // أو مفتاح الزجاج مقفول، أو الشادر ما اتحمّلش، أو الجهاز مش بيدعم
          // شادر الفلتر) = مادة ٥٦٢ زي ما هي، من غير رمي.
          final lensOn = dockLensOn(
            glass: glassOn,
            blur: blurOn,
            shaderLoaded: glassShaderOk,
            filterOk: ImageFilter.isShaderFilterSupported,
            perf: a.perf,
          );
          final surface =
              dark ? const Color(0xEB2C2C2E) : const Color(0xDBFFFFFF);
          final rim =
              dark ? const Color(0x33FFFFFF) : const Color(0xE6FFFFFF);
          // (531) مينا: الأيقونات الرمادية بتبان باهتة في الدارك. الدوك بقى
          // ٧٥٪ أبيض في الدارك بدل ٦٠٪، عشان الأيقونات تفضل صلبة وواضحة.
          final idle = dark ? const Color(0xBFEBEBF5) : p.mut;

          final bar = Container(
            key: const ValueKey('dock-bar'),
            width: barW,
            height: _kBarH,
            decoration: BoxDecoration(
              // (488) حواف الشريط ٢٤ مش كبسولة: الكبسولة كانت بتخلي قوس
              // الشريط يعدّي من جوه الكبسولة النشطة عند الركن.
              borderRadius: BorderRadius.circular(Rd.xxl),
              // (535) ظل واحد بدل اتنين: طبقة blur تانية على شريط بيتحرك
              // كل فريم مش بتفرق بالعين، والـsaveLayer بتاعتها بتتحسب مع
              // كل فريم. الظلين اتجمّعوا في واحد (0x1A + 0x0A ≈ 0x20).
              boxShadow: const [
                BoxShadow(
                    color: Color(0x20000000),
                    blurRadius: 20,
                    offset: Offset.zero),
              ],
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(Rd.xxl),
                    child: glassOn
                        ? (lensOn
                            ? DockLens(radius: Rd.xxl, dark: dark)
                            : _GlassBar(
                                radius: Rd.xxl,
                                perf: a.perf,
                                dark: dark,
                                pal: p,
                                blurOn: blurOn,
                                blurScale: blurScale,
                              ))
                        : ColoredBox(color: surface),
                  ),
                ),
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
                        scale: (1 - 0.1 * (_pressI == i ? pa : 0)).toDouble(),
                        child: _dockIcon(i, false, idle),
                      ),
                    ),
                  ),
                // الكبسولة.
                Positioned(
                  left: capLeftS,
                  top: capTop,
                  width: capW,
                  height: capH,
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
                  left: capLeftS,
                  top: capTop,
                  width: capW,
                  height: capH,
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
                            scale: (1 - 0.1 * (_pressI == labelI ? pa : 0))
                                .toDouble(),
                            child: _dockIcon(labelI, true, Colors.white),
                          ),
                          const SizedBox(width: Sp.x6),
                          Text(
                            key: const ValueKey('dock-label'),
                            labels[labelI],
                            maxLines: 1,
                            softWrap: false,
                            style: labelStyle,
                          ),
                        ]),
                      ),
                      ),
                    ),
                  ),
                ),
                // (531) حافة شعرة للسطح الصلب بس — الزجاج بيرسم حرفه بنفسه.
                if (!glassOn)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(Rd.pill),
                          border: Border.all(color: rim, width: .5),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );

          return Padding(
            padding: EdgeInsets.only(bottom: bottomPad),
            child: Builder(builder: (ctx) => Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                _downX = _localX(ctx, e.position);
                final s0 = _slotAt(_downX);
                _pressI = s0;
                _press.forward();
                HapticFeedback.lightImpact();
                // (531) زي أبل: الكبسولة بتروح للتاب اللي تحت الصباع من
                // أول لمسة، والرفعة بتحصل هناك، والتفعيل بس عند السيب.
                _go(s0.toDouble());
              },
              onPointerMove: (e) {
                // (531) الكبسولة ثابتة على التاب اللي اتلمس. السحب مش
                // بيحرّكها؛ لو الصباع ساب بره التاب بترجع للمختار.
              },
              onPointerUp: (e) {
                final s2 = _slotAt(_localX(ctx, e.position));
                final landed = s2 == _pressI;
                _release();
                if (landed) {
                  if (s2 != widget.index) {
                    HapticFeedback.lightImpact();
                    widget.onTap(s2);
                  }
                  _go(s2.toDouble());
                } else {
                  // سيبت بره التاب اللي دوست عليه: الكبسولة ترجع للتاب
                  // المختار فعلاً، والصفحة ما بتتغيّرش.
                  _go(widget.index.toDouble());
                }
              },
              onPointerCancel: (e) {
                _release();
                _go(widget.index.toDouble());
              },
              // (543) الشريط ثابت فوق محتوى بيتحرك: حدود بتخليه طبقة
              // متخزّنة (زجاج + ظل + كبسولة) بدل ما يترسم كل فريم سكرول.
              // نفس البكسلات بالحرف.
              child: RepaintBoundary(child: bar),
            )),
          );
        }),
      ),
    ),
      ],
    );
  }
}
