import 'package:flutter/material.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import 'ios_list.dart';
import 'kit.dart';

/// (361) ترتيب جسم الرئيسية في مكان واحد.
///
/// قرار مينا (١٦ ديسمبر): الرئيسية = هيرو واحد + قايمة مجمّعة (لوحة ١ في
/// شيت الموك). الأقسام نفسها معرّفة هنا كبيانات، فتبديل الترتيب أو تحويل
/// «بلوكات الشهر» لشكل شبكة الودجتس (لوحة ٣) بيبقى تعديل على [kHomeLayout]
/// أو على [_MetricTile] — من غير أي لمس للبيانات ولا للهيرو ولا للدوك.
enum HomeSectionKind {
  /// شبكة ٢×٢ من بلوكات الأرقام.
  tiles,

  /// صفوف iOS مجمّعة (أيقونة مربعة + سهم).
  rows,
}

class HomeSectionSpec {
  final String titleKey;
  final HomeSectionKind kind;
  final List<String> items;
  const HomeSectionSpec(this.titleKey, this.kind, this.items);
}

/// (361) ترتيب الأقسام من فوق لتحت، وترتيب العناصر جوه القسم من اليمين
/// لليسار (RTL). العنصر اللي مش موجود في [HomeSections.metrics] بيتشال
/// لوحده، فالحالة الفاضية مش محتاجة كود هنا.
/// (378) الترتيب اللي مينا اختاره واعتمده: «نظرة سريعة» (الأيام والدخل)،
/// بعدها «الجاي» (الفاتورة الجاية لوحدها بسطرها وتاريخها)، بعدها «أرقام»
/// (الديون، ملخص الأسبوع، توقع آخر الشهر). الأرقام صفوف مش بلوكات.
const kHomeLayout = <HomeSectionSpec>[
  HomeSectionSpec('quick_look', HomeSectionKind.rows, ['days', 'income']),
  HomeSectionSpec('home_next', HomeSectionKind.rows, ['upcoming']),
  HomeSectionSpec('home_numbers', HomeSectionKind.rows,
      ['debts', 'week', 'forecast']),
];

/// رقم واحد في الرئيسية: التسمية والقيمة من الحالة الحقيقية، وسطر الشرح
/// اختياري (بيتعرض تحت القيمة في البلوك، ومش بيتعرض في الصف).
class HomeMetric {
  final String key;
  final String label;
  final String value;

  /// سطر تحت القيمة في البلوك (مثال: «فاتورة النت · 19»).
  final String? caption;
  final IconData icon;
  final Color color;
  final Color? valueColor;
  final VoidCallback? onTap;

  const HomeMetric(
    this.key,
    this.label,
    this.value,
    this.icon,
    this.color, {
    this.caption,
    this.valueColor,
    this.onTap,
  });
}

/// بترندر أقسام [kHomeLayout] من الأرقام اللي الشاشة بتحسبها.
class HomeSections extends StatelessWidget {
  final List<HomeMetric> metrics;
  const HomeSections({super.key, required this.metrics});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final byKey = {for (final m in metrics) m.key: m};
    final out = <Widget>[];
    for (final sec in kHomeLayout) {
      final items = [
        for (final k in sec.items)
          if (byKey[k] != null) byKey[k]!
      ];
      if (items.isEmpty) continue;
      if (out.isNotEmpty) out.add(const SizedBox(height: Sp.x20));
      out.add(Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Text(a.tr.t(sec.titleKey),
            style: TextStyle(
                fontSize: Fs.sub,
                fontWeight: FontWeight.w600,
                color: a.pal.mut)),
      ));
      out.add(sec.kind == HomeSectionKind.tiles
          ? _grid(items)
          : IosGroup(
              rows: [for (final m in items) _MetricRow(m)],
              dividerIndent: 52,
            ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out);
  }

  /// ٢×٢: صفوف من بلوكين بنفس العرض.
  Widget _grid(List<HomeMetric> ms) {
    final rows = <Widget>[];
    for (var i = 0; i < ms.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: Sp.x12));
      final pair = ms.sublist(i, i + 2 > ms.length ? ms.length : i + 2);
      // الارتفاع من أطول بلوك في الصف (IntrinsicHeight) — مش رقم ثابت،
      // فمفيش قص لو الخط كبر أو سطر الشرح طال.
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var j = 0; j < 2; j++) ...[
              if (j > 0) const SizedBox(width: Sp.x12),
              Expanded(
                  child: j < pair.length ? _MetricTile(pair[j]) : const SizedBox()),
            ],
          ],
        ),
      ));
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}

/// بلوك رقم: تسمية، قيمة، وسطر شرح اختياري.
class _MetricTile extends StatelessWidget {
  final HomeMetric m;
  const _MetricTile(this.m);

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return PressHighlight(
      key: ValueKey('home-tile-${m.key}'),
      onTap: m.onTap,
      child: Container(
        padding: const EdgeInsets.all(Sp.x14),
        decoration: BoxDecoration(
          // (361) نفس سطح وحواف كارت iOS: بيتبع صبغة الكارت والسلايدر
          // والوضع الداكن، بدل أبيض ثابت.
          color: iosSurfaceOf(p),
          borderRadius: BorderRadius.circular(cardRadiusOf(p)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: .05),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(m.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: Fs.sub, fontWeight: FontWeight.w600, color: p.mut)),
            const SizedBox(height: Sp.x10),
            Text(m.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: Fs.big,
                    fontWeight: FontWeight.w800,
                    color: m.valueColor ?? p.text)),
            if (m.caption != null) ...[
              const SizedBox(height: Sp.x2),
              Text(m.caption!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: Fs.cap, color: p.mut)),
            ],
          ],
        ),
      ),
    );
  }
}

/// صف مجمّع: أيقونة مربعة ملوّنة، تسمية، قيمة، وسهم.
class _MetricRow extends StatelessWidget {
  final HomeMetric m;
  const _MetricRow(this.m);

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return PressHighlight(
      key: ValueKey('home-row-${m.key}'),
      onTap: m.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
        child: Row(
          children: [
            Container(
              width: Sp.x28,
              height: Sp.x28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: m.color, borderRadius: BorderRadius.circular(Rd.xs)),
              child: Icon(m.icon, size: 16, color: Colors.white),
            ),
            const SizedBox(width: Sp.x12),
            Expanded(
              // (378) سطر الشرح تحت التسمية في الصف كمان، مش في البلوك بس:
              // صف «الجاي» لازم يقول اسم الفاتورة وتحتها تاريخها.
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(m.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.bodyS,
                          fontWeight: FontWeight.w600,
                          color: p.text)),
                  if (m.caption != null && m.caption!.isNotEmpty)
                    Text(m.caption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: Fs.cap, color: p.mut)),
                ],
              ),
            ),
            if (m.value.isNotEmpty)
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 190),
                child: Text(m.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: Fs.sub, color: m.valueColor ?? p.mut)),
              ),
            if (m.onTap != null) ...[
              const SizedBox(width: 6),
              chev(context, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}
