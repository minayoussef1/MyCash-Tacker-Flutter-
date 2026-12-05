// الدوك نسخة v6.3 — من غير BackdropFilter خالص (تعبئة شبه معتمة تستر اللي تحت الشريط):
//  - فقاعة الاختيار ودايرة + بقوا من غير BackdropFilter (كانوا snapshot كامل
//    للباكدروب كل فريم، والبلور مش باين أصلاً تحت تعبئة شبه معتمة).
//  - الشريط من غير BackdropFilter خالص: تعبئة شبه معتمة (.92) تستر اللي تحتها
//    من غير أي blur في runtime (صفر تكلفة وقت السكرول).
//  - الشادر (shaders/dock_wave.frag) لسه موجود في الريبو لكن مش مستخدم هنا.
//
// الدوك نسخة v6 — مطابق لنسخة الـ HTML اللي في index.html:
//  - شريط زجاج واحد: blur + saturate + brightness، حرف رفيع، لمعة فوق، ظل تحته.
//  - أيقونات الـ HTML نفسها: مسارات SVG بتاعة الرئيسية والإعدادات، وأقنعة
//    nav_rep / nav_log اللي هي نفسها في الأصول بالظبط.
//  - فقاعة اختيار كبسولة (تاب + 18 عرض، + 14 ارتفاع، بحد أقصى 92×72) بتنزلق
//    .6s cubic-bezier(.34,1.4,.5,1) وبتتمطط زي نقطة مية لما تقف (keyframes liquid).
//  - زرار + دايرة لوحده بره الشريط (شمال في العربي، يمين في الإنجليزي).
//  - سحب الصباع بين التابات متشال في النسخة دي (البصمة بتجيب جينك)؛ الضغط بس.
// اللي مش ممكن في فلاتر: فلتر #dockLens (feTurbulence + feDisplacementMap).
// بندعمه اختياريًا بشادر شظية (shaders/dock_wave.frag) لو المشروع ضافه في
// pubspec؛ ولو مش موجود بيرجع للبلور والتشبّع عادي.
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../core/theme/display_prefs.dart';

import '../core/models/models.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/sic_data.dart';

/// منحنى حركة الفقاعة زي الـ CSS: cubic-bezier(.34, 1.4, .5, 1)
const Cubic _moveCurve = Cubic(0.34, 1.4, 0.5, 1);

/// أيقونة الزرار + زي الـ SVG في الـ HTML (stroke-width 2.4)
const String _kPlusPath = r'<path d="M12 5v14M5 12h14"/>';

class AppDock extends StatefulWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onFab;
  /// true وقت السكرول: بنطفي بلور الشريط لحد ما السحب يخلص
  final ValueListenable<bool>? scrolling;
  const AppDock({
    super.key,
    required this.index,
    required this.onTap,
    required this.onFab,
    this.scrolling,
  });

  @override
  State<AppDock> createState() => _AppDockState();
}

class _AppDockState extends State<AppDock> with SingleTickerProviderStateMixin {
  /// مقاسات من الـ CSS: شريط 68 (27 أيقونة + 3 فراغ + 13 نص + حشو)، ركن 30.
  static const double _barH = 68;
  static const double _radius = 30;
  static const double _fabD = 58;
  static const double _gap = 10;

  /// أنيميشن التمطط (0.7s) — بيشتغل عند الوقوف على تاب
  late final AnimationController _liquid = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void dispose() {
    _liquid.dispose();
    super.dispose();
  }

  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  /// الشريط بقى 4 تابات بس (الـ + بره)، فترتيبهم بيتعكس في العربي.
  int _vis(int tab) => _rtl ? 3 - tab : tab;

  void _select(int i) {
    if (i == widget.index) {
      _pop();
      // ضغطة على التاب المفتوح أصلًا بتوصل للشل عشان يلفّ الشاشة لفوق (175)
      widget.onTap(i);
      return;
    }
    HapticFeedback.selectionClick();
    _pop();
    widget.onTap(i);
  }

  void _pop() {
    if (!mounted || noAnim) return;
    _liquid.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    final perf = a.perf;
    final dark = p.brightness == Brightness.dark;
    const keys = ['nav_home', 'nav_reports', 'nav_log', 'nav_settings'];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        child: SizedBox(
          height: _barH + 10,
          child: LayoutBuilder(
            builder: (context, box) {
              final barW = box.maxWidth - _fabD - _gap;
              final slotW = barW / 4;
              final bw = math.min(slotW + 6, 92.0);
              final bh = math.min(_barH - 8, 72.0);
              final cx = slotW * (_vis(widget.index) + 0.5);
              // بنحشر الفقاعة جوه الشريط 2px عشان ما تطلعش بره الحرف المدوّر
              final left = math.max(2.0, math.min(barW - bw - 2, cx - bw / 2));

              // (189) بلور حقيقي تحت الشريط لما يكون مسموح (مش أداء منخفض و
              // التمويه مش مقفول) ومش في نص سكرول: المحتوى اللي وراه بيبقى
              // مموّه ناعم بدل ما يبان شارب من تحت تعبئة شفافة (الشبح اللي كان
              // بيبان كأنه خط/كتابة غريبة فوق الشريط).
              final canBlur = perf != Perf.low && blurScale > 0;
              // (213) زجاج سائل حقيقي: شادر انكسار بيقرا اللي ورا الشريط ويعرضه
              // متموّه ومقوّس على الحرف. بيشتغل على Impeller بس
              // (isShaderFilterSupported)، وبيتقفل من مفتاح «زجاج الدوك» أو
              // لو الأداء منخفض — ووقتها الشريط القديم بالظبط زي ما هو.
              // (215) البوابة بقت على ٣ شروط + شرط رابع: الشادر لازم يكون
              // اتحمّل فعلًا (glassShaderOk). من غير الشرط ده الباكدج بترجع
              // زجاج مثلّج (frost + tint من غير انكسار) وده اللي بيبان كأنه
              // شريط رمادي مموّه — نفس الشكل اللي اتشاف على الجهاز.
              final lensOn = liquidGlass &&
                  perf != Perf.low &&
                  glassShaderOk &&
                  ImageFilter.isShaderFilterSupported;
              final tabs = Row(
                children: [
                  for (var i = 0; i < 4; i++)
                    Expanded(
                      child: _Slot(
                        i: i,
                        label: t(keys[i]),
                        selected: i == widget.index,
                        accent: dark ? Colors.white : a.acc[0],
                        onGlass: lensOn,
                        onTap: () => _select(i),
                      ),
                    ),
                ],
              );

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // 1) الزجاج + الفقاعة + التابات جوه نفس الشريط
                  Positioned(
                    left: _rtl ? _fabD + _gap : 0,
                    top: 0,
                    width: barW,
                    height: _barH,
                    child: _BarShell(
                      radius: _radius,
                      perf: perf,
                      dark: dark,
                      pal: p,
                      lens: lensOn,
                      glass: lensOn
                          ? _LensBar(radius: _radius, dark: dark)
                          : (widget.scrolling == null
                              ? _GlassBar(
                                  radius: _radius,
                                  perf: perf,
                                  dark: dark,
                                  pal: p,
                                  blurOn: canBlur,
                                )
                              : ValueListenableBuilder<bool>(
                                  valueListenable: widget.scrolling!,
                                  builder: (context, scrolling, _) => _GlassBar(
                                    radius: _radius,
                                    perf: perf,
                                    dark: dark,
                                    pal: p,
                                    blurOn: canBlur && !scrolling,
                                  ),
                                )),
                      bubble: _Bubble(
                        tab: widget.index,
                        left: left,
                        width: bw,
                        height: bh,
                        top: (_barH - bh) / 2,
                        perf: perf,
                        dark: dark,
                        accent: a.acc[0],
                        liquid: _liquid,
                      ),
                      tabs: tabs,
                    ),
                  ),
                  // 2) زرار الإضافة: دايرة لوحدها بره الشريط (شمال في العربي)
                  Positioned(
                    left: _rtl ? 0 : barW + _gap,
                    top: (_barH - _fabD) / 2,
                    width: _fabD,
                    height: _fabD,
                    child: _PlusCircle(
                      onTap: widget.onFab,
                      perf: perf,
                      dark: dark,
                      accent: a.acc[0],
                      accent2: a.acc.length > 1 ? a.acc[1] : a.acc[0],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// هيكل الشريط: ظل → زجاج (blur مرة واحدة) → فقاعة → أيقونات فوقها.
class _BarShell extends StatelessWidget {
  final double radius;
  final Perf perf;
  final bool dark;
  final Pal pal;
  final Widget glass, bubble, tabs;
  /// (213) الزجاج من الشادر: الشادر بيقفل طبقة الـ repaint بنفسه، فمن غير
  /// RepaintBoundary حواليه (كان بيعزل الباكدروب عن الشادر).
  final bool lens;
  const _BarShell({
    required this.radius,
    required this.perf,
    required this.dark,
    required this.pal,
    required this.glass,
    required this.bubble,
    required this.tabs,
    this.lens = false,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? .55 : .12),
                  blurRadius: dark ? 30 : 34,
                  spreadRadius: -8,
                  offset: Offset(0, dark ? 10 : 14),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: lens
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: glass,
                )
              : RepaintBoundary(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(radius),
                    child: glass,
                  ),
                ),
        ),
        // (216) في وضع الزجاج بنقص الفقاعة على حدود الشريط: ظلها (blur 18)
        // كان بيسيح على بره الشريط ويبان كأنه بقعة فوق الزجاج الشفاف.
        Positioned.fill(
          child: lens
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: bubble,
                )
              : bubble,
        ),
        Positioned.fill(child: tabs),
      ],
    );
  }
}

/// الزجاج نفسه: تعبئة (شبه معتمة شوية عشان الصفوف ما تبانش) + لمعة فوق + حرف.
class _GlassBar extends StatelessWidget {
  final double radius;
  final Perf perf;
  final bool dark;
  final Pal pal;
  final bool blurOn;
  const _GlassBar({required this.radius, required this.perf, required this.dark, required this.pal, this.blurOn = false});

  @override
  Widget build(BuildContext context) {
    // التعبئة: مرتفعة عشان صفوف الليست ما تبانش من ورا الشريط
    final base = switch (perf) {
      Perf.low => dark ? const Color(0xFF1C1C1F) : Colors.white,
      _ => dark
          ? const Color(0xFF1C1C1F).withValues(alpha: .92)
          : Colors.white.withValues(alpha: .92),
    };
    final rim = dark
        ? Colors.white.withValues(alpha: perf == Perf.low ? .16 : .30)
        : Colors.white.withValues(alpha: perf == Perf.low ? .60 : .95);

    final content = DecoratedBox(
      decoration: BoxDecoration(color: base),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // لمعة من فوق زي radial-gradient(circle 160px at 50% -40%)
          if (perf != Perf.low)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -1.25),
                  radius: 1.15,
                  colors: [
                    Colors.white.withValues(alpha: dark ? .20 : .70),
                    Colors.white.withValues(alpha: 0),
                  ],
                  stops: const [0, 1],
                ),
              ),
            ),
          // تدرّج خفيف 150deg زي الـ CSS
          if (perf != Perf.low)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: dark ? .10 : .30),
                    Colors.white.withValues(alpha: 0),
                  ],
                  stops: const [0, .75],
                ),
              ),
            ),
          // حرف: 1px + لمعة داخلية على الحرف العلوي
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: rim, width: 1),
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
    // البلور تحت التعبئة: اللي ورا الشريط يتموّه، والتعبئة فوقه تظبط اللون.
    if (!blurOn) return content;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 10 * blurScale, sigmaY: 10 * blurScale),
      child: content,
    );
  }
}

/// (213) الزجاج السائل الحقيقي: عدسة شادر بتحني اللي ورا الشريط على الحرف
/// وتعمل حرف مضيء وظل تلامس. الشكل والحرف والتوهج من الستايل؛ التعبئة
/// والتدرجات القديمة مش موجودة هنا لأن الانكسار هو اللي بيعمل الشغل.
/// من غير child: العدسة بترسم الزجاج بس، والفقاعة والتابات بيتحطوا فوقها في
/// _BarShell زي ما هما.
class _LensBar extends StatelessWidget {
  final double radius;
  final bool dark;
  const _LensBar({required this.radius, required this.dark});

  @override
  Widget build(BuildContext context) {
    // (216) بعد اللي اتشاف على الجهاز: الانكسار كان قوي والباند عريض لدرجة
    // إن ألوان اللي ورا الشريط اتلخبطت في الأطراف (باند أحمر في الآخر،
    // ولطخة زرقا في الحرف التحتاني). التعديل:
    //  - refractionIndex 1.45 -> 1.2: انحناء باين عند الحرف من غير ما يشدّ
    //    الألوان جوه الشريط.
    //  - refractionWidth 34 -> 18: الباند بقى عند الحرف بس، والنص بيسيب
    //    اللي وراه زي ما هو.
    //  - dispersion 3.2 -> 0: الفاصل اللوني (أحمر/أزرق) هو نص اللطخات
    //    الملونة. بيقف خالص، ولو عايزينه يرجع بيبقى 1.5 مش 3.2.
    //  - blur 2.2 -> 2.0، والصبغة 10% -> 8% أبيض (أقل رمادي).
    //  - الحرف المضيء والخط الرفيع زي ما هما (طلب: حرف ثابت وواضح).
    return Stack(
      fit: StackFit.expand,
      children: [
        LiquidGlassLens(
          style: LiquidGlassStyle(
            shape: LiquidGlassShape.roundedRectangle(cornerRadius: radius),
            refractionIndex: 1.2,
            refractionWidth: 18,
            blur: 2.0,
            saturation: 1.12,
            dispersion: 0,
            color: dark ? const Color(0x140C0C10) : const Color(0x14FFFFFF),
            specular: LiquidGlassLight.specular(
              thickness: 2.0,
              sharpness: 0.55,
              angle: 39,
              spread: 0.95,
              intensity: 1.6,
            ),
            glow: LiquidGlassLight.glow(
              thickness: 12,
              angle: 90,
              spread: 0.55,
              intensity: 0.6,
            ),
          ),
        ),
        // حرف واضح فوق الشادر: شادر الزجاج بياخد لون اللي وراه، فبيختفي على
        // خلفية بيضا أو سودا. الخط الرفيع ده هو اللي بيعرّف حدود الشريط في
        // الحالتين (رمادي غامق شوية في الفاتح، أبيض في الداكن) + لمعة رفيعة
        // فوق زي شريط آيفون.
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

/// تاب: أيقونة الـ HTML + الاسم. المختار لونه أكسنت وبيقف شوية أكبر (1.12).
class _Slot extends StatefulWidget {
  final int i;
  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  /// (215) على الزجاج الشفاف لون p.mut بيبان باهت جدًا فوق اللي ورا الشريط،
  /// فبنستخدم نص أغمق شوية للتابات اللي مش مختارة. الشريط القديم زي ما هو.
  final bool onGlass;
  const _Slot({
    required this.i,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.onGlass = false,
  });

  @override
  State<_Slot> createState() => _SlotState();
}

class _SlotState extends State<_Slot> {
  bool _down = false;

  Widget _icon(bool on, Color c) {
    switch (widget.i) {
      case 0:
        return AppIcon.raw(on ? kHomeFilled : kHomeOutline,
            size: 26, color: c, stroke: 1.7, filled: on);
      case 1:
        return PngIcon('nav_rep', size: 26, color: c);
      case 2:
        return PngIcon('nav_log', size: 26, color: c);
      default:
        return AppIcon.raw(on ? kGearFilled : kGearOutline,
            size: 26, color: c, stroke: 1.7, filled: on);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final on = widget.selected;
    final c = on
        ? widget.accent
        : (widget.onGlass ? p.text.withValues(alpha: .82) : p.mut);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down && !noAnim ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: on && !noAnim ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOut,
              child: _icon(on, c),
            ),
            const SizedBox(height: 3),
            Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                height: 1.0,
                fontWeight: FontWeight.w600,
                color: c,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// الفقاعة: كبسولة ورا التاب المختار، بتنزلق .6s back-out وبتتمطط لما تقف.
/// من غير فلتر (v6.2): أبيض واضح في الزجاج، وأكسنت خفيف في الأداء المنخفض
/// زي fallback الـ HTML نفسه.
class _Bubble extends StatelessWidget {
  final int tab;
  final double left, top, width, height;
  /// مش بيغيّر شكل الفقاعة (نفس الشكل في High/Mid/Low) — سايبه للتوافق
  final Perf perf;
  final bool dark;
  final Color accent;
  final AnimationController liquid;
  const _Bubble({
    required this.tab,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.perf,
    required this.dark,
    required this.accent,
    required this.liquid,
  });

  @override
  Widget build(BuildContext context) {
    // نفس شكل الكبسولة في كل مستويات الأداء (البلور اللي كان بيفرق اتشال في
    // v6.2، فالمنخفض بقى يقدر يستخدم نفس التدرّج والحرف واللمعة)
    final Color fillA = dark ? Colors.white.withValues(alpha: .16) : Colors.white.withValues(alpha: .95);
    final Color fillB = dark ? Colors.white.withValues(alpha: .06) : Colors.white.withValues(alpha: .72);
    final Color rim = dark ? Colors.white.withValues(alpha: .34) : Colors.white.withValues(alpha: .90);

    final body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [fillA, fillB],
        ),
        border: Border.all(color: rim, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .30 : .14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // inset 0 1px 1px rgba(255,255,255,.55)
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 1.2,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: Colors.white.withValues(alpha: dark ? .40 : .90),
                ),
              ),
            ),
            // inset 0 -6px 12px rgba(120,150,255,.2)
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: height * .38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      accent.withValues(alpha: dark ? .20 : .16),
                      accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Stack(
      children: [
        AnimatedPositioned(
          duration: const Duration(milliseconds: 600),
          curve: _moveCurve,
          left: left,
          top: top,
          width: width,
          height: height,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: liquid,
              builder: (context, child) {
                final s = _liquidScale(liquid.value);
                return Transform.scale(scaleX: s.$1, scaleY: s.$2, child: child);
              },
              child: body,
            ),
          ),
        ),
      ],
    );
  }
}

/// زرار + : دايرة لوحدها بره الشريط، شمال في العربي ويمين في الإنجليزي.
class _PlusCircle extends StatefulWidget {
  final VoidCallback onTap;
  final Perf perf;
  final bool dark;
  final Color accent, accent2;
  const _PlusCircle({
    required this.onTap,
    required this.perf,
    required this.dark,
    required this.accent,
    required this.accent2,
  });

  @override
  State<_PlusCircle> createState() => _PlusCircleState();
}

class _PlusCircleState extends State<_PlusCircle> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final glassy = widget.perf != Perf.low;
    final fill = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            widget.accent.withValues(alpha: glassy ? .94 : 1),
            widget.accent2.withValues(alpha: glassy ? .82 : 1),
          ],
        ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down && !noAnim ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ظل الأكسنت زي 0 10px 22px rgba(acc,.42)
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: glassy
                    ? [
                        BoxShadow(
                          color: widget.accent.withValues(alpha: .42),
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                        ),
                      ]
                    : null,
              ),
            ),
            ClipOval(child: fill),
            // حرف زجاج
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: widget.dark ? .30 : .65),
                  width: 1.4,
                ),
              ),
            ),
            // inset 0 2px 3px rgba(255,255,255,.45)
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 1.4,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: Colors.white.withValues(alpha: .45),
                ),
              ),
            ),
            Center(
              child: AppIcon.raw(_kPlusPath, size: 26, color: Colors.white, stroke: 2.4),
            ),
          ],
        ),
      ),
    );
  }
}

/// نفس keyframes liquid: 1 -> 1.18/.86 -> .95/1.07 -> 1.03/.98 -> 1
(double, double) _liquidScale(double v) {
  if (v <= 0) return (1, 1);
  if (v < 0.22) {
    final k = v / 0.22;
    return (1 + 0.18 * k, 1 - 0.14 * k);
  }
  if (v < 0.52) {
    final k = (v - 0.22) / 0.30;
    return (1.18 + (0.95 - 1.18) * k, 0.86 + (1.07 - 0.86) * k);
  }
  if (v < 0.78) {
    final k = (v - 0.52) / 0.26;
    return (0.95 + (1.03 - 0.95) * k, 1.07 + (0.98 - 1.07) * k);
  }
  final k = (v - 0.78) / 0.22;
  return (1.03 + (1 - 1.03) * k, 0.98 + (1 - 0.98) * k);
}

/// مصفوفة تشبّع زي saturate() في CSS
