import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/models/models.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/palette.dart';
import 'ios_list.dart';
import '../core/theme/tokens.dart';

/// ستاك على طريقة إشعارات iOS: أول صف ظاهر ككارت، والباقي مزحوم وراه وبيبان
/// منه شرايط رفيعة تحت، وآخر شريط بيقول كام واحد كمان.
/// ضغطة على الستاك = الصفوف كلها تفتح زي المجموعة العادية،
/// وفي الآخر سهم صغير بيرجّعها ستاك تاني.
class StackGroup extends StatefulWidget {
  /// الصفوف بترتيبها؛ أول واحد هو اللي بيظهر في الستاك المقفول
  final List<Widget> rows;

  /// نص شريط "كام واحد كمان" (لو null بنعرض شريط فاضي)
  final String? moreLabel;

  /// مسافة تحت المجموعة، نفس مسافة IosGroup
  final double bottomGap;

  /// الصف الأول كارت جاهز من صاحب القائمة، مش بنلفّه في كارت تاني
  final bool bare;

  /// المسافة الفاضية تحت الكارت الأمامي (margin الكارت) عشان الشرايط
  /// تبدأ من حافة الكارت الحقيقية مش من حافة الصندوق
  final double frontInset;

  /// نصف قطر الشرايط اللي ورا
  final double bandRadius;

  /// لون الشرايط (افتراضي زي سطح IosGroup)
  final Color? bandColor;

  final bool initiallyOpen;
  final ValueChanged<bool>? onChanged;

  const StackGroup({
    super.key,
    required this.rows,
    this.moreLabel,
    this.bottomGap = 14,
    this.bare = false,
    this.frontInset = 0,
    this.bandRadius = 14,
    this.bandColor,
    this.initiallyOpen = false,
    this.onChanged,
  });

  @override
  State<StackGroup> createState() => _StackGroupState();
}

class _StackGroupState extends State<StackGroup> {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _open = widget.initiallyOpen;
  }

  void _toggle() {
    setState(() => _open = !_open);
    widget.onChanged?.call(_open);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.rows.isEmpty) return const SizedBox.shrink();

    final a = AppScope.of(context);
    final dark = a.pal.brightness == Brightness.dark;
    final low = a.perf == Perf.low;
    final p = a.pal;
    final surface = dark ? Colors.white.withValues(alpha: .08) : Colors.white;
    final bandFill =
        widget.bandColor ?? (dark ? Colors.white.withValues(alpha: .06) : Colors.white.withValues(alpha: .72));

    // صف واحد: مفيش ستاك
    if (widget.rows.length == 1) {
      return widget.bare
          ? widget.rows.first
          : _card(surface, dark, low, widget.rows.first, bottomGap: widget.bottomGap);
    }

    // خيار المظهر: الكومات مفتوحة دايمًا، قايمة عادية من غير شريط ولا سهم
    if (stackOpen) return IosGroup(rows: widget.rows);

    final extra = widget.rows.length - 1;
    final bandH = low ? 6.0 : 8.0;
    final inset = low ? 5.0 : 7.0;
    final showText = extra >= 2 && widget.moreLabel != null;
    final textH = low ? 22.0 : 26.0;
    final deepH = showText ? textH : bandH;
    final peek = bandH + (extra >= 2 ? deepH : 0) - widget.frontInset;
    final rad = BorderRadius.circular(widget.bandRadius);

    final front = widget.bare
        ? widget.rows.first
        : _card(surface, dark, low, widget.rows.first, bottomGap: 0);

    final collapsed = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: Padding(
        padding: EdgeInsets.only(bottom: (peek < 0 ? 0.0 : peek) + widget.bottomGap),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // أعمق كارت (شريط رفيع، أو شريط فيه "كام واحد كمان")
            if (extra >= 2)
              Positioned(
                top: 0,
                left: inset * 2,
                right: inset * 2,
                bottom: -(bandH + deepH - widget.frontInset),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: bandFill, borderRadius: rad),
                  child: showText
                      ? Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: EdgeInsets.only(bottom: low ? Sp.x4 : Sp.x6),
                            child: Text(
                              widget.moreLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: Fs.small,
                                fontWeight: FontWeight.w600,
                                color: p.mut,
                              ),
                            ),
                          ),
                        )
                      : null,
                ),
              ),
            // الكارت اللي قبله
            Positioned(
              top: 0,
              left: inset,
              right: inset,
              bottom: -(bandH - widget.frontInset),
              child: DecoratedBox(
                decoration: BoxDecoration(color: bandFill, borderRadius: rad),
              ),
            ),
            // الكارت الأمامي + طبقة ضغط فوقه عشان أي ضغطة تفتح الستاك
            Stack(
              children: [
                front,
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _toggle,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    final expanded = IosGroup(
      rows: [
        ...widget.rows,
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Center(
              child: Icon(CupertinoIcons.chevron_up, size: 16, color: p.mut),
            ),
          ),
        ),
      ],
    );

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: _open ? expanded : collapsed,
    );
  }

  /// كارت الصف الأمامي (نفس سطح IosGroup)
  Widget _card(Color surface, bool dark, bool low, Widget child, {required double bottomGap}) {
    const r = BorderRadius.all(Radius.circular(Rd.l));
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: r,
          // (244) حد 1px في الفاتح زي باقي الكروت
          border: dark ? null : Border.all(color: kCardLine, width: 1),
          boxShadow: low
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? .30 : .07),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: child,
      ),
    );
  }
}
