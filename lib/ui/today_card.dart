import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';

import '../core/logic/finance.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import '../core/theme/display_prefs.dart';
import '../core/util/format.dart';
import 'motion.dart';

/// (379) كارت الرئيسية: الرقم اليومي — اللي يقدر يصرفه النهارده.
///
/// السطح أزرق مسطّح (تعبئة واحدة بلون التطبيق)، مش تدرّج: التدرّج هو الحاجة
/// الوحيدة في الشكل اللي بتقرا كتطبيق بنك مش كتطبيق من آبل، ومسطّحات آبل
/// المشبعة مسطّحة.
///
/// الترتيب مقصود: التسمية، الرقم، وبعده السطرين — و«صرفت النهارده» أوضح من
/// «المتاح» لأن دي اللي محتاجة تتقرا بلمحة، والتانية سياق.
///
/// القواعد: المتاح سالب → «مفيش حاجة النهارده» بالكلام مش صفر. آخر يوم في
/// الشهر → المتاح كله هو رقم النهارده (شوف [dailyAllowance]).
class TodayCard extends StatelessWidget {
  /// الرقم اليومي محسوب مسبقًا من [dailyAllowance].
  final num daily;
  final DailyState state;

  /// المصروف النهارده، والمتاح بعد الديون والفواتير.
  final num spentToday, available;

  /// العملة، وتخبية الأرقام (عين الهيدر).
  final String cur;
  final bool hidden;

  /// (392) ميزانية الشهر جوه الكارت: اللي اتصرف واللي دخل.
  final num monthSpent, monthIncome;

  /// (522) سطر ميزانية الشهر بيفتح الخطة. الكارت نفسه مش بيتداس.
  final VoidCallback? onPlanTap;

  /// (379) «يكفي كام يوم» — بيتحسب في الشاشة من المتاح ومتوسط الصرف،
  /// وبيظهر بس لما المدة تبقى قصيرة. مفيش رقم = مفيش كلام.
  final int? runway;

  const TodayCard({
    super.key,
    required this.daily,
    required this.state,
    required this.spentToday,
    required this.available,
    required this.cur,
    this.hidden = false,
    this.runway,
    this.monthSpent = 0,
    this.monthIncome = 0,
    this.onPlanTap,
  });

  /// تحت كده المدة قصيرة: أسبوع. فوق كده الرقم بيتكلم لوحده.
  static const int shortRunwayDays = 7;

  String _n(num v) => hidden ? '••••' : fmtNum(v.round());
  // (432) الرقم مع العملة: مخفي = «••••» لوحدها، من غير عملة، زي كل سطح.
  String _m(num v) => hidden ? kMask : '${fmtNum(v.round())} $cur';

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;

    // (385) الرقم الكبير = اللي فاضل له فعلًا يصرفه النهارده. كمية واحدة
    // وأربع تسميات، عشان الكارت ما يقولش حاجة ويناقضها بسطر تحته:
    //   عادي:        الميزانية اليومية − اللي اتصرف النهارده
    //   تعدّي:       نفس الرقم، سالب
    //   صفر بالظبط:  صفر
    //   شهر بعجز:    المتاح بتاع الشهر، سالب، تحت «المتاح»
    // البِل الأحمر (+218) اتشال: كان بيقول الحقيقة اللي المفروض يقولها
    // الرقم نفسه، وكان بيخلي الكارت يتناقض مع نفسه.
    final num remainingToday = daily - spentToday;
    final bool monthDeficit = state == DailyState.short;
    final num big = monthDeficit ? available : remainingToday;
    final bool over = !monthDeficit && remainingToday < 0;
    final bool done = !monthDeficit && remainingToday == 0;

    final label = hidden
        ? t('today_neutral')
        : monthDeficit
            ? t('today_short')
            : state == DailyState.lastDay
                ? t('today_last_day')
                : over
                    ? t('today_over')
                    : done
                        ? t('today_done')
                        : t('today_can_spend');

    // (402) الرقم في الخانة بيكتب نفسه لما يتغيّر؛ التسمية ثابتة حواليه.
    Widget cell(IconData icon, String label, num value) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: const Color(0xE6FFFFFF)),
            const SizedBox(width: 6),
            // (530) السطر مينفعش يتقص: عند ١٤٠٪ «صرفت النهارده: ٢٩٠ ج.م»
            // كان بيطلع «...». نفس حل الرقم الكبير فوق: FittedBox scaleDown،
            // فالسطر بيكبر مع الخط ويصغر لوحده بدل ما يتقطع.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: AnimNum(
                  value: value,
                  builder: (c, v) => Text('$label: ${_m(v)}',
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: Fs.p12_5, color: Color(0xF2FFFFFF))),
                ),
              ),
            ),
          ],
        );

    final pctMonth = monthIncome > 0
        ? (monthSpent / monthIncome).clamp(0.0, 1.0).toDouble()
        : 0.0;

    // (392) كارت اليوم زي المرجع اللي مينا بعته بالحرف: تسمية فوق يمين،
    // شيبان «المتبقي لليوم» فوق شمال، الرقم، صندوق شفاف فيه خانتين،
    // وسطر ميزانية الشهر مع شريط جواه الكارت.
    return Container(
      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x12, Sp.x16, Sp.x12),
      decoration: BoxDecoration(
        color: a.acc[0],
        borderRadius: BorderRadius.circular(Rd.xxl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // (392) التسمية بتلين عشان الشيبان يفضل في مكانه على أي عرض.
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: Fs.p12_5, color: Color(0xD9FFFFFF))),
              ),
              const SizedBox(width: Sp.x8),
              Flexible(
                child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: Sp.x8, vertical: 3),
                // (402) رجع ٣٩٢: الشيبان فوق سطح ملوّن دايمًا أفتح منه —
                // طبقة أبيض شفافة، مش سودة. الغامق بيتقري «مضغوط» أو «مقفول».
                // (393) كان غمّقه عشان التباين؛ القرار هنا إن الشكل الصح
                // أهم، والتباين مذكور في التقرير.
                decoration: BoxDecoration(
                  color: const Color(0x2EFFFFFF),
                  borderRadius: BorderRadius.circular(Rd.pill),
                ),
                child: Text(t('today_remaining'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // (402) وزن أثقل خطوة: النص أبيض على تعبئة فاتحة
                    // (3.38:1)، فالوزن بيساعد القراية من غير ما نغمّق الشيبان.
                    style: const TextStyle(
                        fontSize: Fs.p10_5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xF2FFFFFF))),
              ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                // (529) الـFittedBox بيلف الصف كله (الرقم + العملة) مش الرقم
                // لوحده: الـFittedBox مش بيبلّغ عن خط قاعدة، فكان بيخلّي
                // العملة تتحاذي على القاع. دلوقتي الصف جواه والاتنين على خط
                // قاعدة واحد، والتصغير عند الضيق لسه شغال على الاتنين.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      // (402) الرقم الكبير بيكتب نفسه من القديم للجديد في ٧٠٠ms.
                      // أول بناء: النهائي على طول، من غير عدّ من صفر.
                      AnimNum(
                          value: big,
                          builder: (c, v) => Text(_n(v),
                              textDirection: v < 0 ? TextDirection.ltr : null,
                              maxLines: 1,
                              style: const TextStyle(
                                  fontSize: Fs.p44,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1.0))),
                      if (!hidden) const SizedBox(width: 6),
                      if (!hidden)
                        Text(cur,
                            style: const TextStyle(
                                fontSize: Fs.title,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Sp.x8),
          // (529) الشيب الداخلي اتشال: صفوف نص عادية على نفس حرف الكارت،
          // زي صفوف iOS جوه كارت — مفيش صندوق جوه صندوق، والمسافة واحدة
          // مع باقي محتوى الكارت.
          Row(
            children: [
              Expanded(
                child: cell(CupertinoIcons.smallcircle_fill_circle,
                    t('today_spent'), spentToday),
              ),
              const SizedBox(width: Sp.x8),
              Expanded(
                child: cell(
                    CupertinoIcons.creditcard, t('today_available'), available),
              ),
            ],
          ),
          if (monthIncome > 0) ...[
            // (522) المسافة فوق السطر بتتصفّر لما السطر يبقى زرار: منطقة
            // الدوس ٤٤ بتملاها، فالكارت بيكبر بأقل قدر ممكن.
            SizedBox(height: onPlanTap == null ? Sp.x8 : 0),
            // (414) سطر ميزانية الشهر: المصروف بيتحرّك لما يتغيّر، والميزانية
            // ثابتة. القالب واحد والعدّاد بيدخل مكان {a} بس.
            Builder(builder: (context) {
              final parts = t('card_month_budget').split('{a}');
              final tail = parts.length > 1 ? parts[1].split('{b}') : <String>[];
              // (522) السطر كله منطقة دوس ٤٤، والسهم على الطرف بلون أبيض
              // خفيف — الكارت نفسه مش بيتداس، السطر بس.
              final line = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(parts.first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: Fs.p11_5, color: Color(0xD9FFFFFF))),
                  AnimNum(
                    value: monthSpent,
                    builder: (c, v) => Text(_m(v),
                        maxLines: 1,
                        style: const TextStyle(
                            fontSize: Fs.p11_5, color: Color(0xD9FFFFFF))),
                  ),
                  if (tail.length > 1)
                    Text(tail[1].replaceFirst('{b}', _m(monthIncome)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: Fs.p11_5, color: Color(0xD9FFFFFF))),
                ],
              );
              if (onPlanTap == null) return line;
              // (522) سلوت الشمال الفاضي — جاهز لبند تاني.
              const Widget leftSlot = SizedBox.shrink();
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onPlanTap,
                child: SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      // (522) السطر بقى سلوتين زي صفوف iOS:
                      // سلوت البداية (يمين في RTL): «ميزانية الشهر» — بيتداس.
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onPlanTap,
                        child: line,
                      ),
                      const SizedBox(width: Sp.x8),
                      // سلوت النهاية (الشمال): محجوز لبند تاني (مثال: «فاضل
                      // كام يوم»). فاضي دلوقتي لكنه بياخد مساحته فعلاً، فالسهم
                      // بيقعد على حرف الصف. لما يدخل بند: حطّه في [leftSlot]
                      // وهو بيقعد جنب السهم من غير أي تغيير تاني.
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: leftSlot,
                        ),
                      ),
                      Icon(CupertinoIcons.chevron_left,
                          size: 12, color: Colors.white.withValues(alpha: .55)),
                    ],
                  ),
                ),
              );
            }),
            SizedBox(height: onPlanTap == null ? 5 : 0),
            ClipRRect(
              borderRadius: BorderRadius.circular(Rd.pill),
              child: Stack(
                children: [
                  Container(height: 3, color: const Color(0x33FFFFFF)),
                  // (413) آبل بتحرّك تعبئة شريط التقدّم لما القيمة تتغيّر
                  // (UIProgressView بيعمل implicit animation على القيمة).
                  // هنا كمان: العرض بيتحرّك على توكن الحركة الواحد 350ms.
                  // أول بناء بيرسم النسبة النهائية على طول، والحركة بتحصل
                  // بس لما النسبة نفسها تتغيّر.
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: pctMonth),
                    duration: noAnim || motionOff(context)
                        ? Duration.zero
                        : Mot.dur,
                    curve: Mot.curve,
                    builder: (c, w, _) => FractionallySizedBox(
                      widthFactor: w,
                      child: Container(height: 3, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
