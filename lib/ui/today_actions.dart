import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors;

import '../core/models/cats.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'app_icons.dart';
import 'home_skin.dart';
import 'ill_icons.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'row_drop.dart';
import 'ios_list.dart' show PressHighlight;

/// سطر في قايمة النهارده.
class TodayEntry {
  final String id, title, time;

  /// (499) الفئة — بتحدد أيقونة الصف ولونها والسطر التاني («٩:٤٠ ص · أكل»).
  final String cat;
  final num amount;

  /// (401) نوع الحركة: بيحدد الإشارة على المبلغ. فاضي = من غير إشارة.
  final String type;

  /// (402) الدوس على السطر بيفتح تفاصيل العملية. السطر اللي مش وراه عملية
  /// بييجي من غير onTap، فمابيبانش قابل للدوس.
  final VoidCallback? onTap;
  const TodayEntry(
      {required this.id,
      required this.title,
      required this.time,
      required this.amount,
      this.cat = '',
      this.type = '',
      this.onTap});
}

/// (379) حركات النهارده: سطر لكل حركة، بالترتيب الزمني.
///
/// (499) الشكل بقى صفوف iOS عادية (زي Wallet): كارت واحد، أيقونة الفئة في
/// دايرة على اليمين، الاسم فوق والسطر التاني رمادي صغير (الوقت · الفئة)،
/// والمبلغ على الشمال بلون الإشارة، وفاصل رفيع بيبدأ بعد الأيقونة.
/// اللي اتشال: النقطة الملوّنة والخط الرأسي اللي كانوا بيعملوا شكل timeline —
/// آبل مابتعملش كده في قوايم الحركات.
/// (529be) فئة المعاملة → أيقونتها المصوّرة.
IllKind? catIll(String cat) => switch (cat) {
      kCatTransport => IllKind.car,
      kCatFood => IllKind.food,
      'transfer' => IllKind.transfer,
      _ => null,
    };

class TodayEntries extends StatelessWidget {
  final List<TodayEntry> entries;
  final String cur;
  final bool hidden;
  final VoidCallback? onEmpty;

  /// (529bc) عنوان القسم بيتحط جوه الكارت، فوق أول صف.
  final Widget? head;

  const TodayEntries({
    super.key,
    required this.entries,
    required this.cur,
    this.hidden = false,
    this.onEmpty,
    this.head,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: Sp.x18),
        child: Text(t('today_empty'),
            style: TextStyle(fontSize: Fs.sub, color: p.mut)),
      );
    }
    // (499) كارت واحد بصفوف عادية + فواصل بتقف بعد الأيقونة.
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Skin.surface,
        borderRadius: BorderRadius.circular(Rd.xxl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          if (head != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                  Sp.x16, Sp.x16, Sp.x16, Sp.x8),
              child: head,
            ),
          for (var i = 0; i < entries.length; i++) ...[
            // (533) الفاصل بيتزح ١٦ لتحت: القايمة بتتقص عند حرف
            // الكومبوزر، فلو الفاصل فضل عند حرف الصف كان هيبان خط رفيع
            // فوق الكومبوزر وبعده أبيض. كده الفاصل والصفحة اللي بعده
            // تحت الحرف خالص، والصف الأول ليه ١٦ أبيض تحته زي صفوف
            // المحافظ بالحرف.
            if (i > 0)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                    start: Sp.x16 + 30 + Sp.x12, end: Sp.x16,
                    top: Sp.x12, bottom: Sp.x4),
                child: Container(
                    height: 1 / MediaQuery.of(context).devicePixelRatio,
                    color: Colors.black.withValues(alpha: .09)),
              ),
            RowDrop(
              key: ValueKey('today|${entries[i].id}'),
              txId: entries[i].id,
              child: PressHighlight(
                onTap: entries[i].onTap,
                child: ConstrainedBox(
                  // (491) minHeight ٤٤: الصف بيكبر مع النص بدل ما يعمل
                  // overflow عند ١٣٠٪، ومساحة الدوس مش بتقل عن ٤٤.
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Sp.x16, vertical: Sp.x4),
                    child: Row(
                      children: [
                        // (500) مربّع ٤٠ بحواف ١٢٫٥ ممتلئ بلون الفئة، ورمز أبيض ١٩.
                        // (529bc) زي المرجع: تايل ملوّن فاتح والرمز بلون
                        // الفئة نفسه، مش مربّع مشبع برمز أبيض.
                        // (529be) تايل ٤٤ زي صف المحافظ.
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: catIll(entries[i].cat) != null
                                ? illTile(catIll(entries[i].cat)!)
                                : Color(kCatTints[entries[i].cat] ?? 0xFF8E8E93)
                                    .withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(Rd.xs),
                          ),
                          // (529be) الأيقونة المصوّرة للفئة لو ليها واحدة.
                          child: catIll(entries[i].cat) != null
                              ? IllIcon(catIll(entries[i].cat)!, size: 18)
                              : Icon(
                                  catGlyph(entries[i].cat) ??
                                      CupertinoIcons.tag_fill,
                                  size: 17,
                                  color: Color(kCatTints[entries[i].cat] ??
                                      0xFF8E8E93)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(entries[i].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: Fs.bodyL,
                                      fontWeight: FontWeight.w500,
                                      color: p.text)),
                              const SizedBox(height: 2),
                              Text(
                                  // (529bc) الترتيب زي المرجع: الفئة الأول
                                  // وبعدها الوقت.
                                  entries[i].cat.isEmpty
                                      ? entries[i].time
                                      : '${catLabel(entries[i].cat)} · ${entries[i].time}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: Fs.cap, color: p.mut)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                            // (402) اتجاه LTR للنص المالي: بيدي الإشارة
                            // مكانها شمال الأرقام بشكل حتمي، بدل ما نعتمد
                            // على قرار الـbidi في نص عربي.
                            textDirection: TextDirection.ltr,
                            hidden
                                ? '••••'
                                // (401) علامة واحدة: المصروف بسالب، والدخل
                                // بموجب. ده تصحيح عيب، مش نسخة من الموك.
                                : '${signedNum(entries[i].amount.round(), entries[i].type == 'expense' ? -1 : (entries[i].type == 'income' ? 1 : 0))} $cur',
                            style: TextStyle(
                                fontSize: Fs.bodyL,
                                fontWeight: FontWeight.w600,
                                color: entries[i].type == 'income'
                                    ? incText(p)
                                    : (entries[i].type == 'expense'
                                        ? expText(p)
                                        : p.text))),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          // (490) آخر صف على ١٦ من حرف الكارت السفلي.
          const SizedBox(height: Sp.x16),
        ],
      ),
    );
  }
}
