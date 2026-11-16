import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/commit_logic.dart';
import '../core/logic/debt_logic.dart';
import '../core/logic/finance.dart';
import '../core/logic/home_prefs.dart';
import '../core/logic/plan_logic.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/css_color.dart';
import '../core/util/format.dart';
import 'commit_pages.dart';
import 'debts_screen.dart';
import 'home_extras.dart';
import 'plan_screen.dart';
import 'reminders_screen.dart';
import 'stack_menu.dart';
import 'tx_row.dart';
import 'wallets_screen.dart';

const _grad = <String, List<int>>{
  'd': [0xFF3B82F6, 0xFF6366F1],
  'y': [0xFF0EA5E9, 0xFF38BDF8],
  't': [0xFF84CC16, 0xFF22C55E],
  'i': [0xFF10B981, 0xFF06B6D4],
  'e': [0xFFF43F5E, 0xFFFB7185],
  'l': [0xFF8B5CF6, 0xFFA78BFA],
  'v': [0xFFF59E0B, 0xFFF97316],
  'b': [0xFFF97316, 0xFFFB923C],
};

class _Stat {
  final String k, label, value, hint;
  final IconData icon;
  final VoidCallback? onTap;
  const _Stat(this.k, this.icon, this.label, this.value, this.hint, [this.onTap]);
}

/// الرئيسية: ترحيب + كارت الرصيد + ستاكين + آخر العمليات.
/// الضغط المطوّل على الكارت أو الستاك = قايمة التخصيص.
class HomeScreen extends ConsumerWidget {
  final ValueChanged<int> onGo;
  const HomeScreen({super.key, required this.onGo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final s = d.settings;
    final cur = s.cur;
    final now = DateTime.now();
    final prefs = HomePrefs.from(d.rest);

    final per = periodOf(s.startDay, now);
    final L = [
      for (final x in d.tx)
        if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
    ];
    final sm = sumsOf(L);
    final plan = PlanData.from(d.rest);
    final unpaid = [for (final b in plan.bills) if (!billPaid(b, L)) b];
    final billsDue = unpaid.fold<num>(0, (v, b) => v + b.amt) +
        gamDueNow(CommitData.from(d.rest).gams, d.tx, now);
    final loansTotal = sumRem(openOf('loan', d.tx));
    final debtOut = sumRem(openOf('borrow', d.tx));
    final savedTotal =
        plan.goals.fold<num>(0, (v, g) => v + goalSaved(g, d.tx));
    final left = daysLeftIn(per, now);
    final total = totalBalance(d, sm);
    final opens = d.wallets.fold<num>(0, (v, w) => v + w.open);
    final base = d.wallets.isEmpty ? sm.bal : sm.bal + opens;
    final adj = base - billsDue - debtOut;
    final daily = (adj < 0 ? 0 : adj) / left;
    final pct = sm.income > 0 ? (sm.expense / sm.income * 100).round() : 0;
    final pcol = pct < 60
        ? const Color(0xFF22C55E)
        : (pct < 85 ? const Color(0xFFF59E0B) : const Color(0xFFEF4444));

    num paidTithe = 0;
    for (final x in L) {
      if (x.type == 'expense' && (x.cat == 'عشور' || x.cat == 'زكاة')) {
        paidTithe += x.amt;
      }
    }
    final titheDue = math.max<num>(0, sm.income * s.tithe / 100 - paidTithe);
    String money(num v) => '${fmtNum(v.round())} $cur'.trim();
    final recent = [...L]..sort((x, y) => y.t.compareTo(x.t));

    final all = <String, _Stat>{
      'd': _Stat('d', Icons.calendar_today_rounded, t('days_left'),
          '$left ${t('days_unit')}', t('until_end')),
      'y': _Stat('y', Icons.savings_rounded, t('daily_avail'), money(daily),
          t('approx_daily')),
      if (plan.goals.isNotEmpty)
        'v': _Stat('v', Icons.flag_rounded, t('savings'), money(savedTotal),
            t('from_goals').replaceFirst('{n}', '${plan.goals.length}'),
            () => openPlan(context)),
      if (s.tithe > 0)
        't': _Stat('t', Icons.favorite_rounded, t('tithe'), money(titheDue),
            '${s.tithe.toInt()}% ${t('of_income')}'),
      'i': _Stat('i', Icons.trending_up_rounded, t('total_income'),
          money(sm.income), t('tap_details'), () => onGo(2)),
      'e': _Stat('e', Icons.trending_down_rounded, t('total_expense'),
          money(sm.expense), t('tap_details'), () => onGo(2)),
      'l': _Stat('l', Icons.person_rounded, t('loans_due'),
          money(loansTotal), t('tap_details'), () => openDebts(context)),
      if (unpaid.isNotEmpty)
        'b': _Stat('b', Icons.receipt_long_rounded, t('unpaid_bills'),
            money(billsDue), t('n_bills').replaceFirst('{n}', '${unpaid.length}'),
            () => openPlan(context)),
    };
    final names = {for (final e in all.entries) e.key: e.value.label};
    const defaults = [
      ['d', 'y', 'v', 't'],
      ['i', 'e', 'l', 'b'],
    ];

    List<(int, _Stat)> resolve(int sid) {
      final out = <(int, _Stat)>[];
      for (var i = 0; i < defaults[sid].length; i++) {
        final k = (prefs.sw['$sid:$i'] as String?) ?? defaults[sid][i];
        final st = all[k];
        if (st == null || prefs.hid.containsKey('$sid:$k')) continue;
        out.add((i, st));
      }
      return out;
    }

    Map<String, String> colsOf(int sid) => {
          for (final e in prefs.col.entries)
            if (e.key.startsWith('$sid:')) e.key.substring('$sid:'.length): '${e.value}'
        };

    final heroGrad = parseCssGradient(prefs.heroCol);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () => onGo(3),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: a.acc),
                ),
                child: const Icon(Icons.person_rounded, color: Colors.white),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${now.hour < 12 ? t('greet_morning') : t('greet_hello')}، '
                    '${s.name.isEmpty ? t('friend') : s.name} 👋',
                    style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800, color: p.text),
                  ),
                  Text(longDate(now, s.lang),
                      style: TextStyle(fontSize: 12, color: p.mut)),
                ],
              ),
            ),
            const BellButton(),
          ],
        ),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const WalletsScreen())),
          onLongPress: () => showHeroMenu(context, ref),
          child: _Hero(
            label: t('total_balance'),
            value: s.hide ? '••••••' : fmtNum(total.round()),
            cur: s.hide ? '' : cur,
            hidden: s.hide,
            onToggle: () => ref.read(appProvider.notifier).setHide(!s.hide),
            pct: pct,
            pctColor: pcol,
            pctLabel:
                sm.income > 0 ? t('spent_of').replaceFirst('{p}', '$pct') : null,
            gradient: heroGrad,
            showPill: prefs.heroShows('pill'),
            showWave: prefs.heroShows('wave'),
          ),
        ),
        const SizedBox(height: 14),
        const UpcomingRow(),
        _StatStack(sid: 0, items: resolve(0), names: names, cols: colsOf(0)),
        _StatStack(sid: 1, items: resolve(1), names: names, cols: colsOf(1)),
        ForecastCard(per: per, L: L, left: left, hero: total),
        const SubsAlert(),
        DebtCards(per: per),
        const WeekCard(),
        PlanCards(month: L, per: per, startDay: s.startDay),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(t('recent'),
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800, color: p.text)),
            GestureDetector(
              onTap: () => onGo(2),
              child: Text(t('all'),
                  style: TextStyle(fontWeight: FontWeight.w700, color: a.acc[0])),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (recent.isEmpty)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(t('home_empty'),
                textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
          )
        else
          for (final x in recent.take(4)) TxRow(tx: x, cur: cur),
        TipCard(
          per: per,
          L: L,
          left: left,
          s: sm,
          avail: sm.bal - debtOut - billsDue,
          tithe: titheDue,
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  final String label, value, cur;
  final bool hidden, showPill, showWave;
  final VoidCallback onToggle;
  final int pct;
  final Color pctColor;
  final String? pctLabel;
  final List<Color>? gradient;

  const _Hero({
    required this.label,
    required this.value,
    required this.cur,
    required this.hidden,
    required this.onToggle,
    required this.pct,
    required this.pctColor,
    required this.pctLabel,
    required this.gradient,
    required this.showPill,
    required this.showWave,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final low = a.perf == Perf.low;
    final colors = gradient ?? [a.acc[1], a.acc[0]];
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: colors,
        ),
        boxShadow: low
            ? null
            : [
                BoxShadow(
                  color: colors.last.withValues(alpha: .32),
                  blurRadius: 36,
                  offset: const Offset(0, 16),
                ),
              ],
      ),
      child: Stack(
        children: [
          if (!low && showWave)
            const Positioned.fill(
              child: RepaintBoundary(child: CustomPaint(painter: _WavePainter())),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_rounded,
                        color: Colors.white, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(label,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15)),
                    ),
                    GestureDetector(
                      onTap: onToggle,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0x2EFFFFFF),
                        ),
                        child: Icon(
                          hidden
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(value,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 46,
                              fontWeight: FontWeight.w800)),
                      if (cur.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Text(cur,
                            style: const TextStyle(
                                color: Color(0xD9FFFFFF),
                                fontSize: 18,
                                fontWeight: FontWeight.w600)),
                      ],
                    ],
                  ),
                ),
                if (pctLabel != null && showPill) ...[
                  const SizedBox(height: 14),
                  Text(pctLabel!,
                      style: const TextStyle(
                          color: Color(0xE6FFFFFF),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Stack(
                      children: [
                        Container(height: 7, color: const Color(0x38FFFFFF)),
                        FractionallySizedBox(
                          widthFactor: (pct / 100).clamp(0.0, 1.0).toDouble(),
                          child: Container(height: 7, color: pctColor),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    void wave(double base, double amp, double phase, Color c) {
      final path = Path()..moveTo(0, size.height);
      for (double x = 0; x <= size.width; x += 6) {
        final y = size.height * base +
            amp * math.sin(x / size.width * math.pi * 3 + phase);
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = c);
    }

    wave(0.62, 14, 0, const Color(0x1AFFFFFF));
    wave(0.74, 12, 2, const Color(0x12FFFFFF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// صف أفقي من الكروت بالسحب مع نقط تحت. الضغط المطوّل = قايمة التخصيص.
class _StatStack extends ConsumerStatefulWidget {
  final int sid;
  final List<(int, _Stat)> items;
  final Map<String, String> names, cols;
  const _StatStack({
    required this.sid,
    required this.items,
    required this.names,
    required this.cols,
  });

  @override
  ConsumerState<_StatStack> createState() => _StatStackState();
}

class _StatStackState extends ConsumerState<_StatStack> {
  final _c = PageController(viewportFraction: .47);
  int _i = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _card(AppScope a, _Stat it) {
    final p = a.pal;
    final custom = widget.cols[it.k] == null ? null : parseCssColor(widget.cols[it.k]!);
    final g = _grad[it.k]!;
    final fg = custom != null ? Colors.white : p.text;
    final sub = custom != null ? const Color(0xCCFFFFFF) : p.mut;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: custom ?? p.glass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: custom ?? p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: custom != null ? const Color(0x38FFFFFF) : null,
                  gradient: custom != null
                      ? null
                      : LinearGradient(colors: [Color(g[0]), Color(g[1])]),
                ),
                child: Icon(it.icon, size: 17, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(it.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600, color: sub)),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(it.value,
                style: TextStyle(
                    fontSize: 19, fontWeight: FontWeight.w800, color: fg)),
          ),
          Text(it.hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: sub)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();
    final cur = _i >= items.length ? items.length - 1 : _i;

    void menu() {
      final (idx, it) = items[cur];
      showCardMenu(
        context,
        ref,
        sid: widget.sid,
        idx: idx,
        key: it.k,
        name: it.label,
        preview: _card(a, it),
        onEdit: it.onTap,
        swapOptions: widget.names,
        stackCards: [for (final e in items) (e.$2.k, e.$2.label)],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          SizedBox(
            height: 118,
            child: GestureDetector(
              onLongPress: menu,
              child: PageView.builder(
                controller: _c,
                padEnds: false,
                itemCount: items.length,
                onPageChanged: (v) => setState(() => _i = v),
                itemBuilder: (ctx, i) {
                  final it = items[i].$2;
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: GestureDetector(onTap: it.onTap, child: _card(a, it)),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var k = 0; k < items.length; k++)
                Container(
                  width: k == cur ? 16 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: k == cur ? a.acc[0] : p.line,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
