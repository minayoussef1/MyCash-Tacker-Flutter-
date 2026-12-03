import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/export/report_pdf.dart';
import '../core/logic/finance.dart';
import '../core/logic/report_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import '../core/storage/backup.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/fonts.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'widgets.dart';
import 'ios_feedback.dart';

const _catColors = <String, int>{
  'الديون': 0xFF8B5CF6,
  'أكل': 0xFF22C55E,
  'مواصلات': 0xFF818CF8,
  'فواتير': 0xFFF59E0B,
  'تسوق': 0xFFEC4899,
  'صحة': 0xFFEF4444,
  'ترفيه': 0xFF06B6D4,
  'تعليم': 0xFFA3E635,
  'أخرى': 0xFF94A3B8,
};
Color _catColor(String c) => Color(_catColors[c] ?? 0xFF94A3B8);

/// التقارير: ملخص + حسب البند + خلال الوقت + مقارنة الشهور + تحليل.
class ReportsScreen extends ConsumerStatefulWidget {
  final ValueChanged<int> onGo;
  const ReportsScreen({super.key, required this.onGo});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _mode = 'm';
  int _off = 0;
  String _sub = '';

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final s = d.settings;
    final cur = s.cur;
    final now = DateTime.now();
    final r = reportRange(_mode, _off, s.startDay, now, s.lang);
    final L = inRange(d.tx, r);
    final sm = sumsOf(L);
    String money(num v) => '${fmtNum(v.round())} $cur'.trim();

    final subTitles = {
      'cat': t('rep_cat'),
      'time': t(_mode == 'y' ? 'rep_time_m' : (_mode == 'q' ? 'rep_time_w' : 'rep_time_d')),
      'cmp': t('rep_cmp'),
      'ins': t('rep_ins'),
    };

    Widget body;
    if (_sub == 'cat') {
      body = _catBody(a, L, sm.expense, cur);
    } else if (_sub == 'time') {
      body = Column(children: [
        _Card(child: _BarsChart(bars: expenseBars(_mode, r, L))),
        const SizedBox(height: 12),
        _netWorth(a, d, now),
      ]);
    } else if (_sub == 'cmp') {
      body = _cmpBody(a, d, now);
    } else if (_sub == 'ins') {
      body = _insBody(a, L, cur);
    } else {
      body = Column(
        children: [
          IosGroup(rows: [
            IosRow(
              icon: CupertinoIcons.arrow_up_right,
              color: const Color(0xFF34C759),
              label: t('rep_income'),
              count: sm.income.toDouble(),
              countFmt: money,
              valueColor: Sem.inc,
              onTap: () => widget.onGo(2),
            ),
            IosRow(
              icon: CupertinoIcons.arrow_down_left,
              color: const Color(0xFFFF3B30),
              label: t('rep_expense'),
              count: sm.expense.toDouble(),
              countFmt: money,
              valueColor: Sem.exp,
              onTap: () => widget.onGo(2),
            ),
            IosRow(
              icon: CupertinoIcons.person_fill,
              color: const Color(0xFFAF52DE),
              label: t('rep_loans'),
              count: (sm.loan - sm.repay).toDouble(),
              countFmt: money,
              valueColor: Sem.loan,
            ),
            IosRow(
              icon: CupertinoIcons.creditcard_fill,
              color: const Color(0xFF007AFF),
              label: t('rep_left'),
              count: sm.bal.toDouble(),
              countFmt: money,
              valueColor: sm.bal >= 0 ? Sem.inc : Sem.exp,
            ),
          ]),
          IosGroup(rows: [
            IosRow(
              icon: CupertinoIcons.chart_pie_fill,
              color: const Color(0xFFFF9500),
              label: subTitles['cat']!,
              value: sm.expense > 0 ? money(sm.expense) : '',
              onTap: () => setState(() => _sub = 'cat'),
            ),
            IosRow(
              icon: CupertinoIcons.chart_bar_fill,
              color: const Color(0xFF5AC8FA),
              label: subTitles['time']!,
              onTap: () => setState(() => _sub = 'time'),
            ),
            IosRow(
              icon: CupertinoIcons.arrow_left_right,
              color: const Color(0xFF5856D6),
              label: subTitles['cmp']!,
              onTap: () => setState(() => _sub = 'cmp'),
            ),
            IosRow(
              icon: CupertinoIcons.lightbulb_fill,
              color: const Color(0xFF30B0C7),
              label: subTitles['ins']!,
              onTap: () => setState(() => _sub = 'ins'),
            ),
          ]),
        ],
      );
    }

    final bodyList = ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, dockBottomPad(context)),
      children: [
        if (_sub.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                RoundBtn(
                  onTap: () => setState(() => _sub = ''),
                  child: chev(context, color: p.text),
                ),
                Expanded(
                  child: Center(
                    child: Text(subTitles[_sub]!,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                  ),
                ),
                const SizedBox(width: 44),
              ],
            ),
          ),
        IosSegment<String>(
          value: _mode,
          onChanged: (v) => setState(() {
            _mode = v;
            _off = 0;
          }),
          items: [('m', t('rep_m')), ('q', t('rep_q')), ('y', t('rep_y'))],
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RoundBtn(
                  size: 46,
                  circle: false,
                  onTap: () => setState(() => _off--),
                  child: Icon(CupertinoIcons.chevron_left, color: p.text),
                ),
                Text(_mode == 'q' ? t('rep_q') : r.label,
                    style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
                RoundBtn(
                  size: 46,
                  circle: false,
                  onTap: () => setState(() => _off++),
                  child: Icon(CupertinoIcons.chevron_right, color: p.text),
                ),
              ],
            ),
          ),
        ),
        if (_sub.isEmpty) ..._perfCards(d, now, cur),
        body,
      ],
    );
    if (_sub.isNotEmpty) return bodyList; // صفحة فرعية: شريطها الحالي كما هو
    return LargeTitlePage(
      title: t('rep_title'),
      trailing: [
        RoundBtn(
          onTap: () => showShareSheet(context,
              name: 'mycash-report-${isoDay(DateTime.now())}.pdf',
              build: () => ReportPdf.month(d, a.tr, font: resolveFont(d.rest['font']))),
          child: Text('PDF',
              style: TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w800, color: a.acc[0])),
        ),
        const SizedBox(width: 8),
        RoundBtn(
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: Backup.exportCsv(d, a.tr)));
            if (context.mounted) {
              toast(context, t('bk_csv_copied'));
            }
          },
          child: AppIcon('bill', size: 22, color: a.acc[0]),
        ),
      ],
      body: bodyList,
    );
  }

  // ---------- حسب البند ----------
  Widget _catBody(AppScope a, List<Tx> L, num total, String cur) {
    final t = a.tr.t;
    final p = a.pal;
    final ent = expenseByCat(L);
    if (ent.isEmpty) {
      return _Card(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(t('rep_no_exp'), style: TextStyle(color: p.mut)),
          ),
        ),
      );
    }
    return _Card(
      child: Row(
        children: [
          SizedBox(
            width: 140,
            height: 140,
            child: CustomPaint(
              painter: _DonutPainter([for (final e in ent) (_catColor(e.key), (e.value / total).toDouble())]),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CountUp(
                        value: total.toDouble(),
                        fmt: (v) => fmtNum(v.round()),
                        style:
                            TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: p.text)),
                    Text(cur, style: TextStyle(fontSize: 11, color: p.mut)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              children: [
                for (final e in ent)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(color: _catColor(e.key), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(catLabel(e.key),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                        ),
                        Text(d2a('${(e.value / total * 100).round()}%'),
                            style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- صافي الثروة ----------
  Widget _netWorth(AppScope a, AppData d, DateTime now) {
    final t = a.tr.t;
    final p = a.pal;
    final pts = netWorthPoints(d, now);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('rep_networth'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 10),
          SizedBox(
            height: 120,
            child: CustomPaint(
              size: const Size(double.infinity, 120),
              painter: _LinePainter([for (final x in pts) x.$2.toDouble()], a.acc[0], p.line),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final x in pts)
                Text(monthName(x.$1, d.settings.lang),
                    style: TextStyle(fontSize: 10, color: p.mut)),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- مقارنة الشهور ----------
  Widget _cmpBody(AppScope a, AppData d, DateTime now) {
    final t = a.tr.t;
    final p = a.pal;
    if (d.tx.isEmpty) {
      return _Card(
        child: Center(child: Text(t('rep_no_data'), style: TextStyle(color: p.mut))),
      );
    }
    final data = monthCompare(d, now);
    final mx = data.fold<num>(1, (m, x) => math.max(m, math.max(x.income, x.expense)));
    const h = 96.0;
    Widget bar(num v, Color c, double o) => Container(
          width: 14,
          height: math.max(2.0, (v / mx * h).toDouble()),
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(
            color: c.withValues(alpha: o),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        );
    final cu = data[5], pr = data[4];
    final ch = pr.expense > 0 ? ((cu.expense - pr.expense) / pr.expense * 100).round() : null;
    return _Card(
      child: Column(
        children: [
          Row(
            children: [
              for (final x in data)
                Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: h,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            bar(x.income, Sem.inc, x.cur ? 1 : .65),
                            bar(x.expense, Sem.exp, x.cur ? 1 : .65),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(monthName(x.month, d.settings.lang),
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: x.cur ? FontWeight.w800 : FontWeight.w500,
                              color: x.cur ? p.text : p.mut)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(width: 10, height: 10, decoration: const BoxDecoration(color: Sem.inc, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(t('type_income'), style: TextStyle(color: p.mut, fontSize: 12)),
              const SizedBox(width: 14),
              Container(width: 10, height: 10, decoration: const BoxDecoration(color: Sem.exp, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(t('type_expense'), style: TextStyle(color: p.mut, fontSize: 12)),
            ],
          ),
          if (ch != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(t('rep_vs_prev'), style: TextStyle(color: p.mut, fontSize: 13)),
                Text(d2a('${ch > 0 ? '↑' : (ch < 0 ? '↓' : '')} ${ch.abs()}%'),
                    style: TextStyle(fontWeight: FontWeight.w800, color: ch > 0 ? Sem.exp : Sem.inc)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ---------- تحليل الأداء (182): الشهر مقارنة بعادة المستخدم ----------

  /// كروت «الشهر عامل إزاي»: بتوصّف سلوك الشهر مش مجرد إجماليات.
  List<Widget> _perfCards(AppData d, DateTime now, String cur) {
    final a = AppScope.of(context);
    final en = !a.tr.isAr;
    final s = d.settings;
    final out = <Widget>[];
    final cur0 = reportRange('m', 0, s.startDay, now, s.lang);
    final elapsed = now
            .difference(DateTime(cur0.s.year, cur0.s.month, cur0.s.day))
            .inDays +
        1;

    num expBetween(String si, String ei) {
      num v = 0;
      for (final x in d.tx) {
        if (x.type != 'expense') continue;
        if (x.date.compareTo(si) >= 0 && x.date.compareTo(ei) <= 0) v += x.amt;
      }
      return v;
    }

    // أ) أخف/أتقل من العادة: مصاريف نفس المدة المنقضية من آخر ٣ شهور
    if (elapsed >= 3) {
      final curExp = expBetween(cur0.si, cur0.ei);
      var prevSum = 0.0;
      var prevN = 0;
      for (var k = 1; k <= 3; k++) {
        final pr = reportRange('m', -k, s.startDay, now, s.lang);
        var e = pr.s.add(Duration(days: elapsed - 1));
        if (e.isAfter(pr.e)) e = pr.e;
        final v = expBetween(pr.si, isoDay(e));
        if (v > 0) {
          prevSum += v;
          prevN++;
        }
      }
      if (curExp > 0 && prevN > 0 && prevSum > 0) {
        final avg = prevSum / prevN;
        final ratio = curExp / avg;
        if (ratio <= 0.85 || ratio >= 1.15) {
          final light = ratio <= 0.85;
          final pct = ((ratio - 1) * 100).abs().round();
          out.add(_perfRow(
            icon: light
                ? CupertinoIcons.arrow_down_right
                : CupertinoIcons.arrow_up_right,
            color: light ? const Color(0xFF34C759) : const Color(0xFFFF9500),
            title: light
                ? (en
                    ? 'This month is lighter than your usual'
                    : 'الشهر ده أخف من عادتك')
                : (en
                    ? 'This month is heavier than your usual'
                    : 'الشهر ده أتقل من عادتك'),
            line: light
                ? (en
                    ? 'You have spent ${fmtNum(curExp)} $cur so far - about $pct% below your monthly average'
                    : 'مصاريفك ${fmtNum(curExp)} $cur لحد النهارده، أقل من متوسطك الشهري بحوالي ${d2a('$pct%')}')
                : (en
                    ? 'You have spent ${fmtNum(curExp)} $cur so far - about $pct% above your monthly average'
                    : 'مصاريفك ${fmtNum(curExp)} $cur لحد النهارده، أعلى من متوسطك الشهري بحوالي ${d2a('$pct%')}'),
          ));
        }
      }
    }

    // ب) فواتير ناقصة: كان بيسجلها في الشهرين اللي فاتوا والشهر ده لسه
    if (elapsed >= 5) {
      final hasNow = inRange(d.tx, cur0)
          .any((x) => x.type == 'expense' && x.cat == 'فواتير');
      if (!hasNow) {
        var prevHad = 0;
        for (var k = 1; k <= 2; k++) {
          final pr = reportRange('m', -k, s.startDay, now, s.lang);
          if (inRange(d.tx, pr)
              .any((x) => x.type == 'expense' && x.cat == 'فواتير')) {
            prevHad++;
          }
        }
        if (prevHad == 2) {
          out.add(_perfRow(
            icon: CupertinoIcons.bell_fill,
            color: const Color(0xFF30B0C7),
            title: en ? 'No bills added this month yet' : 'لسه مضفتش فواتير الشهر ده',
            line: en
                ? 'You logged bills in each of the last two months - if they are just late, no action needed'
                : 'بتسجلها كل شهر قبل كده، لو اتأجلت متعملش حاجة',
          ));
        }
      }
    }
    return out;
  }

  /// صف كارت الأداء: أيقونة ملوّنة + عنوان + سطر توضيحي (نفس ستايل كروت الملف).
  Widget _perfRow(
      {required IconData icon,
      required Color color,
      required String title,
      required String line}) {
    final p = AppScope.of(context).pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _Card(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 22, color: const Color(0xFFFFFFFF)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: p.text)),
                  const SizedBox(height: 3),
                  Text(line,
                      style: TextStyle(fontSize: 12.5, height: 1.4, color: p.mut)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- ملخص وتحليل ----------
  Widget _insBody(AppScope a, List<Tx> L, String cur) {
    final t = a.tr.t;
    final p = a.pal;
    final cats = expenseByCat(L);
    if (cats.isEmpty) {
      return _Card(
        child: Center(child: Text(t('rep_no_exp'), style: TextStyle(color: p.mut))),
      );
    }
    Widget line(String l, String v, {String? sub}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: l, style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                  if (sub != null) TextSpan(text: ' · $sub', style: TextStyle(color: p.mut, fontSize: 12)),
                ])),
              ),
              Text('$v $cur'.trim(), style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
            ],
          ),
        );
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('rep_sum_exp'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 6),
          for (final e in cats.take(3)) line(catLabel(e.key), fmtNum(e.value.round())),
          const SizedBox(height: 10),
          Text(t('rep_most'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 6),
          for (final it in topItems(L))
            line(it.name, fmtNum(it.v.round()),
                sub: t('rep_times').replaceFirst('{n}', '${it.n}')),
        ],
      ),
    );
  }
}

class _BarsChart extends StatelessWidget {
  final List<Bar> bars;
  const _BarsChart({required this.bars});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final mx = bars.fold<num>(1, (m, b) => math.max(m, b.v));
    final top = niceTop(mx);
    final ticks = [top, top * 2 / 3, top / 3, 0];
    final n = bars.length;
    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final v in ticks)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(fmtNum(v.round()), style: TextStyle(fontSize: 10, color: p.mut)),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < n; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: bars[i].v > 0
                                  ? math.max(0.02, (bars[i].v / top).clamp(0.0, 1.0).toDouble())
                                  : 0.0,
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(
                                  color: a.acc[0],
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 18,
                          child: Center(
                            child: Text(
                              (n <= 12 || i == 0 || (i + 1) % 5 == 0 || i == n - 1) ? bars[i].lab : '',
                              style: TextStyle(fontSize: 9, color: p.mut),
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<(Color, double)> parts;
  const _DonutPainter(this.parts);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 24.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    var start = -math.pi / 2;
    for (final (c, f) in parts) {
      final sweep = f * math.pi * 2;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.parts != parts;
}

class _LinePainter extends CustomPainter {
  final List<double> vals;
  final Color line, grid;
  const _LinePainter(this.vals, this.line, this.grid);

  @override
  void paint(Canvas canvas, Size size) {
    if (vals.length < 2) return;
    const pad = 10.0;
    final w = size.width, h = size.height;
    final mx = vals.fold<double>(1, math.max);
    final mn = vals.fold<double>(0, math.min);
    final span = (mx - mn) == 0 ? 1.0 : (mx - mn);
    double x(int i) => pad + i * (w - 2 * pad) / (vals.length - 1);
    double y(double v) => h - pad - ((v - mn) / span) * (h - 2 * pad);

    canvas.drawLine(Offset(pad, y(0)), Offset(w - pad, y(0)),
        Paint()..color = grid..strokeWidth = 1);

    final path = Path()..moveTo(x(0), y(vals[0]));
    for (var i = 1; i < vals.length; i++) {
      path.lineTo(x(i), y(vals[i]));
    }
    final fill = Path.from(path)
      ..lineTo(x(vals.length - 1), h - pad)
      ..lineTo(x(0), h - pad)
      ..close();
    canvas.drawPath(fill, Paint()..color = line.withValues(alpha: .15));
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < vals.length; i++) {
      canvas.drawCircle(Offset(x(i), y(vals[i])), 3.5, Paint()..color = line);
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) => old.vals != vals || old.line != line;
}

/// كارت iOS: أبيض مستدير بدون زجاج (بيتابع الوضع الفاتح/الداكن)
class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  const _Card({required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: .08) : Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }
}
