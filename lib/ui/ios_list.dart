import 'package:flutter/material.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/palette.dart';
import '../core/theme/app_scope.dart';
import 'kit.dart';

/// مجموعة صفوف على طريقة iOS Settings: كارت أبيض مستدير، وفاصل بيبدأ بعد الأيقونة.
class IosGroup extends StatelessWidget {
  final List<Widget> rows;
  const IosGroup({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final p = AppScope.of(context).pal;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: .08) : Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: .5, indent: 56, color: p.line),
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
  final Color? valueColor;
  final VoidCallback? onTap;
  const IosRow({
    super.key,
    required this.icon,
    required this.color,
    required this.label,
    this.value = '',
    this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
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
            if (value.isNotEmpty) ...[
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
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
    ? Colors.white.withValues(alpha: .08)
    : Colors.white.withValues(alpha: .92);

/// كارت iOS مستدير بدون زجاج (بديل GlassCard)
class IosCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  const IosCard({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }
}
