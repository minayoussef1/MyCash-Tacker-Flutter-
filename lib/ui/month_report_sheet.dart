import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/export/report_pdf.dart';
import '../core/logic/finance.dart';
import '../core/logic/report_logic.dart' show monthName;
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/security/app_lock.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/fonts.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'stack_menu.dart';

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
      if (x.type == 'expense') by[x.cat] = (by[x.cat] ?? 0) + x.amt;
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
                child: Text(label, style: TextStyle(fontSize: 14, color: p.mut)),
              ),
              Text(value,
                  style: TextStyle(
                      fontSize: bold ? 15 : 14,
                      fontWeight: FontWeight.w800,
                      color: color ?? p.text)),
            ],
          ),
        );

    Widget btn(String label, VoidCallback f, {bool primary = true}) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GestureDetector(
            onTap: f,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: primary ? LinearGradient(colors: a.acc) : null,
                color: primary ? null : p.inp,
                borderRadius: BorderRadius.circular(16),
                border: primary ? null : Border.all(color: p.line),
              ),
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: primary ? Colors.white : p.text)),
            ),
          ),
        );

    Future<void> exportPdf() async {
      final sm = ScaffoldMessenger.of(context);
      final curPer = periodOf(d.settings.startDay, now);
      final off = (r.s.year - curPer.s.year) * 12 + (r.s.month - curPer.s.month);
      Navigator.pop(context);
      sm.showSnackBar(SnackBar(content: Text(t('pdf_busy'))));
      try {
        final bytes =
            await ReportPdf.month(d, a.tr, font: resolveFont(d.rest['font']), off: off);
        final ok = await ReportPdf.save(
            bytes, 'mycash-report-${isoDay(DateTime.now())}.pdf');
        sm.showSnackBar(SnackBar(content: Text(t(ok ? 'pdf_saved' : 'pdf_err'))));
      } catch (_) {
        sm.showSnackBar(SnackBar(content: Text(t('pdf_err'))));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text('📊 ${t('mr_title')}',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 2),
        Center(
          child: Text(label, style: TextStyle(fontSize: 13, color: p.mut)),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: p.inp,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.line),
          ),
          child: Column(
            children: [
              if (L.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(t('mr_empty'),
                      style: TextStyle(color: p.mut, fontSize: 14)),
                )
              else ...[
                row(t('mr_income'), '${fmtNum(s.income)} $cur'.trim(), color: Sem.inc),
                Divider(height: 1, thickness: .5, color: p.line),
                row(t('mr_expense'), '${fmtNum(s.expense)} $cur'.trim(), color: Sem.exp),
                Divider(height: 1, thickness: .5, color: p.line),
                row(t('mr_left'), '${fmtNum(s.bal)} $cur'.trim(),
                    color: s.bal >= 0 ? p.text : Sem.exp, bold: true),
                if (topCat.isNotEmpty) ...[
                  Divider(height: 1, thickness: .5, color: p.line),
                  row('${catIcon(topCat)} ${catLabel(topCat)}',
                      '${fmtNum(topVal)} $cur'.trim()),
                ],
              ],
            ],
          ),
        ),
        if (L.isNotEmpty && ch != null && ch != 0)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              '${ch > 0 ? '↑ +$ch%' : '↓ ${ch.abs()}%'} '
              '${t(ch > 0 ? 'mr_more' : 'mr_less')}',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: ch > 0 ? Sem.exp : Sem.inc),
            ),
          ),
        if (L.isNotEmpty) btn('📄 ${t('mr_pdf')}', exportPdf),
        btn(t('close'), () => Navigator.pop(context), primary: false),
      ],
    );
  }
}
