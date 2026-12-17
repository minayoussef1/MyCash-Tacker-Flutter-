import 'package:flutter/material.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import 'ios_list.dart' show iosSurfaceOf;
import '../core/util/format.dart';

/// (379) إجراءين متساويين فوق الدوك: «اتكلم» و«اكتب».
///
/// نفس الطول ونفس العرض ونفس الوزن. الفرق الوحيد هو التعبئة: الصوت بلون
/// الأكسنت، والكتابة كارت أبيض بحد رفيع. الكتابة مش المسار الأقل شأنًا،
/// وحد ما يقدرش يتكلم في اللحظة دي مايتحسّش بيها.
class TodayActions extends StatelessWidget {
  final VoidCallback onSpeak, onWrite;
  const TodayActions(
      {super.key, required this.onSpeak, required this.onWrite});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;

    Widget btn({
      required String label,
      required String icon,
      required bool primary,
      required VoidCallback onTap,
    }) =>
        Expanded(
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: primary ? a.acc[0] : iosSurfaceOf(p),
                borderRadius: BorderRadius.circular(Rd.l),
                border: primary ? null : Border.all(color: p.line),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(icon,
                      size: 19,
                      color: primary ? Colors.white : p.text,
                      stroke: 2.0),
                  const SizedBox(width: 8),
                  Text(label,
                      style: TextStyle(
                          fontSize: Fs.body,
                          fontWeight: FontWeight.w700,
                          color: primary ? Colors.white : p.text)),
                ],
              ),
            ),
          ),
        );

    return Row(
      children: [
        btn(
            label: t('today_speak'),
            icon: 'mic',
            primary: true,
            onTap: onSpeak),
        const SizedBox(width: Sp.x12),
        btn(
            label: t('today_write'),
            icon: 'edit',
            primary: false,
            onTap: onWrite),
      ],
    );
  }
}

/// سطر في قايمة النهارده.
class TodayEntry {
  final String id, title, time;
  final num amount;
  const TodayEntry(
      {required this.id,
      required this.title,
      required this.time,
      required this.amount});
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
          IntrinsicHeight(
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
                        Expanded(
                            child: Container(width: 1.5, color: p.line)),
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
                            hidden
                                ? '••••'
                                : '${fmtNum(entries[i].amount.round())} $cur',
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
      ],
    );
  }
}
