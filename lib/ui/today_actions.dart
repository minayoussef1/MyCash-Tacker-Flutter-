import 'package:flutter/material.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'row_drop.dart';
import 'ios_list.dart' show PressHighlight;

/// سطر في قايمة النهارده.
class TodayEntry {
  final String id, title, time;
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
      this.type = '',
      this.onTap});
}

/// (379) حركات النهارده: خط زمني، سطر لكل حركة، بالترتيب الزمني.
///
/// مفيش أقسام ولا كروت: النقط والخط هما اللي بيقولوا «ده النهارده» بدل
/// عنوان قسم. والقايمة بتكبر من فوق، والمساحة الفاضية بتتلم فوق سطر الشهر.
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
    return Column(
      children: [
        for (var i = 0; i < entries.length; i++)
          // (402) السطر الجديد بيفتح مكانه وينزل فيه؛ اللي تحته بيتزحلق لوحده.
          // المفتاح بالمعرّف عشان حالة الحركة تفضل مع السطر نفسه مش مع مكانه.
          RowDrop(
            key: ValueKey('today|${entries[i].id}'),
            txId: entries[i].id,
            // (413) السطر بيتظلل عند الدوس زي أي صف قايمة في iOS.
            child: PressHighlight(
              onTap: entries[i].onTap,
              child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 22,
                    child: Column(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          margin: const EdgeInsets.only(top: Sp.x6),
                          decoration: BoxDecoration(
                              color: a.acc[0], shape: BoxShape.circle),
                        ),
                        if (i != entries.length - 1)
                          Expanded(child: Container(width: 1.5, color: p.line)),
                      ],
                    ),
                  ),
                  const SizedBox(width: Sp.x10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: Sp.x10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(entries[i].title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: Fs.body,
                                        fontWeight: FontWeight.w500,
                                        color: p.text)),
                                Text(entries[i].time,
                                    style: TextStyle(
                                        fontSize: Fs.small, color: p.mut)),
                              ],
                            ),
                          ),
                          Text(
                              // (402) اتجاه LTR للنص المالي: بيدي الإشارة
                              // مكانها شمال الأرقام بشكل حتمي، بدل ما نعتمد
                              // على قرار الـbidi في نص عربي.
                              textDirection: TextDirection.ltr,
                              hidden
                                  ? '••••'
                                  // (401) علامة واحدة: المصروف بسالب، والدخل
                                  // بموجب. ده تصحيح عيب، مش نسخة من الموك.
                                  // (402) الإشارة جوه تنسيق الرقم، مش ملزوقة
                                  // قبله، عشان ما تقفزش لآخر الرقم في العربي.
                                  : '${signedNum(entries[i].amount.round(), entries[i].type == 'expense' ? -1 : (entries[i].type == 'income' ? 1 : 0))} $cur',
                              style: TextStyle(
                                  fontSize: Fs.body,
                                  fontWeight: FontWeight.w600,
                                  color: p.text)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ),
      ],
    );
  }
}
