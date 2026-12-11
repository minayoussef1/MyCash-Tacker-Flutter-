import 'dart:math' as math;
import '../core/theme/tokens.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/finance.dart';
import '../core/logic/report_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'export_sheet.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'widgets.dart';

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

  /// (253) اتجاه السحب: 1 = الشهر الأقدم جاي من اليمين
  int _dir = 1;

  String get _lKey => 'l$_mode|$_off';
  String get _bKey => 'b$_mode|$_off';

  void _go(int d) {
    setState(() {
      _dir = d;
      _off += d;
    });
  }

  void _swipe(DragEndDetails e) {
    final v = e.primaryVelocity ?? 0;
    if (v < -180) {
      _go(1); // سحب لشمال = الشهر اللي فات
    } else if (v > 180) {
      _go(-1);
    }
  }

  /// (253) الشهر الجديد بييجي من ناحية والقديم بيخرج من الناحية التانية
  Widget _slideFx(String curKey, Widget child, Animation<double> anim) {
    final isIn = child.key == ValueKey<String>(curKey);
    final dx = (isIn ? _dir : -_dir).toDouble();
    final pos = isIn
        ? Tween<Offset>(begin: Offset(dx, 0), end: Offset.zero).animate(anim)
        : Tween<Offset>(begin: Offset.zero, end: Offset(dx, 0)).animate(anim);
    return SlideTransition(
        position: pos, child: FadeTransition(opacity: anim, child: child));
  }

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
    // (271) العملات: الأرقام فوق كلها بالعملة الأساسية، وبنقول بأي سعر
    // اتحوّلت، ولو فيه عمليات من غير سعر بنقول إنها مش داخلة في الأرقام.
    final fxUsed = <String>{};
    var fxSkip = 0;
    for (final x in L) {
      if (x.cur.isEmpty) continue;
      if (rateOf(d, x.cur) > 0) {
        fxUsed.add(x.cur);
      } else {
        fxSkip++;
      }
    }
    final fxLine = <String>[
      if (fxUsed.isNotEmpty)
        t('rep_fx').replaceFirst(
            '{x}',
            fxUsed.map((c) => '${d2a(rateOf(d, c))} $cur/$c').join(' · ')),
      if (fxSkip > 0) t('rep_fx_skip').replaceFirst('{n}', d2a(fxSkip)),
    ];

    final subTitles = {
      'cat': t('rep_cat'),
      'time': t(_mode == 'y' ? 'rep_time_m' : (_mode == 'q' ? 'rep_time_w' : 'rep_time_d')),
      'cmp': t('rep_cmp'),
      'ins': t('rep_ins'),
      'payee': t('rep_payee'),
      'tag': t('rep_tag'),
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
    } else if (_sub == 'payee') {
      body = _groupBody(a, expenseByPayee(L), sm.expense, cur, t('rep_no_payee'));
    } else if (_sub == 'tag') {
      body = _groupBody(a, expenseByTag(L), sm.expense, cur, t('rep_no_tag'));
    } else {
      body = Column(
        children: [
          // (268) السنة: اتجاه 12 شهر قبل الأرقام
          if (_mode == 'y') ...[
            _yearCard(a, d, r, cur),
            const SizedBox(height: 12),
          ],
          IosGroup(rows: [
            IosRow(
              icon: CupertinoIcons.arrow_up_right,
              color: const Color(0xFF34C759),
              label: t('rep_income'),
              count: sm.income.toDouble(),
              countFmt: money,
              valueColor: incText(p),
              onTap: () => widget.onGo(2),
            ),
            IosRow(
              icon: CupertinoIcons.arrow_down_left,
              color: const Color(0xFFFF3B30),
              label: t('rep_expense'),
              count: sm.expense.toDouble(),
              countFmt: money,
              valueColor: expText(p),
              onTap: () => widget.onGo(2),
            ),
            IosRow(
              icon: CupertinoIcons.person_fill,
              color: const Color(0xFFAF52DE),
              label: t('rep_loans'),
              count: (sm.loan - sm.repay).toDouble(),
              countFmt: money,
              valueColor: p.text,
            ),
            IosRow(
              icon: CupertinoIcons.creditcard_fill,
              color: const Color(0xFF007AFF),
              label: t('rep_left'),
              count: sm.bal.toDouble(),
              countFmt: money,
              valueColor: sm.bal >= 0 ? incText(p) : expText(p),
            ),
          ]),
          if (fxLine.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in fxLine)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(line,
                          style: TextStyle(fontSize: 11.5, color: p.mut)),
                    ),
                ],
              ),
            ),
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
            // (268) تجميع بالمكان والتاجر أو بالوسم
            IosRow(
              icon: CupertinoIcons.briefcase_fill,
              color: const Color(0xFF8E8E93),
              label: subTitles['payee']!,
              onTap: () => setState(() => _sub = 'payee'),
            ),
            IosRow(
              icon: CupertinoIcons.tag_fill,
              color: const Color(0xFF34C759),
              label: subTitles['tag']!,
              onTap: () => setState(() => _sub = 'tag'),
            ),
          ]),
        ],
      );
    }

    final bodyList = GestureDetector(
      // (253) سحب أفقي بين الشهور من غير ما يلمس الأسهم
      onHorizontalDragEnd: _swipe,
      child: ListView(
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
                        style: TextStyle(fontSize: Fs.titleL, fontWeight: FontWeight.w800, color: p.text)),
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
                  onTap: () => _go(-1),
                  child: Icon(CupertinoIcons.chevron_left,
                      color: p.text, semanticLabel: t('a11y_prev')),
                ),
                AnimatedSwitcher(
                  duration: Duration(milliseconds: noAnim ? 0 : 280),
                  transitionBuilder: (c, an) => _slideFx(_lKey, c, an),
                  child: Text(_mode == 'q' ? t('rep_q') : r.label,
                      key: ValueKey<String>(_lKey),
                      style: TextStyle(
                          fontWeight: FontWeight.w800, color: p.text)),
                ),
                RoundBtn(
                  size: 46,
                  circle: false,
                  onTap: () => _go(1),
                  child: Icon(CupertinoIcons.chevron_right,
                      color: p.text, semanticLabel: t('a11y_next')),
                ),
              ],
            ),
          ),
        ),
        if (_sub.isEmpty) ..._perfCards(d, now, cur),
        AnimatedSwitcher(
          duration: Duration(milliseconds: noAnim ? 0 : 280),
          transitionBuilder: (c, an) => _slideFx(_bKey, c, an),
          layoutBuilder: (cur0, prev) => Stack(
            alignment: AlignmentDirectional.topStart,
            children: [...prev, if (cur0 != null) cur0],
          ),
          child: KeyedSubtree(key: ValueKey<String>(_bKey), child: body),
        ),
        ],
      ),
    );
    if (_sub.isNotEmpty) return bodyList; // صفحة فرعية: شريطها الحالي كما هو
    return LargeTitlePage(
      title: t('rep_title'),
      trailing: [
        // (258) كارت الملف بيطلع من الزرار ده بالظبط
        Builder(builder: (btn) {
          return RoundBtn(
            onTap: () {
              final box = btn.findRenderObject() as RenderBox?;
              openExportSheet(
                context,
                d: d,
                tr: a.tr,
                from: box != null && box.hasSize
                    ? box.localToGlobal(Offset.zero) & box.size
                    : null,
              );
            },
            child: Text(t('export_btn'),
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: a.acc[0])),
          );
        }),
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
            child: _DonutTap(
              parts: [
                for (final e in ent)
                  (_catColor(e.key), (e.value / total).toDouble())
              ],
              values: [for (final e in ent) e.value],
              labels: [for (final e in ent) catLabel(e.key)],
              total: total,
              cur: cur,
              valueStyle: TextStyle(
                  fontWeight: FontWeight.w800, fontSize: Fs.bodyL, color: p.text),
              curStyle: TextStyle(fontSize: Fs.cap, color: p.mut),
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
                        CountUp(
                            value: (e.value / total * 100),
                            fmt: (v) => d2a('${v.round()}%'),
                            style: TextStyle(
                                fontWeight: FontWeight.w800, color: p.text)),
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

  /// (268) قايمة تجميع بسيطة: اسم، مبلغ، ونسبة من المصروف الكلي.
  Widget _groupBody(AppScope a, List<MapEntry<String, num>> ent, num total,
      String cur, String emptyName) {
    final t = a.tr.t;
    final p = a.pal;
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
    final mx = ent.first.value;
    return _Card(
      child: Column(
        children: [
          for (final e in ent)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            e.key.isEmpty ? emptyName : e.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: e.key.isEmpty ? p.mut : p.text)),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: Container(
                            height: 5,
                            width: (mx <= 0 ? 0 : 160 * (e.value / mx))
                                .clamp(2, 160)
                                .toDouble(),
                            color: a.acc[0].withValues(alpha: .55),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${fmtNum(e.value)} $cur',
                          style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: p.text)),
                      if (total > 0)
                        Text('${d2a('${(e.value / total * 100).round()}')}%',
                            style: TextStyle(fontSize: 11.5, color: p.mut)),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// (268) السنة كلها: 12 شهر، دخل ومصروف جانب لجانب، والمجموع تحت.
  Widget _yearCard(AppScope a, AppData d, ReportRange r, String cur) {
    final t = a.tr.t;
    final p = a.pal;
    final year = r.s.year;
    final tr = yearTrend(d.tx, year);
    num mx = 1;
    num inc = 0, exp = 0;
    for (final m in tr) {
      mx = math.max(mx, math.max(m.income, m.expense));
      inc += m.income;
      exp += m.expense;
    }
    const green = Color(0xFF34C759);
    const red = Color(0xFFFF3B30);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(t('rep_year'),
                  style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              const Spacer(),
              Text('$year',
                  style: TextStyle(fontSize: Fs.sub, color: p.mut)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 118,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final m in tr)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 5,
                                height: 4 + 84 * (m.income / mx),
                                decoration: BoxDecoration(
                                  color: green,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Container(
                                width: 5,
                                height: 4 + 84 * (m.expense / mx),
                                decoration: BoxDecoration(
                                  color: red,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(d2a('${m.m}'),
                              style: TextStyle(fontSize: 9.5, color: p.mut)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: green, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text(t('rep_trend_in'),
                  style: TextStyle(fontSize: 11.5, color: p.mut)),
              const SizedBox(width: 12),
              Container(
                  width: 8,
                  height: 8,
                  decoration:
                      const BoxDecoration(color: red, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text(t('rep_trend_out'),
                  style: TextStyle(fontSize: 11.5, color: p.mut)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('${fmtNum(inc)} $cur',
                  style: const TextStyle(
                      fontSize: Fs.bodyS,
                      fontWeight: FontWeight.w800,
                      color: green)),
              const Spacer(),
              Text('${fmtNum(exp)} $cur',
                  style: const TextStyle(
                      fontSize: Fs.bodyS,
                      fontWeight: FontWeight.w800,
                      color: red)),
            ],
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
      // (276) حالة فاضية حقيقية بدل سطر رمادي في كارت فاضي
      return _Card(
        child: EmptyState(
          a: a,
          icon: CupertinoIcons.chart_bar,
          title: t('rep_no_data'),
          sub: t('rep_no_data_sub'),
        ),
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
              Text(t('type_income'), style: TextStyle(color: p.mut, fontSize: Fs.small)),
              const SizedBox(width: 14),
              Container(width: 10, height: 10, decoration: const BoxDecoration(color: Sem.exp, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(t('type_expense'), style: TextStyle(color: p.mut, fontSize: Fs.small)),
            ],
          ),
          if (ch != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(t('rep_vs_prev'), style: TextStyle(color: p.mut, fontSize: Fs.sub)),
                Text(d2a('${ch > 0 ? '↑' : (ch < 0 ? '↓' : '')} ${ch.abs()}%'),
                    style: TextStyle(fontWeight: FontWeight.w800, color: ch > 0 ? expText(p) : incText(p))),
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
        if (x.date.compareTo(si) < 0 || x.date.compareTo(ei) > 0) continue;
        final b = baseOrNull(x);
        if (b != null) v += b;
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
                  color: color, borderRadius: BorderRadius.circular(Rd.m)),
              child: Icon(icon, size: 22, color: const Color(0xFFFFFFFF)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: Fs.bodyL,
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
                  if (sub != null) TextSpan(text: ' · $sub', style: TextStyle(color: p.mut, fontSize: Fs.small)),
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

class _BarsChart extends StatefulWidget {
  final List<Bar> bars;
  const _BarsChart({required this.bars});

  @override
  State<_BarsChart> createState() => _BarsChartState();
}

/// (251) الأعمدة بتبدأ من الصفر كل مرة الشهر يتغيّر: أول فريم بتنزل لقاعدتها،
/// وبعدين كل عمود بيطلع لطوله الحقيقي في ٤٥٠ مللي، واحد ورا التاني بفرق ٤٠
/// مللي. إيقاف الحركة = الأعمدة كاملة على طول.
class _BarsChartState extends State<_BarsChart>
    with SingleTickerProviderStateMixin {
  static const int _grow = 450, _gap = 40;
  late final AnimationController _c = AnimationController(vsync: this)
    ..duration = _dur(widget.bars.length);
  late String _sig = _signature(widget.bars);

  Duration _dur(int n) =>
      Duration(milliseconds: _grow + _gap * (n > 1 ? n - 1 : 0));

  static String _signature(List<Bar> b) =>
      b.map((x) => '${x.lab}:${x.v}').join('|');

  @override
  void initState() {
    super.initState();
    if (!noAnim) _c.forward();
  }

  @override
  void didUpdateWidget(covariant _BarsChart old) {
    super.didUpdateWidget(old);
    final s = _signature(widget.bars);
    if (s != _sig) {
      _sig = s;
      _c.duration = _dur(widget.bars.length);
      if (noAnim) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// نسبة ظهور العمود i دلوقتي (٠ = على القاعدة، ١ = طوله الكامل)
  double _at(int i) {
    if (noAnim) return 1;
    final total = _dur(widget.bars.length).inMilliseconds;
    final ms = _c.value * total - i * _gap;
    final f = (ms / _grow).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(f);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final bars = widget.bars;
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
            child: AnimatedBuilder(
              animation: _c,
              builder: (ctx, _) => Row(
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
                                    ? math.max(0.02,
                                            (bars[i].v / top).clamp(0.0, 1.0).toDouble()) *
                                        _at(i)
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
          ),
        ],
      ),
    );
  }
}

/// (253) الدونات: بيرسم أقواسه في ٧٠٠ مللي بعد ما الشهر يستقر، ولو دوست على
/// قوس بيكبر شوية ويلف لحد ما يبقى فوق، وقيمته تظهر في النص.
class _DonutTap extends StatefulWidget {
  final List<(Color, double)> parts;
  final List<num> values;
  final List<String> labels;
  final num total;
  final String cur;
  final TextStyle valueStyle, curStyle;
  const _DonutTap({
    required this.parts,
    required this.values,
    required this.labels,
    required this.total,
    required this.cur,
    required this.valueStyle,
    required this.curStyle,
  });

  @override
  State<_DonutTap> createState() => _DonutTapState();
}

class _DonutTapState extends State<_DonutTap> with TickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
      vsync: this, duration: Duration(milliseconds: noAnim ? 0 : 700));
  late final AnimationController _sel = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: noAnim ? 0 : 300),
      value: 1);
  int? _i;
  double _rotFrom = 0;

  @override
  void initState() {
    super.initState();
    if (noAnim) {
      _draw.value = 1;
    } else {
      // الأقواس بتبدأ ترسم بعد ما الشهر يستقر في مكانه
      Future<void>.delayed(const Duration(milliseconds: 260), () {
        if (mounted) _draw.forward();
      });
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    _sel.dispose();
    super.dispose();
  }

  double _target() {
    final i = _i;
    if (i == null) return 0;
    var acc = 0.0;
    for (var k = 0; k < i && k < widget.parts.length; k++) {
      acc += widget.parts[k].$2;
    }
    return -acc * 2 * math.pi;
  }

  double get _rot {
    final st = Curves.easeOutCubic.transform(_sel.value);
    return _rotFrom + (_target() - _rotFrom) * st;
  }

  void _pick(int? i) {
    _rotFrom = _rot;
    setState(() => _i = i);
    if (noAnim) {
      _sel.value = 1;
    } else {
      _sel.forward(from: 0);
    }
  }

  void _hit(Offset p, Size s) {
    final v = p - Offset(s.width / 2, s.height / 2);
    if (v.distance < s.shortestSide * .21) {
      if (_i != null) _pick(null); // دوسة في النص بترجّع الإجمالي
      return;
    }
    var a = math.atan2(v.dy, v.dx) + math.pi / 2 - _rot;
    a = a % (2 * math.pi);
    if (a < 0) a += 2 * math.pi;
    var acc = 0.0;
    for (var k = 0; k < widget.parts.length; k++) {
      final sweep = widget.parts[k].$2 * 2 * math.pi;
      if (a >= acc && a < acc + sweep) {
        _pick(_i == k ? null : k);
        return;
      }
      acc += sweep;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sel = _i;
    final v = (sel != null && sel < widget.values.length)
        ? widget.values[sel]
        : null;
    final lab =
        (sel != null && sel < widget.labels.length) ? widget.labels[sel] : null;
    return LayoutBuilder(
      builder: (ctx, cons) {
        final size = cons.biggest;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _hit(d.localPosition, size),
          child: AnimatedBuilder(
            animation: Listenable.merge([_draw, _sel]),
            builder: (_, __) => CustomPaint(
              painter: _DonutPainter(
                widget.parts,
                Curves.easeOutCubic.transform(_draw.value),
                sel,
                Curves.easeOutCubic.transform(_sel.value),
                _rot,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (v == null)
                      CountUp(
                          value: widget.total.toDouble(),
                          fmt: (x) => fmtNum(x.round()),
                          style: widget.valueStyle)
                    else
                      Text(fmtNum(v.round()), style: widget.valueStyle),
                    if (lab != null)
                      Text(lab,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: widget.curStyle),
                    Text(widget.cur, style: widget.curStyle),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<(Color, double)> parts;
  final double t; // 0 = لسه بيبدأ … 1 = مكتمل
  final int? sel;
  final double selT;
  final double rot;
  const _DonutPainter(this.parts, this.t, this.sel, this.selT, this.rot);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 24.0;
    var start = -math.pi / 2 + rot;
    for (var i = 0; i < parts.length; i++) {
      final (c, f) = parts[i];
      final sweep = f * math.pi * 2 * t.clamp(0.0, 1.0);
      if (sweep <= 0) continue;
      final on = i == sel;
      final grow = on ? 3.0 * selT : 0.0;
      final rect = (Offset.zero & size).deflate(stroke / 2 - grow);
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + (on ? 2.0 * selT : 0),
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.parts != parts ||
      old.t != t ||
      old.sel != sel ||
      old.selT != selT ||
      old.rot != rot;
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
        color: dark ? Colors.white.withValues(alpha: .08) : Colors.white,
        borderRadius: BorderRadius.circular(Rd.l),
        // (244) حد 1px في الفاتح زي باقي الكروت
        border: dark ? null : Border.all(color: kCardLine, width: 1),
      ),
      child: child,
    );
  }
}
