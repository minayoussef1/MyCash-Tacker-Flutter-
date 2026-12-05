import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/palette.dart';
import '../core/theme/app_scope.dart';
import 'kit.dart';
import '../core/theme/display_prefs.dart';

/// مجموعة صفوف على طريقة iOS Settings: كارت أبيض مستدير، وفاصل بيبدأ بعد الأيقونة.
class IosGroup extends StatelessWidget {
  final List<Widget> rows;
  final double dividerIndent;
  const IosGroup({super.key, required this.rows, this.dividerIndent = 56});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final p = AppScope.of(context).pal;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias, // عشان غسالة الضغط (172) ما تعدّيش الزوايا المدوّرة
      decoration: BoxDecoration(
        // (210) الداكن: رمادي iOS الصلب (secondarySystemGroupedBackground) بدل أبيض 8%
        color: dark ? const Color(0xFF1C1C1E) : Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: .5, indent: dividerIndent, color: p.line),
            rows[i],
          ],
        ],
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
  const IosRow({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    this.value = '',
    this.count,
    this.countFmt,
    this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return PressHighlight(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(7)),
              child: Icon(icon, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
            ),
            if (count != null && countFmt != null) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: CountUp(
                    value: count!,
                    fmt: countFmt!,
                    style: TextStyle(fontSize: 16, color: valueColor ?? p.mut)),
              ),
              const SizedBox(width: 6),
            ] else if (value.isNotEmpty) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, color: valueColor ?? p.mut)),
              ),
              const SizedBox(width: 6),
            ],
            if (onTap != null) chev(context, size: 18),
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
        padding: const EdgeInsets.all(14),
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
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text)),
                  const SizedBox(height: 2),
                  Text(sub, style: TextStyle(fontSize: 14, color: p.mut)),
                ],
              ),
            ),
            chev(context, size: 18),
          ],
        ),
      ),
    );
  }
}

/// لون سطح الكارت على طريقة iOS حسب الثيم: أبيض في الفاتح، وأبيض شفاف في الداكن
Color iosSurfaceOf(Pal p) => p.text.computeLuminance() > 0.5
    ? const Color(0xFF1C1C1E)
    : Colors.white.withValues(alpha: .92);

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
      margin: const EdgeInsets.only(bottom: 14),
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
    return onTap == null ? box : PressScale(onTap: onTap, child: box);
  }
}

/// تأثير ضغط iOS: العنصر بيتصغر بخفة لحظة الضغط ويرجع بنعومة
class PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const PressScale({super.key, required this.child, this.onTap, this.scale = .96});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _down ? widget.scale : 1,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null || noAnim ? null : (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                widget.onTap!();
              },
        child: widget.child,
      ),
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
  final Widget body;
  const LargeTitlePage(
      {super.key,
      required this.title,
      this.trailing = const [],
      this.leading,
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
          SizedBox(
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
                      child: Text(widget.title,
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: p.text)),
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
                if (widget.trailing.isNotEmpty)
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
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 1 - _f,
              child: Opacity(
                opacity: 1 - _f,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: Text(widget.title,
                        style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: p.text)),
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
  const PressHighlight({super.key, required this.child, this.onTap});

  @override
  State<PressHighlight> createState() => _PressHighlightState();
}

class _PressHighlightState extends State<PressHighlight> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.lightImpact();
              widget.onTap!();
            },
      child: AnimatedContainer(
        duration: noAnim ? Duration.zero : const Duration(milliseconds: 120),
        color: _down ? p.text.withValues(alpha: .08) : Colors.transparent,
        child: widget.child,
      ),
    );
  }
}

/// ظهور العنصر بالتدريج (fade + انزلاق خفيف) بتأخير حسب ترتيبه
class FadeSlideIn extends StatefulWidget {
  final int index;
  final Widget child;
  const FadeSlideIn({super.key, required this.index, required this.child});

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void initState() {
    super.initState();
    if (noAnim) return;
    final delay = Duration(milliseconds: (widget.index < 8 ? widget.index : 8) * 55);
    Future.delayed(delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (noAnim) return widget.child;
    final curved = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, .06), end: Offset.zero).animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// قائمة عناصر بتظهر بالتدريج
List<Widget> staggerList(List<Widget> items) => [
      for (var i = 0; i < items.length; i++) FadeSlideIn(index: i, child: items[i]),
    ];

/// رقم بيعد من الصفر (أو من القيمة القديمة لو اتغيّرت) للقيمة الحالية في 600ms
/// بمنحنى ease-out. Stateful بجهاز تحكم خاص: بيعد أول ما الشاشة تتفتح أو لما
/// القيمة تتغيّر فعلًا، ومش بيعيد العد مع أي rebuild. (TweenAnimationBuilder
/// مش ينفع هنا: initState بتاعه بيساوي begin بـ end فمفيش عد من الصفر أصلًا.)
class CountUp extends StatefulWidget {
  final double value;
  final String Function(double) fmt;
  final TextStyle? style;
  const CountUp({super.key, required this.value, required this.fmt, this.style});

  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  double _from = 0;

  @override
  void initState() {
    super.initState();
    if (!noAnim) _c.forward();
  }

  @override
  void didUpdateWidget(CountUp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _from = oldWidget.value;
      if (!noAnim) _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // مفتاح إيقاف الحركة: الرقم النهائي على طول، من غير ما الكنترولر يشتغل
    if (noAnim) return Text(widget.fmt(widget.value), style: widget.style);
    final curved = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: curved,
      builder: (_, __) =>
          Text(widget.fmt(_from + (widget.value - _from) * curved.value), style: widget.style),
    );
  }
}

/// مفتاح تشغيل iOS: 51×31، أخضر لما يكون شغال، والزرار الأبيض بينزلق بنعومة
class IosSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  const IosSwitch({super.key, required this.value, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onChanged == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onChanged!(!value);
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 51,
        height: 31,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: value ? const Color(0xFF34C759) : const Color(0x33787880),
          borderRadius: BorderRadius.circular(16),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 27,
            height: 27,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2)),
              ],
            ),
          ),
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
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          RoundBtn(onTap: () => Navigator.of(context).pop(), child: chev(context, color: p.text)),
          Expanded(
            child: Center(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
            ),
          ),
          trailing ?? const SizedBox(width: 44),
        ],
      ),
    );
  }
}

/// زر رجوع iOS بسيط (سهم أزرق بدون دايرة) لـ LargeTitlePage.leading
class IosBackButton extends StatelessWidget {
  const IosBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).pop(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: BackChevron(color: a.acc[0]),
      ),
    );
  }
}

/// سهم الرجوع على طريقة iOS، بيتقلب تلقائياً في العربي
class BackChevron extends StatelessWidget {
  final Color color;
  const BackChevron({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Transform.flip(
      flipX: rtl,
      child: Icon(CupertinoIcons.back, color: color, size: 22),
    );
  }
}

/// شريط تقسيم iOS (Segmented Control): مسار رمادي وزرار أبيض متحرك للمختار
class IosSegment<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  const IosSegment({super.key, required this.items, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final dark = p.text.computeLuminance() > 0.5;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: dark ? const Color(0x33767680) : const Color(0x1F767680),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        children: [
          for (final it in items)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(it.$1);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: it.$1 == value
                        ? (dark ? const Color(0xFF636366) : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                    boxShadow: it.$1 == value
                        ? const [BoxShadow(color: Color(0x1F000000), blurRadius: 4, offset: Offset(0, 1))]
                        : null,
                  ),
                  child: Text(
                    it.$2,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: it.$1 == value ? FontWeight.w700 : FontWeight.w500,
                      color: p.text,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
