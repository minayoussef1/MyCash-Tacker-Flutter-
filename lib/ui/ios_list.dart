import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/palette.dart';
import '../core/theme/app_scope.dart';
import 'kit.dart';
import '../core/theme/display_prefs.dart';
import 'motion.dart';
import '../core/theme/tokens.dart';
import '../core/theme/sys.dart';

/// مجموعة صفوف على طريقة iOS Settings: كارت أبيض مستدير، وفاصل بيبدأ بعد الأيقونة.
class IosGroup extends StatelessWidget {
  final List<Widget> rows;
  final double dividerIndent;
  // (351) الضبط بيستخدم 12 بدل 18 عشان المسافة بين الأقسام تبقى 36pt.
  final double? marginBottom;
  // (508) العنوان والهامش بقوا جزء من المجموعة: نوع عنوان واحد (IosGroupHeader)
  // بدل خمس طرق مختلفة كانت بتترسم في الشاشات.
  final String? header;
  final String? footer;
  const IosGroup({super.key, required this.rows, this.dividerIndent = 45,
      this.marginBottom, this.header, this.footer});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final p = AppScope.of(context).pal;
    final card = Container(
      margin: EdgeInsets.only(bottom: footer == null ? (marginBottom ?? Sp.x18) : 0),
      clipBehavior: Clip.antiAlias, // عشان غسالة الضغط (172) ما تعدّيش الزوايا المدوّرة
      decoration: BoxDecoration(
        // (210) الداكن: رمادي iOS الصلب (secondarySystemGroupedBackground) بدل أبيض 8%
        // (244) الفاتح: أبيض صريح + حد 1px — الخيار أ
        // (319) نفس سطح الكارت المركزي: بياخد «لون الكارت» من الثيم لو متحدد
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(cardRadiusOf(p)), // (321)
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            // (244) الفاصل أغمق خطوة في الفاتح عشان يبان على الأبيض
            if (i > 0)
              Divider(
                  height: 1,
                  thickness: .5,
                  indent: dividerIndent,
                  // (336) نفس فاصل الموك: rgba(60,60,67,0.13)
                  // (336) فاصل الموك: rgba(60,60,67,.13) في الفاتح و
                  // rgba(84,84,88,.45) في الغامق — مش خط أبيض شفاف.
                  color: dark ? const Color(0x73545458) : const Color(0x213C3C43)),
            rows[i],
          ],
        ],
      ),
    );
    if (header == null && footer == null) return card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null) IosGroupHeader(title: header!, tight: true),
        card,
        if (footer != null)
          Padding(
            padding: EdgeInsetsDirectional.only(
                start: 17, end: 17, top: 6, bottom: marginBottom ?? Sp.x18),
            child: Text(footer!,
                style: TextStyle(fontSize: Fs.sub, height: 1.5, color: p.mut)),
          ),
      ],
    );
  }
}

/// (299) عنوان مجموعة في قائمة iOS: سطر صغير رمادي فوق الكارت.
/// مش IosSubHeader — ده عنوان شاشة كامل وفيه سهم رجوع.
class IosGroupHeader extends StatelessWidget {
  final String title;
  // (351) النسخة المضبوطة: 6 فوق و2 تحت — للضبط والفرعية بس.
  final bool tight;
  const IosGroupHeader({super.key, required this.title, this.tight = false});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Padding(
      padding: EdgeInsetsDirectional.only(
          start: 17, end: 14, top: tight ? 6 : 20, bottom: tight ? 2 : 12),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: Fs.sub, fontWeight: FontWeight.w500, color: p.mut)),
      ),
    );
  }
}

/// صف iOS: أيقونة مربعة ملونة + عنوان + قيمة + سهم
class IosRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final double? count;
  final String Function(double)? countFmt;
  final Color? valueColor;
  final VoidCallback? onTap;
  // (359) صف بيفتح فورم ومعاه أيقونة +: السهم بيتشال عشان ميبقاش فيه
  // زرارين لنفس الحاجة.
  final bool showChevron;
  // (237) ودجت اختيارية قبل السهم (نقط الألوان في صف «تخصيص الألوان»)
  final Widget? trailing;
  const IosRow({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    this.value = '',
    this.count,
    this.countFmt,
    this.valueColor,
    this.trailing,
    this.onTap,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return PressHighlight(
      onTap: onTap,
      child: Padding(
        // (359) نفس المسافة على الجهتين: الأيقونة 14 من الحرف، والسهم 10
        // عشان حرفه البصري (13 عرض، ~6 مرسوم) يقف على 13 زي الأيقونة.
        padding: const EdgeInsetsDirectional.only(
            start: Sp.x14, end: Sp.x10, top: 7.5, bottom: 7.5),
        child: Row(
          children: [
            Container(
              width: 29,
              height: 29,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(Rd.xs)),
              child: Icon(icon, size: 17, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: Fs.body, fontWeight: FontWeight.w500, color: p.text)),
            ),
            if (count != null && countFmt != null) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: CountUp(
                    value: count!,
                    fmt: countFmt!,
                    style: TextStyle(fontSize: Fs.bodyS, color: valueColor ?? p.mut)),
              ),
              const SizedBox(width: 6),
            ] else if (value.isNotEmpty) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: Fs.bodyS, color: valueColor ?? p.mut)),
              ),
              const SizedBox(width: 6),
            ],
            if (trailing != null) ...[const SizedBox(width: 6), trailing!],
            // (514) مساحة السهم محجوزة في كل صف، فيبقى حرف القيمة على خط
            // واحد في الصفوف اللي فيها سهم واللي من غيره.
            const SizedBox(width: 6),
            SizedBox(
              width: 13,
              child: (onTap != null && showChevron) ? chev(context, size: 13) : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// صف البروفايل الكبير أول الصفحة (زي Apple ID)
class IosProfileRow extends StatelessWidget {
  final String name;
  final String sub;
  final VoidCallback onTap;
  const IosProfileRow({super.key, required this.name, required this.sub, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return PressHighlight(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(Sp.x14),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: a.acc[0].withValues(alpha: .14),
              ),
              child: AppIcon('person', size: 28, color: a.acc[0]),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: TextStyle(fontSize: Fs.p19, fontWeight: FontWeight.w700, color: p.text)),
                  const SizedBox(height: 2),
                  Text(sub, style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
                ],
              ),
            ),
            chev(context),
          ],
        ),
      ),
    );
  }
}

/// لون سطح الكارت على طريقة iOS حسب الثيم: أبيض في الفاتح، وأبيض شفاف في الداكن
Color iosSurfaceOf(Pal p) {
  final dark = p.text.computeLuminance() > 0.5;
  final base = dark ? const Color(0xFF1C1C1E) : Colors.white; // (244) الخيار أ
  final t = p.card;
  if (t == null) return base;
  // (319) في الفاتح اللون زي ما هو. في الداكن صبغة ١٦٪ فوق سطح الكارت الغامق:
  // لون فاتح صريح على أسود كان هيبقى كارت أبيض في نص شاشة سودة، والصبغة
  // بتخلي اللون يبان من غير ما نكسر التباين.
  return dark ? Color.alphaBlend(t.withValues(alpha: .16), base) : t;
}

/// (321) نصف قطر حافة الكارت: قيمة «الحواف» من التخصيص لو متحددة، وإلا
/// الحافة القياسية Rd.l — يعني من غير ما المستخدم يلمس السلايدر الشكل ما
/// بيتغيّرش.
// (352) iOS: ١٠pt للخلايا المجمّعة بدل ١٤.
double cardRadiusOf(Pal p) => p.corner ?? 10;

/// (321) نفس الحواف للكروت الكبيرة (اللي حافتها الأصلية Rd.xl): بتفضل 16 في
/// الافتراضي، وبتتحرك مع السلايدر بفرق +2 عشان تفضل أكبر من الكارت العادي.
double cardRadiusLgOf(Pal p) => p.corner == null ? Rd.xl : (p.corner! + 2).clamp(0, 32);

/// كارت iOS مستدير بدون زجاج (بديل GlassCard)
class IosCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  const IosCard({super.key, required this.child, this.padding, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final box = Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: Sp.x14),
      padding: padding ?? const EdgeInsets.all(Sp.x14),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(cardRadiusOf(p)), // (321)
        // (402) مفيش حد حوالين الكارت. آبل بتحط الشعرة بين الصفوف جوه الكارت،
        // ومش بتحطها حوالين الكارت نفسه — الحد كان بيخلي الكارت يبان مرسوم.
        // الحد لسه موجود لحالة «متحدد/مركّز» بس (شوف selectedBorder تحت).
      ),
      child: child,
    );
    return onTap == null ? box : PressDim(onTap: onTap, child: box);
  }
}

/// تأثير ضغط iOS: العنصر بيتصغر بخفة لحظة الضغط ويرجع بنعومة
/// (509) press state زي أبل: العنصر بيعتّم وهو مضغوط، مش بيصغَر.
/// أبل بتقول في HIG: «Always include a press state for a custom button».
class PressDim extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  // (509) مينا: ٠.٧٥ في ١٠٠ms، والحد الأدنى ٠.٧٠ لو طلعت خفيفة على الجهاز.
  final double dim;
  const PressDim({super.key, required this.child, this.onTap, this.dim = .75});

  @override
  State<PressDim> createState() => _PressDimState();
}

class _PressDimState extends State<PressDim> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    // (510) التعتيم بـListener مش بـGestureDetector: الـListener ما بيدخلش
    // الـgesture arena، فلو العنصر جوه زرار تاني (زي صف في شيت) الضغطة
    // بتوصل للوالد زي ما هي — والتعتيم بيحصل برضه.
    Widget inner = Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: widget.child,
    );
    if (widget.onTap != null) {
      inner = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          widget.onTap!();
        },
        child: inner,
      );
    }
    return AnimatedOpacity(
      opacity: _down ? widget.dim : 1,
      duration: noAnim ? Duration.zero : const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      child: inner,
    );
  }
}

/// عنوان iOS كبير قابل للطي (173): العنوان 34 بيصغَر ويختفي تدريجيًا مع السكرول
/// (بـ NotificationListener — من غير ScrollController)، وعنوان صغير 17 في نص
/// الشريط العلوي بيظهر مكانه مع خط رفيع تحته، والأزرار (trailing) بتفضل شغالة
/// دايمًا. noAnim (164): الطي لحظي (عتبة) من غير أي حركة.
class LargeTitlePage extends StatefulWidget {
  final String title;
  final List<Widget> trailing;
  final Widget? leading; // زر رجوع للصفحات المفتوحة بـ push (بداية الشريط)

  /// (255) عنصر بيتحط تحت العنوان الكبير جوه نفس البلوك وينطوي معاه
  /// (حبة الشهر في السجل). بيتلغي لما العنوان يطوي.
  final Widget? underTitle;

  /// (255) نفس العنصر في نسخته الصغيرة جوه شريط الناف بار — بيظهر بالتدريج
  /// مع طي العنوان، فالحبة بتبان وهي بتطلع من تحت العنوان للشريط.
  final Widget? collapsedLeading;

  /// (333) شريط العنوان الواحد: العنوان وتحته الفترة على اليمين، وعناصر
  /// [trailing] على نفس السطر على الشمال ومتمركزة على العنوان — زي ماكيت
  /// التقارير. الافتراضي false فالسجل وباقي الشاشات زي ما هي.
  final bool trailingInTitle;
  final Widget body;
  const LargeTitlePage(
      {super.key,
      required this.title,
      this.trailing = const [],
      this.leading,
      this.underTitle,
      this.collapsedLeading,
      this.trailingInTitle = false,
      required this.body});

  @override
  State<LargeTitlePage> createState() => _LargeTitlePageState();
}

class _LargeTitlePageState extends State<LargeTitlePage> {
  double _f = 0; // 0 = مفتوح، 1 = مطوي

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final f = noAnim
        ? (n.metrics.pixels > 30 ? 1.0 : 0.0)
        : (n.metrics.pixels / 60).clamp(0.0, 1.0).toDouble();
    if (f != _f) setState(() => _f = f);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Column(
        children: [
          // (333) شريط الناف بار بياخد ارتفاعه بس لما العنوان يطوي — والشاشات
          // اللي بتحط الكبسولات على سطر العنوان (trailingInTitle) بتوفر الـ44
          // pt دي وهي مفتوحة، زي الماكيت.
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: widget.trailingInTitle ? _f : 1,
              child: SizedBox(
            height: 44,
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedOpacity(
                    opacity: _f,
                    duration: noAnim
                        ? Duration.zero
                        : const Duration(milliseconds: 150),
                    child: Center(
                      child: Semantics(
                        header: true,
                        child: Text(widget.title,
                            style: TextStyle(
                                fontSize: Fs.title,
                                fontWeight: FontWeight.w600,
                                color: p.text)),
                      ),
                    ),
                  ),
                ),
                if (widget.leading != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 8),
                      child: widget.leading,
                    ),
                  ),
                if (widget.collapsedLeading != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 8),
                      child: IgnorePointer(
                        ignoring: _f < .5,
                        child: Opacity(opacity: _f, child: widget.collapsedLeading),
                      ),
                    ),
                  ),
                if (widget.trailing.isNotEmpty && !widget.trailingInTitle)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: widget.trailing),
                    ),
                  ),
              ],
            ),
          ),
          ),
          ),
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 1 - _f,
              child: Opacity(
                opacity: 1 - _f,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, Sp.x8),
                  child: widget.trailingInTitle
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text(widget.title,
                                        style: TextStyle(
                                            fontSize: Fs.largeTitle,
                                            fontWeight: FontWeight.w800,
                                            color: p.text)),
                                  ),
                                  if (widget.underTitle != null) ...[
                                    const SizedBox(height: 6),
                                    widget.underTitle!,
                                  ],
                                ],
                              ),
                            ),
                            if (widget.trailing.isNotEmpty)
                              Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: widget.trailing),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: Semantics(
                                header: true,
                                child: Text(widget.title,
                                    style: TextStyle(
                                        fontSize: Fs.largeTitle,
                                        fontWeight: FontWeight.w800,
                                        color: p.text)),
                              ),
                            ),
                            if (widget.underTitle != null) ...[
                              const SizedBox(height: 6),
                              widget.underTitle!,
                            ],
                          ],
                        ),
                ),
              ),
            ),
          ),
          Container(
              height: .5, color: Color.lerp(Colors.transparent, p.line, _f)),
          Expanded(child: widget.body),
        ],
      ),
    );
  }
}

/// تأثير ضغط صفوف iOS (172): غسالة رمادية خفيفة لحظة الضغط بدل التصغير،
/// وبدون أي أنيميشن لما noAnim شغال. للصفوف بس — الكروت والأزرار PressScale.
class PressHighlight extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  // (239) haptic:false للأسطح اللي كانت من غير هابتيك قبل كده — القاعدة
  // عند مينا: مفيش هابتيك جديد. الافتراضي true فكل الصفوف القديمة زي ما هي.
  final bool haptic;
  const PressHighlight(
      {super.key, required this.child, this.onTap, this.haptic = true});

  @override
  State<PressHighlight> createState() => _PressHighlightState();
}

class _PressHighlightState extends State<PressHighlight> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    // (371) الصف اللي بيتداس كله حاجة واحدة = عقدة واحدة في قارئ الشاشة:
    // العنوان والقيمة والحالة بيتقروا مع بعض، مش أربع عناصر منفصلة.
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.lightImpact();
              widget.onTap!();
            },
      child: AnimatedContainer(
        duration: noAnim ? Duration.zero : const Duration(milliseconds: 140),
        color: _down ? p.text.withValues(alpha: .08) : Colors.transparent,
          child: widget.child,
        ),
      ),
    );
  }
}

/// رقم بيعد من الصفر (أو من القيمة القديمة لو اتغيّرت) للقيمة الحالية في 600ms
/// بمنحنى ease-out. Stateful بجهاز تحكم خاص: بيعد أول ما الشاشة تتفتح أو لما
/// القيمة تتغيّر فعلًا، ومش بيعيد العد مع أي rebuild. (TweenAnimationBuilder
/// مش ينفع هنا: initState بتاعه بيساوي begin بـ end فمفيش عد من الصفر أصلًا.)
class CountUp extends StatelessWidget {
  final double value;
  final String Function(double) fmt;
  final TextStyle? style;

  /// (372) اللي قارئ الشاشة بيقوله: أرقام لاتينية من غير فواصل + اسم العملة
  /// منطوق. فاضي = بيتنطق زي ما هو مكتوب.
  final String? spoken;
  const CountUp({super.key, required this.value, required this.fmt, this.style, this.spoken});

  @override
  Widget build(BuildContext context) {
    // (402) نفس قاعدة AnimNum: أول بناء بيوري النهائي، والتغيّر بيعّد من
    // القيمة القديمة للجديدة. العدّ من الصفر عند فتح الشاشة اتشال — كان
    // نفس العيب اللي AnimNum موجود عشان يمنعه.
    Widget wrap(Widget t) => spoken == null
        ? t
        : Semantics(label: spoken, excludeSemantics: true, child: t);
    return AnimNum(
      value: value,
      builder: (c, v) => wrap(Text(fmt(v.toDouble()), style: style)),
    );
  }
}

/// (221) بوابة الزجاج للعناصر الصغيرة: نفس شروط دوك التطبيق بالظبط — المفتاح
/// العالمي + الشادر اتحمّل + الجهاز بيدعم شادر الفلتر. مقفولة = الشكل القديم.
///
/// (233) البوابة دي مبقتش كفاية لوحدها: كل سطح بيضربها في مفتاحه في
/// display_prefs (kGlassDock / kGlassMenus / kGlassSheets / kGlassSwitches /
/// kGlassAlerts)، والزجاج بقى على الدوك بس. أي نداء لـ glassUiOn من غير مفتاح
/// سطح معناه إن السطح ده هيرجع زجاج مع مفتاح الدوك — متعملش كده.
bool glassUiOn(BuildContext context) {
  // (229) الزجاج مفتاح مستقل عن التمويه: مفيش شرط على Perf.low هنا، لأن
  // Perf.low بتيجي من مفتاح «التمويه» — وقفل التمويه مش المفروض يقفل الزجاج.
  return liquidGlass && glassShaderOk && ImageFilter.isShaderFilterSupported;
}

/// (224) لوح القوايم الزجاجي الموحّد: كل قايمة ضغط مطوّل / قائمة سياق في
/// التطبيق بتمرّ من هنا — قوايم الكروت (221) وقايمة صف المعاملة في السجل.
///
/// تعديل (224) بعد سكرين شوت مينا: لوح 221 كان لبني ومسطّح — صبغة 35% أبيض
/// فوق خلفية معتّمة 54%، وبلور 1.2 يعني الخلفية كانت شبه حادة تحت الطلاء،
/// فالمكان اللي المفروض يبان زجاج كان بيبان "ورق". دلوقتي: صبغة 24%، بلور 6
/// (الخلفية بقت حقول لون ناعمة)، تشبّع 1.35 عشان لون اللي ورا يرجع، وانكسار
/// 1.2/18 وسبيكولار أقوى عشان الحرف يبان حرف زجاج مش إطار أبيض.
class GlassMenuPanel extends StatelessWidget {
  final bool glass;
  final double radius;
  final Color? solid;
  final bool solidBorder;
  final Widget child;
  const GlassMenuPanel({
    super.key,
    required this.glass,
    this.radius = 22,
    this.solid,
    this.solidBorder = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final dark = p.brightness == Brightness.dark;
    if (!glass) {
      // (497) الزجاج مقفول = نفس مادة «تقليل الشفافية» بتاعة الدوك: رمادي
      // فاتح شبه مصمت + خط شعرة + ظل خفيف، عشان القايمة ما تختفيش في الصفحة.
      return Container(
        decoration: BoxDecoration(
          color: solid ??
              (dark ? const Color(0xFF1C1C1E) : const Color(0xFFF7F7F8)),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
              color: dark ? const Color(0x1FFFFFFF) : const Color(0x1F000000),
              width: .5),
          boxShadow: const [
            BoxShadow(
                color: Color(0x1A000000), blurRadius: 16, offset: Offset(0, 6))
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
    }
    // (228) اللوح كان بيبان لبني: بلور 6 كان بيسوّي اللي وراه لدرجة إن اللوح
    // بقى سطح رمادي مصمت (قاس على الجهاز: 191 فوق خلفية معتّمة 178 — يعني
    // فرق 13 بس، مفيش أي تفاصيل باينة). الصبغة نزلت من 24% لـ10% والبلور من
    // 6 لـ3 والتشبّع طلع لـ1.5، فالتفاصيل والألوان اللي ورا بقت بتعدّي،
    // والحرف بقى هو اللي بيعرّف اللوح (زي زجاج الدوك).
    return LiquidGlassLens(
      style: LiquidGlassStyle(
        shape: LiquidGlassShape.roundedRectangle(cornerRadius: radius),
        refractionIndex: 1.2,
        refractionWidth: 20,
        // (229) مفتاح «التمويه» مستقل عن الزجاج: لو مقفول، اللوح بيفضل
        // عدسة انكسار بس من غير أي بلور.
        blur: blurScale > 0 ? 3 : 0,
        saturation: 1.5,
        color: dark ? const Color(0x240C0C10) : const Color(0x1AFFFFFF),
        specular: const LiquidGlassLight.specular(
          thickness: 1.8,
          sharpness: 0.72,
          angle: 39,
          spread: 0.95,
          intensity: 2.1,
        ),
        glow: const LiquidGlassLight.glow(
          thickness: 8,
          angle: 90,
          spread: 0.5,
          intensity: 0.32,
        ),
      ),
      child: child,
    );
  }
}

/// (224) فاصل جوّه لوح زجاج: p.line الفاتح (E5E5EA) على الزجاج بيبان خط أبيض
/// طباشيري، فبنجوّه لشعرة غامقة شفافة في الفاتح وسطر أبيض خفيف في الغامق.
Color glassDivider(Pal p, bool glass) => glass
    ? (p.brightness == Brightness.dark
        ? const Color(0x21FFFFFF)
        : const Color(0x14000000))
    : p.line;

/// (225) صف في شيت الأكشنز الزجاجي.
class GlassSheetAction<T> {
  final String label;
  final T? value;
  final bool red;
  const GlassSheetAction(this.label, this.value, {this.red = false});
}

/// (225) شيت الأكشنز (Action Sheet) بنفس زجاج القوايم: كارت أفعال من تحت
/// الشاشة وكارت «إلغاء» منفصل تحته — تشريح iOS بالظبط.
///
/// كان CupertinoActionSheet، وده بياخد مادته من النظام مش من التطبيق، فبعد ما
/// القوايم بقت زجاج كان هو آخر حاجة "ورق". بيرجع قيمة الصف اللي اتضغط أو null.
///
/// بيتنده بس لما kGlassSheets شغال (في 233 بقى false)؛ مقفول = كل حاجة بترجع
/// لشيت النظام القديم من مكان النداء، فمفيش أي تغيير في الشكل القديم.
Future<T?> showGlassActionSheet<T>(
  BuildContext context, {
  String? title,
  required List<GlassSheetAction<T>> actions,
  String? cancelLabel,
}) {
  final p = AppScope.of(context).pal;
  final baseText = DefaultTextStyle.of(context)
      .style
      .copyWith(decoration: TextDecoration.none);
  final icons = IconTheme.of(context);
  final dur = noAnim ? Duration.zero : const Duration(milliseconds: 240);
  Widget row(String label, Color color, FontWeight w, VoidCallback onTap) =>
      PressHighlight(
        onTap: onTap,
        child: SizedBox(
          height: 57,
          child: Center(
            child: Text(label,
                style: TextStyle(fontSize: Fs.titleL, fontWeight: w, color: color)),
          ),
        ),
      );
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: .30),
    transitionDuration: dur,
    pageBuilder: (ctx, _, __) => DefaultTextStyle(
      style: baseText,
      child: IconTheme(
        data: icons,
        child: SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x8, 0, Sp.x8, Sp.x8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassMenuPanel(
                    glass: kGlassSheets,
                    radius: 26,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (title != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(Sp.x18, 15, Sp.x18, 13),
                            child: Text(title,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: Fs.sub,
                                    fontWeight: FontWeight.w600,
                                    color: p.mut)),
                          ),
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0 || title != null)
                            Divider(
                                height: 1,
                                thickness: 1,
                                color: glassDivider(p, true)),
                          row(
                            actions[i].label,
                            actions[i].red ? Sem.exp : p.text,
                            FontWeight.w400,
                            () => Navigator.pop(ctx, actions[i].value),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (cancelLabel != null) ...[
                    const SizedBox(height: 8),
                    GlassMenuPanel(
                      glass: kGlassSheets,
                      radius: 26,
                      child: row(cancelLabel, p.text, FontWeight.w700,
                          () => Navigator.pop(ctx)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, anim, _, page) {
      final t = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic).value;
      return Opacity(
        opacity: t,
        child: Transform.translate(
            offset: Offset(0, (1 - t) * 40), child: page),
      );
    },
  );
}

/// (233) مفتاح الشيتات انتقل لـ display_prefs.dart مع باقي مفاتيح الأسطح
/// (kGlassSheets هناك، وقيمته false دلوقتي). الشيتات بقت مصمتة تاني، والدوك
/// والقوايم بس هما اللي لسه زجاج.

/// (226) سطح الشيت الزجاجي: الشيتات بتغطي من 55% لـ92% من الشاشة، والانكسار
/// (العدسة) على مساحة بالحجم ده بيكلّف كتير وبيتعاد كل فريم وانت بتسحب الشيت،
/// فالشيت بياخد زجاج مضبب: بلور على اللي وراه + صبغة أتقل بكتير من القوايم
/// (الفورم لازم يتقرأ: خانات، عناوين، أرقام) + خط إضاءة رفيع على الحرف.
///
/// الصبغة: 72% في الفاتح و70% في الغامق. لو مفيش بلور خالص (blurScale = 0)
/// بنرفعها لـ94% عشان الفورم يفضل مقروء — الزجاج من غير بلور = ورا واضح تحت
/// صبغة، وده أسوأ حاجة للقراية.
class GlassSheetSurface extends StatelessWidget {
  final Widget child;
  final double radius;

  /// (357) نصف قطر الزوايا السفلية: 0 = الزوايا السفلية قائمة (الشيت الملزوق)،
  /// وأي رقم = الشيت عايم فالأربع زوايا مدوّرة.
  final double bottomRadius;

  /// (357) سطح مصمت: بيستخدمه الشيت لما يوصل الارتفاع الكامل (زي iOS 26 —
  /// عايم = زجاج، كامل = مصمت وملزوق).
  final bool opaque;

  /// (327) الخلفية المجمّعة: الشيت بيبقى #F2F2F7 (أو أسود في الداكن) والكروت
  /// اللي جواه بيفضلوا أبيض، فالحواف المدوّرة بتبان. من غيرها السطح أبيض
  /// زي الكارت بالظبط ومفيش أي حد فاصل بينهم.
  final bool grouped;
  const GlassSheetSurface(
      {super.key,
      this.radius = 28,
      this.bottomRadius = 0,
      this.opaque = false,
      this.grouped = false,
      required this.child});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final dark = p.brightness == Brightness.dark;
    final radius = BorderRadius.vertical(
        top: Radius.circular(this.radius),
        bottom: Radius.circular(bottomRadius));
    final glass = kGlassSheets && glassUiOn(context) && !opaque;
    // لون الخلفية المجمّعة زي iOS بالحرف: F2F2F7 في الفاتح وأسود في الداكن.
    final groupedCol =
        dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
    if (!glass) {
      // (184) سطح مصمت زي ما كان بالحرف: panel في الثيمات الزجاجية شبه شفاف
      // فكان التعتيم بيبان من تحته ويخلي الشيت رمادي.
      return Container(
        decoration: BoxDecoration(
          color: grouped ? groupedCol : p.panel.withValues(alpha: 1),
          borderRadius: radius,
          // (379) مفيش تعتيم على اللي ورا الشيت، فالسطح نفسه هو اللي بيفرّق:
          // ظل خفيف من حافة الشيت العلوية في الفاتح (في الداكن الظل على أسود
          // مش بيبان، والفرق بين #1C1C1E و#000000 هو الفاصل زي آبل).
          boxShadow: dark
              ? null
              : [
                  BoxShadow(
                      color: p.shadowColor,
                      blurRadius: 24,
                      offset: const Offset(0, -2)),
                ],
        ),
        child: child,
      );
    }
    final amt = blurScale;
    final sigma = 12 * amt;
    final a = amt <= 0 ? .94 : (dark ? .70 : .72);
    final tint = grouped
        ? groupedCol.withValues(alpha: a)
        : (dark
            ? const Color(0xFF1C1C1E).withValues(alpha: a)
            : const Color(0xFFFFFFFF).withValues(alpha: a));
    final hi = dark ? const Color(0x26FFFFFF) : const Color(0xB3FFFFFF);
    final box = DecoratedBox(
      decoration: BoxDecoration(
        color: tint,
        border: Border(top: BorderSide(color: hi, width: 1)),
      ),
      child: child,
    );
    return ClipRRect(
      borderRadius: radius,
      // (229) لو التمويه مقفول مفيش فلتر خالص (مش sigma صفر) — طبقة البلور
      // الفاضية كانت بتتساب على الشيت من غير أي فايدة.
      child: amt <= 0
          ? box
          : BackdropFilter(
              filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: box,
            ),
    );
  }
}

/// (226) زر في أليرت زجاجي.
class GlassAlertAction<T> {
  final String label;
  final T? value;
  final bool red;
  final bool bold;
  const GlassAlertAction(this.label, this.value,
      {this.red = false, this.bold = false});
}

/// (226) أليرت زجاجي بنفس تشريح أليرت iOS: كارت 270 في نص الشاشة، عنوان،
/// محتوى، وأزرار رأسية مفصولة بخطوط — الأخير bold، والحذف أحمر.
///
/// كان CupertinoAlertDialog (مادة النظام). النظام بيرسمه مضبب فعلًا، بس لونه
/// مش لون التطبيق، فبعد ما القوايم والشيتات بقت زجاج كان هو اللي ناقص.
Future<T?> showGlassAlert<T>(
  BuildContext context, {
  Widget? title,
  required Widget content,
  required List<GlassAlertAction<T>> actions,
}) {
  final p = AppScope.of(context).pal;
  final baseText = DefaultTextStyle.of(context)
      .style
      .copyWith(decoration: TextDecoration.none);
  final icons = IconTheme.of(context);
  final dur = noAnim ? Duration.zero : const Duration(milliseconds: 200);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: .30),
    transitionDuration: dur,
    pageBuilder: (ctx, _, __) => DefaultTextStyle(
      style: baseText,
      child: IconTheme(
        data: icons,
        child: Material(
          type: MaterialType.transparency,
          child: Center(
            child: SizedBox(
              width: 270,
              child: GlassMenuPanel(
                glass: true,
                radius: 26,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(Sp.x16, 19, Sp.x16, 0),
                        child: DefaultTextStyle.merge(
                          style: TextStyle(
                              fontSize: Fs.title,
                              fontWeight: FontWeight.w600,
                              color: p.text),
                          child: title,
                        ),
                      ),
                    // (226) المحتوى ممكن يكون سؤال طويل (أسئلة اليومية، نص
                    // استرجاع النسخة) فبنسقّفه على نص الشاشة وبيتمرّر.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(ctx).size.height * .5),
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                              16, title != null ? 4 : 19, 16, 19),
                          child: DefaultTextStyle.merge(
                            style: TextStyle(fontSize: Fs.sub, color: p.text),
                            child: content,
                          ),
                        ),
                      ),
                    ),
                    for (final act in actions) ...[
                      Divider(
                          height: 1,
                          thickness: 1,
                          color: glassDivider(p, true)),
                      PressHighlight(
                        onTap: () => Navigator.pop(ctx, act.value),
                        // minHeight مش height: الليبل العربي الطويل بيلف
                        // سطرين، والفكسد كان هيقصّه.
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 11),
                              child: Text(act.label,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: Fs.title,
                                    fontWeight: act.bold
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: act.red ? Sem.exp : p.text,
                                  )),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, anim, _, page) {
      final t = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic).value;
      return Opacity(
        opacity: t,
        child: Transform.scale(scale: .94 + .06 * t, child: page),
      );
    },
  );
}

/// مفتاح تشغيل iOS: 51×31، أخضر لما يكون شغال، والزرار الأبيض بينزلق بنعومة
///
/// (221) لو «الزجاج السائل» شغال، المفتاح بيتحول لزجاج (شوف [_GlassSwitch]):
/// شريط عدسة شفاف جواه كبسولة ملوّنة، وزرار دايرة زجاج طالع بره طرف الشريط.
/// نفس المقاس 51×31 بالظبط، والبروز (8px) بيدخل في حشو الصف.
///
/// (233) الشكل الزجاجي ده مقفول دلوقتي (kGlassSwitches = false): كل مفتاح
/// كان بيفتح لينس شادر لوحده وبيتعاد مع كل فريم سكرول. الكود سايب زي ما هو
/// عشان يرجع بمفتاح واحد.
class IosSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  // (241) haptic:false للسويتشات اللي كانت من غير هابتيك قبل ما تتحوّل لـ IosSwitch
  // (صفوف شاشة المظهر). الشكل واحد بالحرف — اللي بيتغيّر الضغطة بس.
  final bool haptic;

  /// (373) اسم اللي المفتاح بيشغّله. من غيره قارئ الشاشة بيقول «زرار، شغال»
  /// من غير ما يقول على ايه.
  final String? label;
  const IosSwitch(
      {super.key, required this.value, this.onChanged, this.haptic = true, this.label});

  @override
  Widget build(BuildContext context) {
    // (290) قارئ الشاشة: من غير toggled المفتاح بيتقرا «زرار» ومش بيقول
    // شغال ولا مقفول.
    return Semantics(
      toggled: value,
      label: label,
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged == null
          ? null
          : () {
              if (haptic) HapticFeedback.selectionClick();
              onChanged!(!value);
            },
      // (233) مفتاح المفاتيح: الزجاج على المفتاح كان لينس شادر لكل مفتاح
      // في الشاشة، وبيتعاد مع كل فريم سكرول. kGlassSwitches = false بيرجّعه
      // للمفتاح المطلي القديم بالحرف.
      child: (kGlassSwitches && glassUiOn(context))
          ? _GlassSwitch(value: value)
          : AnimatedContainer(
              duration: noAnim ? Duration.zero : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 51,
              height: 31,
              padding: const EdgeInsets.all(Sp.x2),
              decoration: BoxDecoration(
                color: value ? Sys.incomeLight : const Color(0x33787880),
                borderRadius: BorderRadius.circular(Rd.xl),
              ),
              child: AnimatedAlign(
                duration: noAnim ? Duration.zero : const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    ),
    );
  }
}

/// (221) المفتاح الزجاجي — الخيار B من الموك.
///
///  - الشريط: عدسة زجاج حقيقية (LiquidGlassLens) بكبسولة نصف قطرها نص الارتفاع،
///    انكسار خفيف (1.08 / 10) عشان الحرف يبان من غير ما ياكل الكبسولة الملوّنة.
///  - الكبسولة: متسابة 4.5px جوه الشريط، أخضر 00C300 شغال وأحمر مقفول (زي
///    الفيديو)، وبتتبدّل مع نفس حركة 220ms بتاعة المفتاح القديم.
///  - الزرار: دايرة 28 فوق الكبسولة، طالعة 8px بره طرف الشريط، وبتخف وتكبر
///    شوية وهي مضغوطة (زجاج).
///  - مفيش أي HapticFeedback هنا: الضغطة وفيبرايتها في IosSwitch فوق.
class _GlassSwitch extends StatefulWidget {
  final bool value;
  const _GlassSwitch({required this.value});

  @override
  State<_GlassSwitch> createState() => _GlassSwitchState();
}

class _GlassSwitchState extends State<_GlassSwitch> {
  static const double _w = 51;
  static const double _h = 31;
  static const double _knob = 28;
  static const double _inset = 4.5;

  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final v = widget.value;
    final fillTop = v ? const Color(0xFF16D616) : const Color(0xFFFF2A2A);
    final fillBot = v ? const Color(0xFF00C300) : const Color(0xFFE00000);
    // مركز الزرار 6px جوه طرف الشريط، فالدايرة (28) بتطلع 8px بره.
    final double left = (v ? _w - 6.0 : 6.0) - _knob / 2;

    return Listener(
      onPointerDown: (_) {
        if (!_down) setState(() => _down = true);
      },
      onPointerUp: (_) {
        if (_down) setState(() => _down = false);
      },
      onPointerCancel: (_) {
        if (_down) setState(() => _down = false);
      },
      child: SizedBox(
        width: _w,
        height: _h,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: LiquidGlassLens(
                style: LiquidGlassStyle(
                  shape: LiquidGlassShape.roundedRectangle(cornerRadius: _h / 2),
                  refractionIndex: 1.08,
                  refractionWidth: 10,
                  blur: 0.8,
                  saturation: 1.05,
                  color:
                      dark ? const Color(0x14FFFFFF) : const Color(0x1AFFFFFF),
                  specular: const LiquidGlassLight.specular(
                    thickness: 1.2,
                    sharpness: 0.75,
                    angle: 39,
                    spread: 0.9,
                    intensity: 1.5,
                  ),
                  glow: const LiquidGlassLight.glow(
                    thickness: 4,
                    angle: 90,
                    spread: 0.5,
                    intensity: 0.25,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(_inset),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular((_h - _inset * 2) / 2),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [fillTop, fillBot],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              left: left,
              top: (_h - _knob) / 2,
              width: _knob,
              height: _knob,
              child: AnimatedScale(
                scale: _down ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: _down ? .55 : .98),
                        Colors.white.withValues(alpha: _down ? .22 : .86),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: dark ? .55 : .95),
                      width: 1.1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: dark ? .35 : .18),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// هيدر موحّد للشاشات الداخلية: زرار رجوع دايري + عنوان بالنص، وتركيبة اختيارية في الآخر
class IosSubHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const IosSubHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.x14),
      child: Row(
        children: [
          // (489) الهيدر عنوان قسم، مش شاشة: مش بيرسم زرار رجوع. مسافة ٤٤
          // على الجهتين زي الـtrailing الافتراضي، فالعنوان بيفضل في نص السطر.
          const SizedBox(width: 44),
          Expanded(
            child: Center(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  // (323) ١٧ زي iOS بدل ٢٠ — الوزن واللون زي ما هما
                  style: TextStyle(fontSize: Fs.navTitle, fontWeight: FontWeight.w800, color: p.text)),
            ),
          ),
          trailing ?? const SizedBox(width: 44),
        ],
      ),
    );
  }
}

/// زر رجوع iOS: سهم لوحده بلون الأكسنت، بدون دايرة ولا خلفية.
///
/// (314) الشكل الوحيد للرجوع في التطبيق كله: 44×44 مساحة دوس على الأقل،
/// والسهم 22 جوّه في النص. `onTap` بيتحط لما الرجوع مش `pop` (زي صفحة فرعية
/// جوه نفس الشاشة).
class IosBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  const IosBackButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    // (371) سهم الرجوع بيتقرا باسمه: «رجوع»، مش زرار من غير اسم.
    // (373) ترتيب التركيز: البار لازم يكون أول محطة، مش آخرها. الـpinned
    // header بيترسم بعد القايمة فالـsemantics بيتبع الرسم — مفتاح ترتيب
    // صريح بيحطه قبل المحتوى.
    return Semantics(
      button: true,
      sortKey: const OrdinalSortKey(0),
      label: a.tr.t('back'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap ?? () => Navigator.of(context).pop(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Center(child: BackChevron(color: a.acc[0])),
        ),
      ),
    );
  }
}

/// سهم الرجوع على طريقة iOS، بيتقلب تلقائياً في العربي.
///
/// (320) القاعدة هنا هي نفس قاعدة `chevIconOf` في kit.dart، بس بالجليف الأثقل
/// بتاع iOS: `CupertinoIcons.back` أصلاً `matchTextDirection` فبيتقلب لوحده مع
/// اتجاه القراءة (شمال في الإنجليزي، يمين في العربي). اللفة اليدوية اللي كانت
/// هنا كانت بتلغي التقلب التلقائي، فالسهم كان بيشاور شمال في الاتجاهين.
class BackChevron extends StatelessWidget {
  final Color color;
  const BackChevron({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    // (290) سهم الرجوع كان بيتقرا «زرار» من غير اسم.
    final tr = context.dependOnInheritedWidgetOfExactType<AppScope>()?.tr;
    final lbl = tr?.t('a11y_back');
    return Semantics(
      button: true,
      label: (lbl == null || lbl == 'a11y_back') ? 'Back' : lbl,
      child: Icon(CupertinoIcons.back, color: color, size: 22),
    );
  }
}

/// شريط تقسيم iOS (Segmented Control): مسار رمادي وزرار أبيض متحرك للمختار
class IosSegment<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  // (243) haptic:false لصفوف المظهر — نفس شكل IosSwitch بالظبط
  final bool haptic;
  const IosSegment(
      {super.key, required this.items, required this.value, required this.onChanged, this.haptic = true});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final dark = p.text.computeLuminance() > 0.5;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final n = items.length;
    final i = items.indexWhere((e) => e.$1 == value).clamp(0, n - 1);
    final dur = noAnim ? Duration.zero : const Duration(milliseconds: 220);
    // (377) المسار المرسوم ٣٢ (زي iOS) ومساحة الدوس ٤٤: الطبقة اللي
    // بيتداس عليها ٤٤ بارتفاع الشريحة كلها، والمسار والكبسولة بيتصدّروا
    // جواها كخلفية. قبل كده كان الدوس بارتفاع النص (٢٨) بس.
    return SizedBox(
      height: 44,
      child: LayoutBuilder(builder: (ctx, box) {
        const pad = 3.0;
        final innerW = box.maxWidth - pad * 2;
        final w = innerW / n;
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 6,
              height: 32,
              child: Container(
                decoration: BoxDecoration(
                  // (243) زي المعتمد ٢٧: مسار غامق أغمق من الكارت في الداكن
                  // بحد رفيع، ومسار #E9E9EB في الفاتح.
                  color: dark ? const Color(0xFF1C1C1E) : const Color(0xFFE9E9EB),
                  borderRadius: BorderRadius.circular(Rd.s),
                  border: dark
                      ? Border.all(color: const Color(0xFF3A3A3C), width: 1)
                      : null,
                ),
              ),
            ),
            // (247) الكبسولة بتزحف للجزء المختار زي iOS.
            AnimatedPositioned(
              duration: dur,
              curve: Curves.easeOutCubic,
              top: 9,
              height: 26,
              width: w,
              left: rtl ? pad + innerW - (i + 1) * w : pad + i * w,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF636366) : Colors.white,
                  borderRadius: BorderRadius.circular(Rd.xs),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 4,
                        offset: Offset(0, 1)),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                for (final it in items)
                  Expanded(
                    // (372) كل شريحة باسمها وحالتها: «داكن، مختار» مش زرار.
                    child: Semantics(
                      button: true,
                      selected: it.$1 == value,
                      label: it.$2,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (haptic) HapticFeedback.selectionClick();
                          onChanged(it.$1);
                        },
                        child: SizedBox(
                          height: 44,
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: dur,
                              curve: Curves.easeOutCubic,
                              textAlign: TextAlign.center,
                              // (329) الستايل ده بيستبدل الموروث بالكامل،
                              // وكان بيقفل عيلة الخط.
                              style: TextStyle(
                                fontFamily:
                                    DefaultTextStyle.of(context).style.fontFamily,
                                fontFamilyFallback: DefaultTextStyle.of(context)
                                    .style
                                    .fontFamilyFallback,
                                fontSize: Fs.bodyS,
                                fontWeight: it.$1 == value
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: it.$1 == value ? p.text : p.mut,
                              ),
                              child: Text(it.$2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      }),
    );
  }
}
