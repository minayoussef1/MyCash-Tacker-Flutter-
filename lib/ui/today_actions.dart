import 'package:flutter/cupertino.dart';

import '../core/models/cats.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'app_icons.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'row_drop.dart';
import 'ios_list.dart' show PressHighlight, iosSurfaceOf, cardRadiusOf;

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
class TodayEntries extends StatelessWidget {
  final List<TodayEntry> entries;
  final String cur;
  final bool hidden;
  final VoidCallback? onEmpty;

  const TodayEntries({
    super.key,
    required this.entries,
    required this.cur,
    this.hidden = false,
    this.onEmpty,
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
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(cardRadiusOf(p)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 64),
                child: Container(height: .5, color: p.line),
              ),
            RowDrop(
              key: ValueKey('today|${entries[i].id}'),
              txId: entries[i].id,
              child: PressHighlight(
                onTap: entries[i].onTap,
                child: SizedBox(
                  height: 60,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 16, end: 16),
                    child: Row(
                      children: [
                        // (500) مربّع ٤٠ بحواف ١٢٫٥ ممتلئ بلون الفئة، ورمز أبيض ١٩.
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Color(kCatColors[entries[i].cat] ?? 0xFF94A3B8),
                            borderRadius: BorderRadius.circular(12.5),
                          ),
                          child: Icon(
                              catGlyph(entries[i].cat) ?? CupertinoIcons.tag_fill,
                              size: 19,
                              color: CupertinoColors.white),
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
                                      fontSize: Fs.body,
                                      fontWeight: FontWeight.w600,
                                      color: p.text)),
                              const SizedBox(height: 2),
                              Text(
                                  entries[i].cat.isEmpty
                                      ? entries[i].time
                                      : '${entries[i].time} · ${catLabel(entries[i].cat)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: Fs.sub, color: p.mut)),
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
                                fontSize: Fs.body,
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
        ],
      ),
    );
  }
}
