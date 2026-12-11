import 'commit_pages.dart';
import 'row_flash.dart';
import 'row_drop.dart';
import 'backup_nudge.dart';
import 'sms_home_banner.dart';
import 'stack_carousel.dart';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/commit_logic.dart';
import '../core/logic/debt_logic.dart';
import '../core/logic/finance.dart';
import '../core/logic/daily_questions.dart';
import '../core/logic/home_prefs.dart';
import '../core/logic/plan_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/memo.dart';
import '../core/theme/css_color.dart';
import '../core/theme/display_prefs.dart';
import '../core/util/format.dart';
import 'debts_screen.dart';
import '../core/theme/app_icons.dart';
import 'home_extras.dart';
import 'home_styles.dart';
import 'hero_swap.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'plan_screen.dart';
import 'reminders_screen.dart';
import 'stack_group.dart';
import 'stack_menu.dart';
import 'tx_row.dart';
import 'wallets_screen.dart';
import 'ios_feedback.dart';

const _grad = <String, List<int>>{
  'd': [0xFF3B82F6, 0xFF6366F1],
  'y': [0xFF0EA5E9, 0xFF22D3EE],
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

/// سحب لتحت للتحديث (178): البيانات محلية ومباشرة، فده بيورّي سبينر آيفون
/// وبيستنى لحظة والبروفايدر بيعيد الرسم لوحده لو في جديد.
Future<void> _homeRefresh() =>
    Future<void>.delayed(const Duration(milliseconds: 600));

/// الرئيسية: ترحيب + كارت الرصيد + ستاكين + آخر العمليات.
/// الضغط المطوّل على الكارت أو الستاك = قايمة التخصيص.
/// (256) سطر «آخر العمليات»: الجديد بيفتح مكانه وينزل فيه، والباقي زي ما هو.
Widget _homeOpsRow(Tx x, int i, String cur) {
  final row = RowFlash(
    txId: x.id,
    color: typeColor(x.type),
    child: TxRow(tx: x, cur: cur, inGroup: true),
  );
  return i == 0 ? RowDrop(txId: x.id, child: row) : row;
}

final _homePeriod = Memo<List<Tx>>();
final _homeRecent = Memo<List<Tx>>();

class HomeScreen extends ConsumerWidget {
  final ValueChanged<int> onGo;

  /// (244) لو محدد: الشاشة بتبني الشكل ده بدل المختار. ده اللي بيستخدمه
  /// المصغّر في شاشة المظهر — يعني المصغّر هو الشاشة نفسها مش رسمة.
  final HomeStyle? previewStyle;
  const HomeScreen({super.key, required this.onGo, this.previewStyle});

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
    // (289) فلترة الشهر بتتحسب مرة لكل (هوية الحركات + الفترة) بدل كل بناء.
    final L = _homePeriod.of((d.tx, per.si, per.ei), () => [
          for (final x in d.tx)
            if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
        ]);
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
        final b = baseOrNull(x);
        if (b != null) paidTithe += b;
      }
    }
    final titheDue = math.max<num>(0, sm.income * s.tithe / 100 - paidTithe);
    String money(num v) => '${fmtNum(v.round())} $cur'.trim();
    final recent = _homeRecent.of(L, () => [...L]..sort((x, y) => y.t.compareTo(x.t)));

    final all = <String, _Stat>{
      'd': _Stat('d', CupertinoIcons.calendar, t('days_left'),
          a.tr.isAr
              ? arCount(left, 'يوم', 'يومين', 'أيام', 'يوم')
              : '${d2a(left)} ${left == 1 ? 'day' : 'days'}',
          t('until_end')),
      'y': _Stat('y', CupertinoIcons.money_dollar_circle_fill, t('daily_avail'), money(daily),
          t('approx_daily')),
      if (plan.goals.isNotEmpty)
        'v': _Stat('v', CupertinoIcons.flag_fill, t('savings'), money(savedTotal),
            t('from_goals').replaceFirst('{n}', d2a(plan.goals.length)),
            () => openPlan(context)),
      if (s.tithe > 0)
        't': _Stat(
            't',
            CupertinoIcons.heart_fill,
            titheKindOf(d.rest, s.tithe) == 'zakat' ? t('zakat_label') : t('tithe'),
            money(titheDue),
            '${fmtPct(s.tithe)} ${t('of_income')}'),
      'i': _Stat('i', CupertinoIcons.arrow_up_right, t('total_income'),
          money(sm.income), t('tap_details'), () => onGo(2)),
      'e': _Stat('e', CupertinoIcons.arrow_down_right, t('total_expense'),
          money(sm.expense), t('tap_details'), () => onGo(2)),
      'l': _Stat('l', CupertinoIcons.person_fill, t('loans_due'),
          money(loansTotal), t('tap_details'), () => openDebts(context)),
      if (unpaid.isNotEmpty)
        'b': _Stat('b', CupertinoIcons.doc_text_fill, t('unpaid_bills'),
            money(billsDue), t('n_bills').replaceFirst('{n}', d2a(unpaid.length)),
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

    final availNow = sm.bal - debtOut - billsDue;
    final availState = availNow < 0
        ? 2
        : (sm.income > 0 && availNow < sm.income * .2 ? 1 : 0);
    final heroGrad = parseCssGradient(prefs.heroCol);

    // (242) البلوكات كل واحد widget لوحده، والجسم بيتجمّع منهم حسب الشكل المختار.
    final header = Row(
      children: [
        RoundBtn(
          size: 48,
          onTap: () => onGo(3),
          child: AppIcon('person', size: 26, color: a.acc[0], stroke: 2.2),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${now.hour < 12 ? t('greet_morning') : t('greet_hello')}${a.tr.isAr ? '، ' : ', '}'
                '${s.name.isEmpty ? t('friend') : s.name} 👋',
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w800, color: p.text),
              ),
              Text(longDate(now, s.lang),
                  style: TextStyle(fontSize: 12, color: p.mut)),
            ],
          ),
        ),
        const _UndoButton(),
        const SizedBox(width: 8),
        const BellButton(),
      ],
    );

    final hero = GestureDetector(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const WalletsScreen())),
      onLongPress: () => showHeroMenu(context, ref),
      child: _HeroCard(
        label: t('total_balance'),
        value: s.hide ? '••••••' : fmtNum(total.round()),
        amount: s.hide ? null : total.toDouble(),
        cur: s.hide ? '' : cur,
        hidden: s.hide,
        onToggle: () => ref.read(appProvider.notifier).setHide(!s.hide),
        availText: s.hide ? null : '${t('hero_avail')}: ${money(availNow)}',
        availState: s.hide ? 0 : availState,
        chips: s.hide
            ? const []
            : [
                for (final w in d.wallets)
                  (
                    w.ico,
                    walletLabel(w.name),
                    fmtNum(walletBalance(w, d.tx).round()),
                  ),
              ],
        debtsText: (!s.hide && debtOut > 0)
            ? '${t('hero_debts')} ${fmtNum(debtOut.round())}'
            : null,
        pct: pct,
        stripLabel: sm.income > 0 ? t('spent_month') : null,
        gradient: heroGrad,
        showPill: prefs.heroShows('pill'),
        showWave: prefs.heroShows('wave'),
      ),
    );

    // (243) الشكل ٢١: كارت رصيد مجمّع بدل الهيرو الملوّن — نفس الأرقام
    final walletsLine = [
      for (final w in d.wallets)
        '${walletLabel(w.name)} ${fmtNum(walletBalance(w, d.tx).round())}'
    ].join(' · ');
    final quietHero = _QuietHero(
      label: t('total_balance'),
      value: s.hide ? '••••••' : fmtNum(total.round()),
      amount: s.hide ? null : total.toDouble(),
      hidden: s.hide,
      availText: s.hide ? '••••••' : money(availNow),
      availNeg: availNow < 0,
      debtsText: s.hide ? '••••••' : money(debtOut),
      spentText: sm.income > 0
          ? t('spent_pct').replaceFirst('{p}', d2a(pct))
          : null,
      pct: pct,
      walletsLine: s.hide ? '' : walletsLine,
      onToggle: () => ref.read(appProvider.notifier).setHide(!s.hide),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const WalletsScreen())),
    );

    // (243) الشكل ٢٣: أربع بطاقات أرقام فوق بدل الهيرو — نفس الأرقام
    final dashTiles = _DashTiles(
      totalText: s.hide ? '••••••' : fmtNum(total.round()),
      totalNum: s.hide ? null : total.toDouble(),
      availText: s.hide ? '••••••' : money(availNow),
      availNeg: availNow < 0,
      debtsText: s.hide ? '••••••' : money(debtOut),
      spentText: sm.income > 0 ? '${d2a(pct)}%' : '—',
      pct: pct,
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const WalletsScreen())),
    );

    // (246) ودجات الرئيسية الاختيارية — مقفولة افتراضيًا، وكل واحد بيرجع مكانه القديم
    final hw = HomeWidgets.from(d.rest);
    final smsBanner = hw.sms ? const SmsHomeBanner() : null;
    // (280) عرض نسخة احتياطية مرة واحدة لما الدفتر يكبر (مش بيمنع أي حاجة)
    const bakNudge = BackupNudge();
    final dailyQ = hw.daily ? const _DailyQCard() : null;
    final subsAlert = hw.subs ? const SubsAlert() : null;

    final decks = Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (resolve(0).isNotEmpty)
            Expanded(
                child: _Deck(
                    sid: 0, items: resolve(0), names: names, cols: colsOf(0), flat: d.rest['deckFlat'] == true)),
          if (resolve(0).isNotEmpty && resolve(1).isNotEmpty)
            const SizedBox(width: 10),
          if (resolve(1).isNotEmpty)
            Expanded(
                child: _Deck(
                    sid: 1, items: resolve(1), names: names, cols: colsOf(1), flat: d.rest['deckFlat'] == true)),
        ],
      ),
    );

    final rowsBlock = HomeQuickRows(
      per: per,
      L: L,
      left: left,
      hero: total,
      s: sm,
      avail: availNow,
      tithe: titheDue,
      onPlan: () => openPlan(context),
    );

    final opsBlock = HomeOps(
      title: t('recent'),
      allLabel: t('all'),
      onAll: () => onGo(2),
      rows: recent.isEmpty
          ? EmptyState(a: a, icon: CupertinoIcons.tray, title: t('home_empty'))
          : StackGroup(
              rows: [
                // (256) أول سطر بيفتح مكانه وينزل فيه، والباقي بيلحق زي ما هو
                for (var i = 0; i < recent.length && i < 3; i++)
                  _homeOpsRow(recent[i], i, cur),
              ],
              moreLabel: t('n_more').replaceFirst(
                  '{n}', d2a((recent.length < 3 ? recent.length : 3) - 1)),
            ),
    );

    // (276) البلوكات بتتبني كسولة واحدة واحدة مع السكرول، مش القايمة كلها مرة واحدة
    final blocks = _blocks(
          previewStyle ?? HomeStyle.of(d.rest['homeStyle']),
          header: header,
          hero: hero,
          quietHero: quietHero,
          dashTiles: dashTiles,
          smsBanner: smsBanner,
          bakNudge: bakNudge,
          dailyQ: dailyQ,
          subsAlert: subsAlert,
          decks: decks,
          rows: rowsBlock,
          ops: opsBlock,
    );

    return CustomScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: _homeRefresh),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, dockBottomPad(context)),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (c, i) => i < 8
                  ? FadeSlideIn(index: i, child: blocks[i])
                  : blocks[i],
              childCount: blocks.length,
            ),
          ),
        ),
      ],
    );
  }

  /// (242) تجميع جسم الرئيسية من البلوكات المشتركة حسب الشكل المختار.
  /// كل بلوك widget مستقل، فالشكل الجديد (٢١ / ٢٣) بيتضاف هنا كـ case
  /// من غير ما نلمس أي بلوك ولا البيانات.
  /// (244) كل شكل بيرندر الموك بتاعه بالظبط: هيدر + الهيرو بتاعه + الكروت
  /// + نظرة سريعة + العمليات. البلوكات الزيادة (بانر الرسائل، سؤال اليوم،
  /// تنبيه الاشتراكات) اتشالت من الرئيسية — مش موجودة في أي موك.
  List<Widget> _blocks(
    HomeStyle style, {
    required Widget header,
    required Widget hero,
    required Widget quietHero,
    required Widget dashTiles,
    Widget? smsBanner,
    Widget? bakNudge,
    Widget? dailyQ,
    Widget? subsAlert,
    required Widget decks,
    required Widget rows,
    required Widget ops,
  }) {
    switch (style) {
      // (243) ٢١: كارت مجمّع هادي بدل الهيرو، والباقي زي ما هو
      case HomeStyle.quietGrouped:
        return [
          header,
          const SizedBox(height: 10),
          quietHero,
          const SizedBox(height: 8),
          if (smsBanner != null) smsBanner,
          if (bakNudge != null) bakNudge,
          if (dailyQ != null) dailyQ,
          decks,
          const SizedBox(height: 4),
          rows,
          if (subsAlert != null) subsAlert,
          ops,
        ];
      // (243) ٢٣: شبكة أرقام ٢×٢ بدل الهيرو، والباقي زي ما هو
      case HomeStyle.dashboard:
        return [
          header,
          const SizedBox(height: 10),
          dashTiles,
          const SizedBox(height: 8),
          if (smsBanner != null) smsBanner,
          if (bakNudge != null) bakNudge,
          if (dailyQ != null) dailyQ,
          decks,
          const SizedBox(height: 4),
          rows,
          if (subsAlert != null) subsAlert,
          ops,
        ];
      case HomeStyle.walletStrip:
        return [
          header,
          const SizedBox(height: 10),
          hero,
          const SizedBox(height: 8),
          if (smsBanner != null) smsBanner,
          if (bakNudge != null) bakNudge,
          if (dailyQ != null) dailyQ,
          decks,
          const SizedBox(height: 4),
          rows,
          if (subsAlert != null) subsAlert,
          ops,
        ];
    }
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
                    const Icon(CupertinoIcons.creditcard_fill,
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
                              ? CupertinoIcons.eye_slash_fill
                              : CupertinoIcons.eye_fill,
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
        color: custom ?? iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(20),
        border: custom == null ? null : Border.all(color: custom),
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
              child: StackCarousel(
                initial: cur,
fraction: 0.6,
                count: items.length,
                onPage: (v) => setState(() => _i = v),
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


// =====================================================================
// تصميم جديد مطابق للتطبيق القديم (v15)
// =====================================================================

/// زرار التراجع عن آخر عملية (بجنب الجرس)
class _UndoButton extends ConsumerWidget {
  const _UndoButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    // (276) بنسمع «فاضي ولا لأ» بس — مش بنعمل reduce على كل العمليات في الـ build
    final empty = ref.watch(appProvider.select((d) => d.tx.isEmpty));
    if (empty) return const SizedBox.shrink();
    return RoundBtn(
      size: 48,
      onTap: () {
        // (275) الزر ده بقى «تراجع» عن آخر حاجة اتعملت من الستاك (حذف عملية،
        // محفظة، بند، استرجاع...) — مش بس حذف آخر عملية بـ snackbar ٤ ثواني.
        // ولو الستاك فاضي، بيمسح آخر عملية زي الأول وبيحطها في الستاك.
        final n = ref.read(appProvider.notifier);
        if (undoEntry.value != null) {
          n.undoLast();
          return;
        }
        // (276) البحث عن الأحدث بقى في الـ notifier، مش في الـ build
        n.deleteNewestTx();
      },
      child: PngIcon('undo', size: 24, color: a.pal.text),
    );
  }
}

/// (246) شريط نسبة بيتحرك لقيمته بدل ما ينط — بيبدأ من صفر أول مرة.
class _FillBar extends StatelessWidget {
  final double pct;
  const _FillBar(this.pct);

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final x = pct.clamp(0, 100).toDouble() / 100;
    Widget bar(double f) => ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: Container(
            height: 4,
            color: p.line,
            child: FractionallySizedBox(
              widthFactor: f,
              alignment: AlignmentDirectional.centerStart,
              child: Container(color: a.acc[0]),
            ),
          ),
        );
    if (noAnim) return bar(x);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: x),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (_, f, __) => bar(f),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double frac;
  const _RingPainter(this.frac);

  @override
  void paint(Canvas canvas, Size size) {
    const w = 3.5;
    final r = (Offset.zero & size).deflate(w / 2);
    canvas.drawArc(r, 0, 6.2832, false,
        Paint()..color = const Color(0x73FFFFFF)..style = PaintingStyle.stroke..strokeWidth = w);
    canvas.drawArc(r, -1.5708, 6.2832 * frac.clamp(0.0, 1.0), false,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) => o.frac != frac;
}

/// (242) كارت الرصيد المعتمد (٢٦): كارت سادة بلون الـ accent، الرصيد هو الأكبر،
/// عين واحدة على سطر الرصيد، والشريط اللي تحت الخط الفاصل فيه نسبة الصرف الحقيقية
/// والمحافظ كبسولات. التدرّج والموجة بيفضلوا شغّالين لو المستخدم اختارهم من التخصيص.
/// (243) الشكل ٢١ «هادي ومجمّع»: كارت الرصيد بقى كارت iOS مجمّع —
/// صفوف بخطوط رفيعة، لون واحد، من غير تدرجات ولا ظلال.
/// نفس بيانات الهيرو بالحرف: الرصيد، المتاح، الديون، صرفت، المحافظ.
class _QuietHero extends StatelessWidget {
  final String label, value, availText, debtsText, walletsLine;
  final num? amount;
  final String? spentText;
  final bool hidden, availNeg;
  final int pct;
  final VoidCallback onToggle, onTap;

  const _QuietHero({
    this.amount,
    required this.label,
    required this.value,
    required this.availText,
    required this.debtsText,
    required this.walletsLine,
    required this.spentText,
    required this.hidden,
    required this.availNeg,
    required this.pct,
    required this.onToggle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final div = Divider(
        height: .5, thickness: .5, color: p.line, indent: 14, endIndent: 14);
    Widget line(String l, Widget v) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Expanded(
                child: Text(l,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15, color: p.text)),
              ),
              const SizedBox(width: 10),
              v,
            ],
          ),
        );
    return GestureDetector(
      onTap: onTap,
      child: IosCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: p.text)),
                  ),
                  amount == null
                      ? Text(value,
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: p.text))
                      : CountUp(
                          value: amount!.toDouble(),
                          fmt: (v) => fmtNum(v.round()),
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: p.text)),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: onToggle,
                    child: Icon(
                        hidden
                            ? CupertinoIcons.eye_slash_fill
                            : CupertinoIcons.eye_fill,
                        size: 17,
                        color: p.mut),
                  ),
                ],
              ),
            ),
            div,
            line(
                t('hero_avail'),
                Text(availText,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: availNeg ? expText(p) : p.mut))),
            div,
            line(t('hero_debts'),
                Text(debtsText, style: TextStyle(fontSize: 15, color: p.mut))),
            if (spentText != null) ...[
              div,
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(spentText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, color: p.mut)),
                    const SizedBox(height: 8),
                    _FillBar(pct.toDouble()),
                  ],
                ),
              ),
            ],
            if (walletsLine.isNotEmpty) ...[
              div,
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Row(
                  children: [
                    Text(t('hero_wallets'),
                        style: TextStyle(fontSize: 12, color: p.mut)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(walletsLine,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.mut)),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// (243) الشكل ٢٣ «لوحة»: أربع بطاقات أرقام ٢×٢ فوق —
/// نفس بيانات الهيرو (رصيد، متاح، ديون، صرفت) من غير أي رقم جديد.
class _DashTiles extends StatelessWidget {
  final String totalText, availText, debtsText, spentText;
  final num? totalNum;
  final bool availNeg;
  final int pct;
  final VoidCallback onTap;

  const _DashTiles({
    this.totalNum,
    required this.totalText,
    required this.availText,
    required this.debtsText,
    required this.spentText,
    required this.availNeg,
    required this.pct,
    required this.onTap,
  });

  Widget _tile(AppScope a, String label, String value,
      {Color? vcolor, bool bar = false, num? num0}) {
    final p = a.pal;
    return Container(
      height: 88,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line, width: .5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, height: 1.25, color: p.mut)),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: num0 == null
                ? Text(value,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: vcolor ?? p.text))
                : CountUp(
                    value: num0.toDouble(),
                    fmt: (v) => fmtNum(v.round()),
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: vcolor ?? p.text)),
          ),
          if (bar) ...[
            const SizedBox(height: 6),
            _FillBar(pct.toDouble()),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                  child: _tile(a, t('total_balance'), totalText,
                      num0: totalNum)),
              const SizedBox(width: 10),
              Expanded(
                child: _tile(a, t('hero_avail'), availText,
                    vcolor: availNeg ? expText(a.pal) : null),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _tile(a, t('hero_debts'), debtsText)),
              const SizedBox(width: 10),
              Expanded(
                  child: _tile(a, t('spent_month'), spentText, bar: true)),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatefulWidget {
  final String label, value, cur;
  final bool hidden, showPill, showWave;
  final VoidCallback onToggle;
  final String? availText, debtsText, stripLabel;
  final List<(String, String, String)> chips;
  final int availState;
  final int pct;
  final List<Color>? gradient;
  final double? amount;

  const _HeroCard({
    this.amount,
    this.availState = 0,
    required this.label,
    required this.value,
    required this.cur,
    required this.hidden,
    required this.onToggle,
    required this.availText,
    required this.chips,
    required this.debtsText,
    required this.pct,
    required this.stripLabel,
    required this.gradient,
    required this.showPill,
    required this.showWave,
  });

  @override
  State<_HeroCard> createState() => _HeroCardState();
}

class _HeroCardState extends State<_HeroCard> {
  /// (253) المحفظة المختارة على الكارت — null يعني الإجمالي
  int? _sel;

  /// (254) آخر محتوى اتعرض، عشان الكارت ما يهدّش أول ما الشاشة تفتح
  String? _seenKey;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    // (253) اختصار الحقول عشان جسم الكارت يفضل زي ما هو
    final label0 = widget.label;
    final cur = widget.cur;
    final hidden = widget.hidden;
    final showPill = widget.showPill, showWave = widget.showWave;
    final onToggle = widget.onToggle;
    final availText = widget.availText, debtsText = widget.debtsText;
    final stripLabel = widget.stripLabel;
    final chips = widget.chips;
    final availState = widget.availState, pct = widget.pct;
    final gradient = widget.gradient;
    final pick = _sel;
    final sel =
        (hidden || chips.isEmpty || pick == null || pick >= chips.length)
            ? null
            : pick;
    final label = sel == null ? label0 : chips[sel].$2;
    final value = sel == null ? widget.value : chips[sel].$3;
    // (254) مفتاح المحتوى الحالي: بيتغيّر لما المحفظة تتغيّر فيتحرّك الكارت
    final swapKey = '$label|$value';
    final dipBegin = _seenKey == swapKey ? 0.0 : 1.0;
    _seenKey = swapKey;
    final low = a.perf == Perf.low;
    final acc = a.acc[0];
    final grad = gradient;
    final showRing = stripLabel != null && showPill;
    final strip = Color.alphaBlend(Colors.black.withValues(alpha: .16), acc);
    final chipBg = Color.alphaBlend(Colors.black.withValues(alpha: .35), acc);
    final chipLine = Color.alphaBlend(Colors.white.withValues(alpha: .30), chipBg);
    final soft = Colors.white.withValues(alpha: .82);
    const big = TextStyle(
        color: Colors.white,
        fontSize: 34,
        fontWeight: FontWeight.w800,
        height: 1.12);

    // (254) الكارت بيهدى لـ ٠.٩٨ ويرجع مع تبديل المحفظة
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('dip|$swapKey'),
      tween: Tween<double>(begin: dipBegin, end: 1.0),
      duration: Duration(milliseconds: noAnim ? 0 : 300),
      builder: (ctx, t, child) =>
          Transform.scale(scale: 1 - 0.02 * math.sin(math.pi * t), child: child),
      child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: grad == null ? acc : null,
        gradient: grad == null
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: grad),
        boxShadow: (low || grad == null)
            ? null
            : [
                BoxShadow(
                    color: grad.last.withValues(alpha: .34),
                    blurRadius: 28,
                    offset: const Offset(0, 12)),
              ],
      ),
      child: Stack(
        children: [
          if (!low && showWave && grad != null)
            const Positioned.fill(
              child: RepaintBoundary(child: CustomPaint(painter: _WavePainter())),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwapLine(
                  text: label,
                  style: TextStyle(
                      color: soft,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            // (254) القديم بيرتفع والجديد بيطلع مكانه
                            SwapText(text: value, style: big),
                            if (cur.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Text(
                                cur,
                                style: TextStyle(
                                    color: soft,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: onToggle,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(5),
                        child: Icon(
                          hidden
                              ? CupertinoIcons.eye_slash_fill
                              : CupertinoIcons.eye_fill,
                          color: Colors.white,
                          size: 19,
                        ),
                      ),
                    ),
                  ],
                ),
                if (availText != null || debtsText != null) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (availText != null)
                        Expanded(
                          child: Text(
                            availText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: availState > 0
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: availState == 2
                                  ? const Color(0xFFFFCDCD)
                                  : soft,
                            ),
                          ),
                        ),
                      if (availText != null && debtsText != null)
                        const SizedBox(width: 10),
                      if (debtsText != null)
                        Text(
                          debtsText,
                          maxLines: 1,
                          style: TextStyle(
                              color: soft,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ],
                if (chips.isNotEmpty || showRing) ...[
                  const SizedBox(height: 12),
                  Container(
                      height: .7, color: Colors.white.withValues(alpha: .28)),
                  if (showRing) ...[
                    const SizedBox(height: 9),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        stripLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: soft,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 26,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: EdgeInsets.zero,
                            physics: const BouncingScrollPhysics(),
                            itemCount: chips.length,
                            separatorBuilder: (context, i) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, i) {
                              final ch = chips[i];
                              final on = i == sel;
                              final txt =
                                  ch.$2.isEmpty ? ch.$3 : '${ch.$3} ${ch.$2}';
                              // (253) الشريحة بقت بتدوس: الكارت بيتحول لرصيد
                              // المحفظة دي، ودوسة تانية على نفس الشريحة بترجّعه
                              // للإجمالي.
                              return GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () =>
                                    setState(() => _sel = on ? null : i),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 13),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: on
                                        ? Color.alphaBlend(
                                            Colors.white.withValues(alpha: .12),
                                            chipBg)
                                        : chipBg,
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(
                                        color: on ? Colors.white : chipLine,
                                        width: on ? 1.2 : .8),
                                  ),
                                  child: Text(
                                    txt,
                                    maxLines: 1,
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: on
                                            ? FontWeight.w800
                                            : FontWeight.w600),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      if (showRing) ...[
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 34,
                          height: 34,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle, color: strip),
                              ),
                              CustomPaint(
                                size: const Size.square(34),
                                painter: _RingPainter(pct / 100),
                              ),
                              Text(
                                '${d2a(pct)}%',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    height: 1),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

const _deckIcons = {
  'd': 'cal', 'y': 'coin', 'v': 'goal', 't': 'heart',
  'i': 'up', 'e': 'down', 'l': 'person', 'b': 'bill',
};

/// "دِك" كروت: كارت واحد ظاهر بتقلب بينهم بالسحب، بنفس شكل التطبيق القديم
class _Deck extends ConsumerStatefulWidget {
  final int sid;
  final List<(int, _Stat)> items;
  final Map<String, String> names, cols;
  // (243) عادي: كارت واحد من غير طبقات ورا (الكروت «عادية» في المظهر)
  final bool flat;
  const _Deck(
      {required this.sid,
      required this.items,
      required this.names,
      required this.cols,
      this.flat = false});

  @override
  ConsumerState<_Deck> createState() => _DeckState();
}

class _DeckState extends ConsumerState<_Deck> {
  final _c = PageController();
  int _i = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _card(_Stat it) {
    final custom = widget.cols[it.k] == null ? null : parseCssColor(widget.cols[it.k]!);
    final g = _grad[it.k] ?? _grad['d']!;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: custom,
        gradient: custom != null
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(g[0]), Color(g[1])],
              ),
        boxShadow: const [BoxShadow(color: Color(0x29000000), blurRadius: 20, offset: Offset(0, 8))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0x38FFFFFF), Color(0x00FFFFFF)],
                    stops: [0, .45],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(it.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x38FFFFFF)),
                        child: AppIcon(_deckIcons[it.k] ?? 'coin', size: 17, color: Colors.white),
                      ),
                    ],
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(it.value,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 31, fontWeight: FontWeight.w800, height: 1.1)),
                  ),
                  Text(it.hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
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
        preview: _card(it),
        onEdit: it.onTap,
        swapOptions: widget.names,
        stackCards: [for (final e in items) (e.$2.k, e.$2.label)],
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 160,
          child: GestureDetector(
            onLongPress: menu,
            child: StackCarousel(
              initial: cur,
              flat: widget.flat,
              fraction: widget.flat ? 1.0 : 0.9,
              // الكروت اللي ورا بتتزاح ناحية الحرف الخارجي، بعيد عن الستاك التاني
              peekSign: (Directionality.of(context) == TextDirection.rtl ? 1.0 : -1.0) *
                  (widget.sid == 0 ? 1.0 : -1.0),
              // (189) والسحب كمان للخارج بس: الكارت اليمين يتسحب يمين والشمال
              // شمال، ومحدش يقدر يسحب كارت فوق الستاك التاني.
              oneWay: true,
              count: items.length,
              onPage: (v) => setState(() => _i = v),
              itemBuilder: (ctx, i) {
                final it = items[i].$2;
                return GestureDetector(onTap: it.onTap, child: _card(it));
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var k = 0; k < items.length; k++)
              Container(
                width: 9,
                height: 9,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: k == cur ? p.text : p.mut.withValues(alpha: .35),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// كارت السؤال اليومي (182): مرة واحدة في اليوم على الرئيسية —
/// «آه، سجّلها» بتسجل العملية بالمبلغ والبند، «لأ» بتخفي السؤال للنهارده بس.
// (244) مش مركّبة على الرئيسية خلاص (مش في أي موك) — الكود باقي عشان
// ترجع بسهولة لو حبّها في شاشة تانية.
// ignore: unused_element
class _DailyQCard extends ConsumerWidget {
  const _DailyQCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final today = isoDay(DateTime.now());
    DailyQ? q;
    for (final x in dailyQuestions(d)) {
      if (x.on && x.lastDone != today) {
        q = x;
        break;
      }
    }
    if (q == null) return const SizedBox.shrink();
    final qq = q;
    final cur = d.settings.cur;

    void answer(bool yes) {
      final n = ref.read(appProvider.notifier);
      final now = DateTime.now();
      if (yes) {
        n.addTx(Tx(
          id: '${now.millisecondsSinceEpoch}',
          type: 'expense',
          cat: qq.cat,
          amt: qq.amt,
          note: qq.q,
          date: isoDay(now),
          t: now.millisecondsSinceEpoch,
          extra: {'dailyQ': qq.id},
        ));
        toast(context, t('dq_logged'), icon: CupertinoIcons.checkmark);
      }
      n.setRest(
          'dailyQs',
          dailyQsToJson([
            for (final x in dailyQuestions(d))
              x.id == qq.id ? x.copyWith(lastDone: today) : x,
          ]));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: IosCard(
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFA56E3C),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(catIcon(qq.cat), style: const TextStyle(fontSize: 22)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(qq.q,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: p.text)),
                      const SizedBox(height: 3),
                      Text(
                        t('dq_will_log')
                            .replaceFirst('{a}', '${fmtNum(qq.amt)} $cur')
                            .replaceFirst('{c}', qq.cat),
                        style: TextStyle(fontSize: 12.5, height: 1.4, color: p.mut),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: primaryBtn(a, t('dq_yes'), () => answer(true))),
                const SizedBox(width: 10),
                Expanded(
                    child: primaryBtn(a, t('dq_no'), () => answer(false),
                        primary: false)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


/// (244) مصغّر حقيقي لشكل الرئيسية: بنبني نفس HomeScreen بعرض التصميم
/// (402) جوه صندوق بنسبة المصغّر، وFittedBox بيصغّره. يعني نفس الودجت
/// ونفس الألوان ونفس النِسَب — مستحيل يختلف عن الشاشة الحقيقية.
class HomeStyleMini extends StatelessWidget {
  final HomeStyle style;

  /// عرض التصميم الحقيقي (آيفون منطقي) — التصغير بيتم منه
  final double designWidth;

  /// نسبة الطول/العرض اللي المصغّر بيظهر بيها
  final double aspect;
  const HomeStyleMini(
      {super.key, required this.style, this.designWidth = 402, this.aspect = 2.21});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final h = designWidth * aspect;
    return ColoredBox(
      color: a.pal.page,
      child: ClipRect(
        child: IgnorePointer(
          child: FittedBox(
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: designWidth,
              height: h,
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  size: Size(designWidth, h),
                  padding: const EdgeInsets.only(top: 44, bottom: 34),
                  viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
                ),
                child: HomeScreen(onGo: _noopGo, previewStyle: style),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void _noopGo(int _) {}
