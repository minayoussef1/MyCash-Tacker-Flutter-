import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'export_sheet.dart';
import '../core/logic/finance.dart';
import '../core/logic/report_logic.dart' show monthName;
import '../core/models/cats.dart';
import '../core/security/app_lock.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'stack_menu.dart';
import '../core/theme/tokens.dart';
import 'ios_list.dart';

/// ملخص الشهر اللي فات. بيظهر لوحده أول ما الشهر الجديد يبدأ (مرة واحدة)،
/// وكمان من الإعدادات لو حبيت تشوفه في أي وقت.
void maybeMonthReport(BuildContext context, WidgetRef ref) {
  final d = ref.read(appProvider);
  if (!d.settings.done) return;
  if (d.rest['tourDone'] != true) return; // الجولة الأول
  if (lockOn(d)) return; // القفل بيتفتح الأول
  if (d.rest['monthRep'] == false) return;
  final now = DateTime.now();
  final per = periodOf(d.settings.startDay, now);
  if (d.rest['mrShown'] == per.si) return;
  final pv = periodOf(d.settings.startDay, now, -1);
  final has = d.tx.any(
      (x) => x.date.compareTo(pv.si) >= 0 && x.date.compareTo(pv.ei) <= 0);
  if (!has) return;
  ref.read(appProvider.notifier).setRest('mrShown', per.si);
  openMonthReport(context, per: pv);
}

Future<void> openMonthReport(BuildContext context, {Period? per}) =>
    showAppSheet(context, MonthReportSheet(per: per));

/// شيت ملخص الشهر: دخل/مصروف/المتبقي/أكبر بند + مقارنة بالشهر اللي قبله + PDF
class MonthReportSheet extends ConsumerWidget {
  final Period? per;
  const MonthReportSheet({super.key, this.per});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final now = DateTime.now();
    final r = per ?? periodOf(d.settings.startDay, now, -1);
    final cur = d.settings.cur;
    final L = [
      for (final x in d.tx)
        if (x.date.compareTo(r.si) >= 0 && x.date.compareTo(r.ei) <= 0) x
    ];
    final s = sumsOf(L);
    final prev = periodOf(d.settings.startDay, r.s.subtract(const Duration(days: 1)));
    final prevL = [
      for (final x in d.tx)
        if (x.date.compareTo(prev.si) >= 0 && x.date.compareTo(prev.ei) <= 0) x
    ];
    final pp = sumsOf(prevL);
    final label = '${monthName(r.s.month, d.settings.lang)} ${r.s.year}';

    final by = <String, num>{};
    for (final x in L) {
      if (x.type == 'expense') by[x.cat] = (by[x.cat] ?? 0) + x.base;
    }
    String topCat = '';
    num topVal = 0;
    by.forEach((k, v) {
      if (v > topVal) {
        topVal = v;
        topCat = k;
      }
    });
    final ch = pp.expense > 0
        ? ((s.expense - pp.expense) / pp.expense * 100).round()
        : null;

    Widget row(String label, String value, {Color? color, bool bold = false}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Expanded(
                child: Text(label, style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
              ),
              Text(value,
                  style: TextStyle(
                      fontSize: bold ? 15 : 14,
                      fontWeight: FontWeight.w800,
                      color: color ?? p.text)),
            ],
          ),
        );

    Widget btn(String label, VoidCallback f,
            {bool primary = true, IconData? icon}) => Padding(
          padding: const EdgeInsets.only(top: Sp.x8),
          child: PressDim(
            onTap: f,
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary ? a.acc[0] : p.inp,
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon,
                        size: 17,
                        color: primary ? Colors.white : p.text),
                    const SizedBox(width: 7),
                  ],
                  Text(label,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: Fs.bodyL,
                          color: primary ? Colors.white : p.text)),
                ],
              ),
            ),
          ),
        );

    Future<void> exportMonth() async {
      final curPer = periodOf(d.settings.startDay, now);
      final off = (r.s.year - curPer.s.year) * 12 + (r.s.month - curPer.s.month);
      // الشيت بيفضل مفتوح وشيت التصدير بيطلع فوقه (زي آيفون)
      await openExportSheet(context, d: d, tr: a.tr, off: off);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.chart_bar_alt_fill,
                  size: Fs.p18, color: p.text),
              const SizedBox(width: 7),
              Text(t('mr_title'),
                  style: TextStyle(
                      fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Center(
          child: Text(label, style: TextStyle(fontSize: Fs.sub, color: p.mut)),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x4),
          decoration: BoxDecoration(
            color: p.inp,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              if (L.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Sp.x14),
                  child: Text(t('mr_empty'),
                      style: TextStyle(color: p.mut, fontSize: Fs.bodyS)),
                )
              else ...[
                row(t('mr_income'), amtText(s.income, cur).trim(), color: incText(p)),
                Divider(height: 1, thickness: .5, color: p.line),
                row(t('mr_expense'), amtText(s.expense, cur).trim(), color: expText(p)),
                Divider(height: 1, thickness: .5, color: p.line),
                row(t('mr_left'), amtText(s.bal, cur).trim(),
                    color: s.bal >= 0 ? p.text : expText(p), bold: true),
                if (topCat.isNotEmpty) ...[
                  Divider(height: 1, thickness: .5, color: p.line),
                  row(catLabel(topCat),
                      amtText(topVal, cur).trim()),
                ],
              ],
            ],
          ),
        ),
        if (L.isNotEmpty && ch != null && ch != 0)
          Padding(
            padding: const EdgeInsets.only(top: Sp.x10),
            child: Text(
              d2a('${ch > 0 ? '↑ +$ch%' : '↓ ${ch.abs()}%'} ') +
                  '${t(ch > 0 ? 'mr_more' : 'mr_less')}',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: Fs.sub,
                  fontWeight: FontWeight.w700,
                  color: ch > 0 ? Sem.exp : Sem.inc),
            ),
          ),
        if (L.isNotEmpty) btn(t('mr_export'), exportMonth, icon: CupertinoIcons.share),
        // (310) P2-17: «إغلاق» زرار نصي رفيع تحت زرار التصدير، مش زرارين عريضين
        Padding(
          padding: const EdgeInsets.only(top: Sp.x4),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              height: 40,
              child: Center(
                child: Text(t('close'),
                    style: TextStyle(
                        fontSize: Fs.body,
                        fontWeight: FontWeight.w600,
                        color: p.mut)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
