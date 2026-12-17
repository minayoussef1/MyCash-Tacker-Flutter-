import 'package:flutter/material.dart';

import '../core/logic/finance.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';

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
  });

  /// تحت كده المدة قصيرة: أسبوع. فوق كده الرقم بيتكلم لوحده.
  static const int shortRunwayDays = 7;

  String _n(num v) => hidden ? '••••' : fmtNum(v.round());

  /// سطر المتاح: رقم، ولو المدة قصيرة نفس السطر بيقول كام يوم تكفي.
  /// مفيش عنصر جديد ولا لون جديد — السطر بيقول الحقيقة بدل الرقم بس.
  String _availableLine(String Function(String) t, AppScope a) {
    final base = '${t('today_available')} ${_n(available)} $cur';
    final r = runway;
    if (hidden || r == null || r > shortRunwayDays || r < 0) return base;
    // المثنى في العربي مابياخدش رقم قبله: «يومين» مش «٢ يومين».
    final n = a.tr.isAr
        ? (r == 2 ? 'يومين' : arCount(r, 'يوم', 'يومين', 'أيام', 'يوم'))
        : '$r ${r == 1 ? 'day' : 'days'}';
    return '$base · ${t('today_runway').replaceFirst('{n}', n)}';
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final over = state == DailyState.ok && spentToday > daily;
    final overBy = over ? spentToday - daily : 0;

    // على أزرق مسطّح النص الأحمر مش مقروء، فالتعدّي بِل أحمر مصمت بنص أبيض
    // جنب الرقم — نفس الفصل اللوني اللي كان على التدرّج، بس بالشكل ده.
    final pill = over
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x8, vertical: Sp.x3),
            decoration: BoxDecoration(
              color: Sem.exp,
              borderRadius: BorderRadius.circular(Rd.s),
            ),
            child: Text('+${_n(overBy)}',
                // الأرقام لاتينية الاتجاه، فعلامة + تتكتب على الشمال
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                    fontSize: Fs.small,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          )
        : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x14, Sp.x16, Sp.x12),
      decoration: BoxDecoration(
        color: a.acc[0],
        borderRadius: BorderRadius.circular(Rd.xxl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            state == DailyState.short
                ? t('today_short')
                : state == DailyState.lastDay
                    ? t('today_last_day')
                    : t('today_can_spend'),
            style: const TextStyle(fontSize: Fs.p12_5, color: Color(0xD9FFFFFF)),
          ),
          const SizedBox(height: 2),
          if (state == DailyState.nothing)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.x4),
              child: Text(t('today_nothing'),
                  style: const TextStyle(
                      fontSize: Fs.p26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(state == DailyState.short ? _n(available) : _n(daily),
                    // السالب بيتقري من الشمال: ‎-650 مش 650-
                    textDirection: state == DailyState.short
                        ? TextDirection.ltr
                        : null,
                    style: const TextStyle(
                        fontSize: Fs.p44,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.0)),
                const SizedBox(width: 6),
                Text(cur,
                    style: const TextStyle(
                        fontSize: Fs.title,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
                if (pill != null) ...[const SizedBox(width: 10), pill],
              ],
            ),
          const SizedBox(height: 6),
          // الأوضح الأول: اللي اتصرف النهارده.
          Text('${t('today_spent')} ${_n(spentToday)} $cur',
              style: const TextStyle(
                  fontSize: Fs.sub,
                  fontWeight: FontWeight.w600,
                  color: Colors.white)),
          if (state != DailyState.short) ...[
            const SizedBox(height: 1),
            Text(_availableLine(t, a),
                style:
                    const TextStyle(fontSize: Fs.small, color: Color(0xB3FFFFFF))),
          ],
        ],
      ),
    );
  }
}
