import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'widgets.dart';

/// سهم الصف/الرجوع: في RTL بيشاور ناحية البداية (زي التطبيق القديم)
Widget chev(BuildContext c, {Color? color, double size = 22}) => Icon(
      Directionality.of(c) == TextDirection.rtl
          ? CupertinoIcons.chevron_right
          : CupertinoIcons.chevron_left,
      size: size,
      color: color ?? AppScope.of(c).pal.mut,
    );

/// بيخلي آخر محتوى فوق الدوك العائم: ارتفاع الشريط (78) + هامشه السفلي (8) + حافة نظام التشغيل + 16
/// (231) المساحة تحت آخر عنصر في أي ليستة عشان الدوك العائم ما يغطيهوش.
/// الأرقام لازم تتبع dock.dart: 64 (ارتفاع الشريط) + 10 (هدوم فوقه) +
/// الهامش السفلي (8 مع إنست النظام، 28 من غيره) + 16 تنفّس.
/// (244) بقيت بنفس معادلة الدوك بالظبط (dock.dart: insetB > 0 ? 8 : 28)
/// بدل viewPadding، عشان الاتنين ما يختلفوش على جهاز إنست الدوك صفر
/// والحافة النظامية مش صفر — الفرق ده كان بيخلي آخر 4px من الليستة تحت الدوك.
double dockBottomPad(BuildContext c) {
  final inset = MediaQuery.of(c).padding.bottom;
  final bottomPad = inset > 0 ? 8.0 : 28.0; // نفس _refBottom / _refBottomNoInset
  return inset + bottomPad + 74 + 16; // 74 = _refBarH 64 + 10
}

/// زرار دايري أبيض بحدود (رجوع، التنقل بين الشهور)
class RoundBtn extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double size;
  final bool circle;
  const RoundBtn({super.key, required this.child, this.onTap, this.size = 44, this.circle = true});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: (p.text.computeLuminance() > 0.5 ? Colors.white.withValues(alpha: .08) : Colors.white),
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(16),
          border: Border.all(color: p.line),
          boxShadow: [BoxShadow(color: p.shadowColor, blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: child,
      ),
    );
  }
}

/// مربع أيقونة بخلفية لون التمييز الفاتح (زي صفوف الإعدادات)
class TileIcon extends StatelessWidget {
  final String name;
  final double size;
  const TileIcon(this.name, {super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: a.acc[0].withValues(alpha: .12),
        borderRadius: BorderRadius.circular(size * .3),
      ),
      child: name == 'mic'
          ? PngIcon('mic', size: size * .62, color: a.acc[0])
          : AppIcon(name, size: size * .58, color: a.acc[0]),
    );
  }
}

/// صف قايمة: أيقونة + عنوان + قيمة + سهم
class ListRow extends StatelessWidget {
  final String icon, label;
  final String value;
  final bool tile;
  final Color? valueColor;
  final VoidCallback? onTap;
  const ListRow({
    super.key,
    required this.icon,
    required this.label,
    this.value = '',
    this.tile = true,
    this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: tile ? 13 : 16),
        child: Row(
          children: [
            tile ? TileIcon(icon) : AppIcon(icon, size: 26, color: a.acc[0]),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: p.text)),
            ),
            if (value.isNotEmpty)
              Flexible(
                child: Text(value,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600, color: valueColor ?? p.mut)),
              ),
            if (onTap != null) ...[const SizedBox(width: 4), chev(context)],
          ],
        ),
      ),
    );
  }
}

/// مجموعة صفوف في كارت واحد بخطوط فاصلة
class MenuGroup extends StatelessWidget {
  final List<Widget> rows;
  const MenuGroup({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: GlassCard(
        radius: 25,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: p.line),
              rows[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// أزرار اختيار على طريقة iOS: حاوية رمادي والمختار أبيض بظل
class Seg2<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  const Seg2({super.key, required this.items, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final bg = (p.brightness == Brightness.light && !p.glassy) ? const Color(0xFFECEEF3) : p.inp;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
      child: Row(
        children: [
          for (final it in items)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(it.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 42,
                  alignment: Alignment.center,
                  decoration: it.$1 == value
                      ? BoxDecoration(
                          color: (p.text.computeLuminance() > 0.5 ? Colors.white.withValues(alpha: .08) : Colors.white),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(color: p.shadowColor, blurRadius: 6, offset: const Offset(0, 2))],
                        )
                      : null,
                  child: Text(it.$2,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: it.$1 == value ? p.text : p.mut)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}


/// مفتاح تشغيل/إيقاف بنفس شكل القديم
class Sw2 extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const Sw2({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    // (290) نفس حكاية IosSwitch: الحالة لازم تتقرا.
    return Semantics(
      toggled: value,
      child: GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 54,
        height: 32,
        padding: const EdgeInsets.all(3),
        alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        decoration: BoxDecoration(
          color: value ? a.acc[0] : const Color(0xFFD9DCE3),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .2), blurRadius: 4, offset: const Offset(0, 1))],
          ),
        ),
      ),
    ),
    );
  }
}
