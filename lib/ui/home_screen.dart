import 'commit_pages.dart';
import 'row_flash.dart';
import 'row_drop.dart';
import 'backup_nudge.dart';
import 'sms_home_banner.dart';
import 'stack_carousel.dart';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/commit_logic.dart';
import '../core/logic/debt_logic.dart';
import '../core/logic/finance.dart';
import '../core/logic/daily_questions.dart';
import '../core/logic/home_logic.dart';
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
import '../core/util/spoken.dart';
import 'debts_screen.dart';
import '../core/theme/app_icons.dart';
import 'home_extras.dart';
import 'reports_screen.dart';
import 'home_layout.dart';
import 'home_styles.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'profile_screen.dart';
import 'salary_screen.dart';
import 'plan_screen.dart';
import 'reminders_screen.dart';
import 'stack_group.dart';
import 'stack_menu.dart';
import 'tx_row.dart';
import 'wallets_screen.dart';
import '../core/theme/tokens.dart';

// (336) تدرجات الموك بالحرف (160deg، 3 محطات) للكروت اللي ليها مرجع في
// الملف، والباقي على نفس العلاقة (فاتح → وسط → غامق).
const _grad = <String, List<int>>{
  'd': [0xFF5887FF, 0xFF3E6EF7, 0xFF2B59E0],
  'i': [0xFF1AC59E, 0xFF0EA688, 0xFF08886F],
  'y': [0xFF14B8A6, 0xFF0D9488, 0xFF0F766E],
  't': [0xFF6366F1, 0xFF4F46E5, 0xFF4338CA],
  'v': [0xFF5B7CFA, 0xFF4361EE, 0xFF3A0CA3],
  'e': [0xFFF43F5E, 0xFFE11D48, 0xFFBE123C],
  'l': [0xFF8B5CF6, 0xFF7C3AED, 0xFF6D28D9],
  'b': [0xFFF59E0B, 0xFFEA8C0B, 0xFFD97706],
};

class _Stat {
  final String k, label, value, hint;
  final IconData icon;
  final VoidCallback? onTap;
  const _Stat(this.k, this.icon, this.label, this.value, this.hint, [this.onTap]);
}

/// (361) كام يوم فاضل على يوم الشهر ده (فاتورة يوم ١٩ والنهارده ١٦ = ٣).
int _daysTo(int day, DateTime now) => (day - now.day + 31) % 31;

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
    child: TxRow(
        tx: x,
        cur: cur,
        inGroup: true,
        subSize: 11.5,
        amountWeight: FontWeight.w700),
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

    // (361) أرقام الرئيسية (لوحة ١): كل قيمة من الحالة الحقيقية، والترتيب
    // والعرض في home_layout.dart — الشاشة بتحسب الأرقام بس.
    final fc = forecast(d, per, L, left, total, now);
    // (361) في البلوك القيمة قصيرة: «—» مع السبب في سطر الشرح، لأن نص
    // «سجّل دخلك...» مش بيتقرا في ١٧٢ نقطة.
    var fcValue = '—';
    String? fcCap = t('fc_need_s');
    Color? fcColor;
    if (fc.kind == 'ok') {
      fcValue = fmtNum(fc.end.round());
      fcCap = cur;
      fcColor = incText(p);
    } else if (fc.kind == 'short') {
      fcValue = t('fc_short');
      fcColor = expText(p);
    } else if (fc.kind == 'run') {
      fcValue = d2a('${fc.day}/${fc.month}');
      fcColor = const Color(0xFFFF9500);
    }
    final loanSum = openOf('loan', d.tx).fold<num>(0, (x, e) => x + e.rem);
    final borrowSum = openOf('borrow', d.tx).fold<num>(0, (x, e) => x + e.rem);
    var debtsValue = t('home_debts_none');
    if (loanSum > 0 && borrowSum > 0) {
      debtsValue = t('home_debts_val')
          .replaceFirst('{a}', fmtNum(loanSum.round()))
          .replaceFirst('{b}', fmtNum(borrowSum.round()));
    } else if (loanSum > 0) {
      debtsValue = '${t('home_debts_l')} ${fmtNum(loanSum.round())} $cur'.trim();
    } else if (borrowSum > 0) {
      debtsValue = '${t('home_debts_b')} ${fmtNum(borrowSum.round())} $cur'.trim();
    }
    final wk = weekSummary(d.tx, now);
    var weekValue = t('wk_none');
    if (wk != null && wk.cur > 0) {
      weekValue = '${fmtNum(wk.cur.round())} $cur'.trim();
      if (wk.prev > 0) {
        weekValue += wk.cur <= wk.prev
            ? ' - ${t('wk_less2').replaceFirst('{n}', d2a(((1 - wk.cur / wk.prev) * 100).round()))}'
            : ' - ${t('wk_more2').replaceFirst('{n}', d2a(((wk.cur / wk.prev - 1) * 100).round()))}';
      }
    }
    // أقرب فاتورة لسه ما اتدفعتش: الرقم اللي بيتعرض في بلوك «الجاي».
    Bill? nextBill;
    for (final b in unpaid) {
      if (nextBill == null || _daysTo(b.day, now) < _daysTo(nextBill.day, now)) {
        nextBill = b;
      }
    }
    final metrics = <HomeMetric>[
      HomeMetric('income', t('total_income'), fmtNum(sm.income.round()),
          CupertinoIcons.arrow_up_right, const Color(0xFF10B981),
          caption: cur, onTap: () => openSalary(context)),
      HomeMetric(
          'days',
          t('days_left'),
          a.tr.isAr
              ? arCount(left, 'يوم', 'يومين', 'أيام', 'يوم')
              : '${d2a(left)} ${left == 1 ? 'day' : 'days'}',
          CupertinoIcons.calendar,
          const Color(0xFF3B82F6),
          caption: t('until_end'),
          onTap: () => editStepperSheet(context, t('set_startday'), s.startDay,
              ref.read(appProvider.notifier).setStartDay, 1, 31, 1)),
      HomeMetric(
          'upcoming',
          t('up_title'),
          nextBill != null
              ? fmtNum(nextBill.amt.round())
              : fmtNum(billsDue.round()),
          CupertinoIcons.doc_text_fill,
          const Color(0xFFF59E0B),
          caption: nextBill != null
              ? '${nextBill.name} · ${d2a(nextBill.day)}'
              : (unpaid.isEmpty
                  ? t('plan_cta')
                  : t('n_bills').replaceFirst('{n}', d2a(unpaid.length))),
          onTap: () => openPlan(context)),
      HomeMetric('forecast', t('fc_title'), fcValue,
          CupertinoIcons.chart_bar_alt_fill, const Color(0xFF8B5CF6),
          caption: fcCap, valueColor: fcColor),
      HomeMetric('debts', t('home_debts_title'), debtsValue,
          CupertinoIcons.money_dollar, const Color(0xFF10B981),
          onTap: () => openDebts(context)),
      HomeMetric('week', t('wk_title'), weekValue,
          CupertinoIcons.calendar_today, const Color(0xFF3B82F6),
          // (362) الصف بيفتح التقارير على نفس الأسبوع اللي بيحسبه
          // weekSummary: آخر ٧ أيام شاملة النهارده.
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => ReportsScreen(
                    onGo: (i) {
                      Navigator.of(context).pop();
                      onGo(i);
                    },
                    initialRange: DateTimeRange(
                        start: DateTime(now.year, now.month, now.day - 6),
                        end: DateTime(now.year, now.month, now.day)),
                  )))),
    ];

    final all = <String, _Stat>{
      // (336) محرّر «الأيام المتبقية» هو بداية الشهر المالي نفسها
      'd': _Stat('d', CupertinoIcons.calendar, t('days_left'),
          a.tr.isAr
              ? arCount(left, 'يوم', 'يومين', 'أيام', 'يوم')
              : '${d2a(left)} ${left == 1 ? 'day' : 'days'}',
          t('until_end'),
          () => editStepperSheet(
              context, t('set_startday'), s.startDay,
              ref.read(appProvider.notifier).setStartDay, 1, 31, 1)),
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
      // (336) الدخل محرّره شاشة المرتب. المصروف ملوش محرّر واحد (قايمة
      // عمليات)، فالرقم مش بيدوس.
      'i': _Stat('i', CupertinoIcons.arrow_up_right, t('total_income'),
          money(sm.income), t('tap_details'), () => openSalary(context)),
      'e': _Stat('e', CupertinoIcons.arrow_down_right, t('total_expense'),
          money(sm.expense), t('tap_details')),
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

    // (242) البلوكات كل واحد widget لوحده، والجسم بيتجمّع منهم حسب الشكل المختار.
    // (mock) الهيدر: اتشالت صورة البروفايل وزرار التراجع بقرار مينا،
    // والجرس فاضل لحد ما يقرر.
    final header = Row(
      key: const ValueKey('home-header'),
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${now.hour < 12 ? t('greet_morning') : t('greet_hello')}${a.tr.isAr ? '، ' : ', '}'
                '${s.name.isEmpty ? t('friend') : s.name}',
                style: TextStyle(
                    fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text),
              ),
              Text(longDate(now, s.lang),
                  style: TextStyle(fontSize: 11.5, color: p.mut)),
            ],
          ),
        ),
        const BellButton(),
      ],
    );

    // (336) هيرو الموك: تلات كروت متستكة (الرصيد، المتاح، هدف الادخار)،
    // شريحة «1/3»، وشرايط رأسية في ركن الكارت، وشريحة محفظة واحدة.
    final walletPill = d.wallets.isEmpty
        ? (t('total_balance'), money(total))
        : (
            walletLabel(d.wallets.first.name),
            money(walletBalance(d.wallets.first, d.tx))
          );
    final goalCount = plan.goals.length;
    final hero = _HeroStack(
      hidden: s.hide,
      onToggle: () => ref.read(appProvider.notifier).setHide(!s.hide),
      pct: pct,
      hasPct: sm.income > 0,
      spentLabel: t('spent_month'),
      cards: [
        (
          t('total_balance'),
          s.hide ? '••••••' : fmtNum(total.round()),
          cur,
          s.hide ? '••••••' : '${t('hero_avail')}: ${money(availNow)}',
          walletPill,
          s.hide ? null : () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const WalletsScreen())),
        ),
        (
          t('hero_avail'),
          s.hide ? '••••••' : fmtNum(availNow.round()),
          cur,
          t('daily_avail'),
          null,
          () => openPlan(context),
        ),
        (
          t('savings'),
          s.hide ? '••••••' : fmtNum(savedTotal.round()),
          cur,
          goalCount == 0
              ? t('plan_cta')
              : t('from_goals').replaceFirst('{n}', d2a(goalCount)),
          null,
          () => openPlan(context),
        ),
      ],
    );

    // (243) الشكل ٢١: كارت رصيد مجمّع بدل الهيرو الملوّن — نفس الأرقام
    final walletsLine = [
      for (final w in d.wallets)
        '${walletLabel(w.name)} ${fmtNum(walletBalance(w, d.tx).round())}'
    ].join(' · ');
    final quietHero = _QuietHero(
      cur: cur,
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
      cur: cur,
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

    // (336) الكروت اللي ورا بتنزل 19pt تحت الكارت، فبنسيب مساحة قبل
    // «نظرة سريعة» بدل ما تدخل فيها.
    final decks = Padding(
      padding: const EdgeInsets.only(bottom: Sp.x24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // (336) الموك: ستاك الدخل على اليمين (بداية RTL) وستاك الأيام على
          // الشمال — الترتيب كان معكوس.
          if (resolve(1).isNotEmpty)
            Expanded(
                child: _Deck(
                    sid: 1, items: resolve(1), names: names, cols: colsOf(1), cur: cur, flat: d.rest['deckFlat'] == true)),
          // (336) الموك: grid-cols-2 gap-3 = 12، فالكارت (361-12)/2 = 174.5
          if (resolve(0).isNotEmpty && resolve(1).isNotEmpty)
            const SizedBox(width: Sp.x12),
          if (resolve(0).isNotEmpty)
            Expanded(
                child: _Deck(
                    sid: 0, items: resolve(0), names: names, cols: colsOf(0), cur: cur, flat: d.rest['deckFlat'] == true)),
        ],
      ),
    );

    // (361) جسم الرئيسية الافتراضي: أقسام لوحة ١ من الأرقام المحسوبة فوق.
    final sectionsBlock = HomeSections(metrics: metrics);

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
          sections: sectionsBlock,
          ops: opsBlock,
    );

    return CustomScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: _homeRefresh),
        SliverPadding(
          // (310) P2-01: حشو الصفحة 14 زي باقي الشاشات
          padding: EdgeInsets.fromLTRB(Sp.x16, Sp.x8, Sp.x16, dockBottomPad(context)),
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
    required Widget sections,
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
      // (361) لوحة ١: هيرو واحد + «بلوكات الشهر» (٢×٢) + «أرقام» (صفوف
      // مجمّعة) + آخر العمليات. الستاكس القديمة («الكروت القابلة للسحب»)
      // و«نظرة سريعة» مكانهم بس في الشكلين ٢١ و٢٣.
      case HomeStyle.walletStrip:
        return [
          header,
          const SizedBox(height: 10),
          hero,
          // (336) الموك: 24 بين آخر الكارت القدام وأول البلوكات
          const SizedBox(height: Sp.x24),
          if (smsBanner != null) smsBanner,
          if (bakNudge != null) bakNudge,
          if (dailyQ != null) dailyQ,
          sections,
          if (subsAlert != null) subsAlert,
          ops,
        ];
    }
  }
}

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

  Widget _card(AppScope a, _Stat it) {
    final p = a.pal;
    final custom = widget.cols[it.k] == null ? null : parseCssColor(widget.cols[it.k]!);
    final g = _grad[it.k]!;
    final fg = custom != null ? Colors.white : p.text;
    final sub = custom != null ? const Color(0xCCFFFFFF) : p.mut;
    return Container(
      padding: const EdgeInsets.all(Sp.x12),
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
                  borderRadius: BorderRadius.circular(Rd.s),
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
                        fontSize: Fs.small, fontWeight: FontWeight.w600, color: sub)),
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
              style: TextStyle(fontSize: Fs.cap, color: sub)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();

    void menu(int k) {
      final (idx, it) = items[k];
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

    // (359) كروت ثابتة: مفيش بيجر ولا نقط. الكروت بتتقسم صفوف من اتنين
    // (الجوز اللي الموك بيوريه)، وكل كارت بيفتح بضغطة وبيعرض قائمته بالضغط
    // الطويل — نفس الوظايف، من غير سحب.
    final rows = <Widget>[];
    for (var k = 0; k < items.length; k += 2) {
      final pair = [for (var j = k; j < k + 2 && j < items.length; j++) j];
      rows.add(SizedBox(
        height: 118,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final j in pair) ...[
              if (j != pair.first) const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onLongPress: () => menu(j),
                  onTap: items[j].$2.onTap,
                  child: _card(a, items[j].$2),
                ),
              ),
            ],
            // صف فيه كارت واحد: ياخد نص العرض زي التاني، مش يمدد نفسه.
            if (pair.length == 1) ...[
              const SizedBox(width: 8),
              const Spacer(),
            ],
          ],
        ),
      ));
      if (k + 2 < items.length) rows.add(const SizedBox(height: 8));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.x10),
      child: Column(children: rows),
    );
  }
}


// =====================================================================
// تصميم جديد مطابق للتطبيق القديم (v15)
// =====================================================================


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
    const w = 3.0;
    final r = (Offset.zero & size).deflate(w / 2);
    canvas.drawArc(r, 0, 6.2832, false,
        Paint()..color = const Color(0x38FFFFFF)..style = PaintingStyle.stroke..strokeWidth = w);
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
  /// (374) عملة الرقم: كانت فاضية فالرقم كان بيتنطق من غير عملة.
  final String cur;
  final String label, value, availText, debtsText, walletsLine;
  final num? amount;
  final String? spentText;
  final bool hidden, availNeg;
  final int pct;
  final VoidCallback onToggle, onTap;

  const _QuietHero({
    required this.cur,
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
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 11),
          child: Row(
            children: [
              Expanded(
                child: Text(l,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: Fs.body, color: p.text)),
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
              padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x12, Sp.x14, Sp.x12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: Fs.bodyL,
                            fontWeight: FontWeight.w600,
                            color: p.text)),
                  ),
                  amount == null
                      ? Text(value,
                          style: TextStyle(
                              fontSize: Fs.titleL,
                              fontWeight: FontWeight.w800,
                              color: p.text))
                      : CountUp(
                          value: amount!.toDouble(),
                          fmt: (v) => fmtNum(v.round()),
                          spoken: spokenAmount(amount!.toDouble(), cur,
                              ar: a.tr.isAr),
                          style: TextStyle(
                              fontSize: Fs.titleL,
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
                        fontSize: Fs.body,
                        fontWeight: FontWeight.w600,
                        color: availNeg ? expText(p) : p.mut))),
            div,
            line(t('hero_debts'),
                Text(debtsText, style: TextStyle(fontSize: Fs.body, color: p.mut))),
            if (spentText != null) ...[
              div,
              Padding(
                padding: const EdgeInsets.fromLTRB(Sp.x14, 11, Sp.x14, Sp.x12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(spentText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
                    const SizedBox(height: 8),
                    _FillBar(pct.toDouble()),
                  ],
                ),
              ),
            ],
            if (walletsLine.isNotEmpty) ...[
              div,
              Padding(
                padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x12),
                child: Row(
                  children: [
                    Text(t('hero_wallets'),
                        style: TextStyle(fontSize: Fs.small, color: p.mut)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(walletsLine,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: Fs.small, color: p.mut)),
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
  /// (374) عملة الرقم اللي بيتنطق.
  final String cur;
  final String totalText, availText, debtsText, spentText;
  final num? totalNum;
  final bool availNeg;
  final int pct;
  final VoidCallback onTap;

  const _DashTiles({
    required this.cur,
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
      padding: const EdgeInsets.fromLTRB(Sp.x12, Sp.x10, Sp.x12, Sp.x10),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(cardRadiusOf(p)),
        border: Border.all(color: p.line, width: .5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: Fs.small, height: 1.25, color: p.mut)),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: num0 == null
                ? Text(value,
                    style: TextStyle(
                        fontSize: Fs.titleL,
                        fontWeight: FontWeight.w800,
                        color: vcolor ?? p.text))
                : CountUp(
                    value: num0.toDouble(),
                    fmt: (v) => fmtNum(v.round()),
                    spoken: spokenAmount(num0.toDouble(), cur,
                        ar: a.tr.isAr),
                    style: TextStyle(
                        fontSize: Fs.titleL,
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

/// (336) أيقونة كل كارت في الستاك الصغير (رسمة التطبيق، مش إيموجي).
const _deckIcons = {
  'd': 'cal', 'y': 'coin', 'v': 'goal', 't': 'heart',
  'i': 'up', 'e': 'down', 'l': 'person', 'b': 'bill',
};

/// (336) تلات تدرجات من لون الأكسنت: الأساسي، أغمق شوية، وأغمق وأزرق شوية —
/// نفس علاقة الموك بين الكروت التلاتة، بس مشتقة من لون الثيم.
/// (336) تدرجات كروت الهيرو التلاتة من الموك بالحرف (155deg) — مش مشتقة
/// من لون الأكسنت، عشان «بالملي» معناها الهيكس اللي في الملف.
const _heroGrads = <List<int>>[
  [0xFF4B8BFF, 0xFF326DF6, 0xFF2256E2], // theme-blue-hero
  [0xFF3B82F6, 0xFF2563EB, 0xFF1D4ED8], // theme-blue-alt1
  [0xFF5B7CFA, 0xFF4361EE, 0xFF3A0CA3], // theme-blue-alt2
];

List<Color> _heroBlues(int i) =>
    [for (final c in _heroGrads[i % 3]) Color(c)];

/// (336) كارت الهيرو زي الموك: تسمية + شريحة العدّاد + شرايط رأسية + الرقم
/// + السطر التحتي + فاصل + صف (حلقة النسبة / شريحة المحفظة).
class _HeroStack extends StatefulWidget {
  final List<(String, String, String, String, (String, String)?, VoidCallback?)> cards;
  final bool hidden;
  final VoidCallback onToggle;
  final int pct;

  /// (362) من غير دخل مفيش مقام: الحلقة بتعرض «—» بدل «٠٪» عشان ما تقولش
  /// «ما صرفتش حاجة» وهي مش عارفة تصرف من إيه.
  final bool hasPct;
  final String spentLabel;
  const _HeroStack({
    required this.cards,
    required this.hidden,
    required this.onToggle,
    required this.pct,
    required this.spentLabel,
    this.hasPct = true,
  });

  @override
  State<_HeroStack> createState() => _HeroStackState();
}

class _HeroStackState extends State<_HeroStack> {
  final _key = GlobalKey<StackCarouselState>();

  @override
  Widget build(BuildContext context) {
    // (336) تلات درجات من لون الأكسنت زي تلات كروت الموك (hero / alt1 / alt2)
    // (359) كارت واحد ثابت: مفيش بيجر ولا نقط ولا كارت جاي من الجناب.
    const n = 1;
    // (336) المقاسات دي منقولة حرفيًا من CSS الموك (155deg، ظل واحد بس،
    // لمعة 1px من فوق). أي رقم هنا مش تقدير.
    // (348) مقاس كارت الموك بالظبط: عرضه 92.2% من عرض الشاشة (531/576)،
    // وطوله/عرضه 2.25:1 (531×236). الحشو الأصلي 16، فالزيادة بتحسب الفرق.
    final sw = MediaQuery.sizeOf(context).width;
    final cardW = sw * .922;
    final zoomed = MediaQuery.devicePixelRatioOf(context) >
        View.of(context).devicePixelRatio;
    // Keep the reference height at 100%. When zoom narrows the layout, the
    // two content groups still need enough vertical room at full text size.
    final minimumHeight = zoomed ? 152.0 : 120.0;
    final extra = math.max(0.0, (sw - cardW) / 2 - 16);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: extra),
      child: SizedBox(
        // (348) الطول من نسبة الموك، بس بسقف 236: على شاشة عريضة (تابلت/
        // تيست 800) النسبة لوحدها كانت بتطلع كارت 328 يزقّ الصفحة كلها.
        height: (cardW / 2.25).clamp(minimumHeight, 236.0),
        child: StackCarousel(
          key: _key,
          initial: 0,
        fraction: 1,
        peekX: 0,
        lift: 0,
        count: n,
        onPage: (_) {},
        itemBuilder: (ctx, i) {
          final c = widget.cards[i];
          final grad = _heroBlues(i);
          return GestureDetector(
            key: ValueKey('hero-body-$i'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _key.currentState?.cycle(),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Rd.xxl),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: grad,
                  stops: const [0, .55, 1],
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Rd.xxl),
                child: Stack(
                  children: [
                    // inset 0 1px 0.5px rgba(255,255,255,.38)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                          height: 1,
                          color: Colors.white.withValues(alpha: .38)),
                    ),
                    Padding(
                      // (348) الكارت بقى بطول الموك (236 على 576، يعني 161 على
                      // 393)، فالحشو الثابت 20 مش بيسمح للمحتوى يدخل. الحشو
                      // بقى نسبة من الارتفاع: 20 عند 236 (زي الموك بالظبط)
                      // و14 عند 161 (أقل 6pt من كل ناحية).
                      padding: EdgeInsets.all(
                          (MediaQuery.sizeOf(context).width * .922 / 2.25 * .085)
                              .clamp(14.0, 20.0)),
                      // الموك: justify-between على مجموعتين — (نص + شرايط)
                      // و(فاصل + صف تحت).
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(c.$1,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: .85),
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w500)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: Sp.x4),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Flexible(
                                          child: GestureDetector(
                                            key: ValueKey('hero-value-$i'),
                                            behavior: HitTestBehavior.opaque,
                                            onTap: c.$6,
                                            child: Padding(
                                              padding: const EdgeInsets
                                                  .symmetric(vertical: Sp.x4),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment: CrossAxisAlignment
                                                    .baseline,
                                                textBaseline:
                                                    TextBaseline.alphabetic,
                                                children: [
                                                  Flexible(
                                                    child: FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      alignment:
                                                          AlignmentDirectional
                                                              .centerStart,
                                                      child: Text(c.$2,
                                                          style: const TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: Fs.huge,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              height: 1.0,
                                                              letterSpacing:
                                                                  -.6)),
                                                    ),
                                                  ),
                                                  const SizedBox(width: Sp.x4),
                                                  Text(c.$3,
                                                      style: TextStyle(
                                                          color: Colors.white
                                                              .withValues(
                                                                  alpha: .95),
                                                          fontSize: Fs.bodyL,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          height: 1.0)),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        GestureDetector(
                                          onTap: widget.onToggle,
                                          behavior: HitTestBehavior.opaque,
                                          child: TapScale(
                                            scale: .90,
                                            child: Container(
                                            width: 28,
                                            height: 28,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Colors.white
                                                    .withValues(alpha: .15)),
                                            child: MockEyeIcon(
                                                size: 16,
                                                color: Colors.white,
                                                closed: widget.hidden),
                                          ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(c.$4,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: .85),
                                            fontSize: Fs.small,
                                            height: 1.2,
                                            fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                  height: .5,
                                  color: Colors.white.withValues(alpha: .20)),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        CustomPaint(
                                          size: const Size.square(36),
                                          painter: _RingPainter(
                                              widget.hasPct
                                                  ? widget.pct / 100
                                                  : 0),
                                        ),
                                        Text(
                                            widget.hasPct
                                                ? '${d2a(widget.pct)}%'
                                                : '—',
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                height: 1)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: Sp.x8),
                                  Expanded(
                                    child: Text(widget.spentLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: .90),
                                            fontSize: 11.5)),
                                  ),
                                  if (c.$5 != null)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(Rd.l),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(
                                            sigmaX: 12, sigmaY: 12),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: Sp.x12, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: .20),
                                            borderRadius:
                                                BorderRadius.circular(Rd.l),
                                            border: Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: .30),
                                                width: .5),
                                          ),
                                          child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(c.$5!.$1,
                                                    style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w600)),
                                                const SizedBox(width: Sp.x6),
                                                Text(c.$5!.$2,
                                                    style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w800)),
                                              ]),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}

/// "دِك" كروت: كارت واحد ظاهر بتقلب بينهم بالسحب، بنفس شكل التطبيق القديم
class _Deck extends ConsumerStatefulWidget {
  final int sid;
  final List<(int, _Stat)> items;
  final Map<String, String> names, cols;
  final String cur;
  // (243) عادي: كارت واحد من غير طبقات ورا (الكروت «عادية» في المظهر)
  final bool flat;
  const _Deck(
      {required this.sid,
      required this.items,
      required this.names,
      required this.cols,
      required this.cur,
      this.flat = false});

  @override
  ConsumerState<_Deck> createState() => _DeckState();
}

class _DeckState extends ConsumerState<_Deck> {
  final _c = PageController();
  final _carKey = GlobalKey<StackCarouselState>();
  int _i = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _card(_Stat it, int i, int cur, int count) {
    // (336) كارت الميني ستاك بالمقاسات الحرفية للموك: نصف قطر 24، حشو 14،
    // تدرج 160°، ظل ملوّن واحد، ولمعة 1px من فوق بس — مفيش بار أبيض ولا
    // ظل داخلي تحت. الكروت اللي ورا نفس عيلة لون الكارت القدام.
    final front = widget.items[cur].$2;
    final key = i == cur ? it.k : front.k;
    final custom = widget.cols[key] == null ? null : parseCssColor(widget.cols[key]!);
    final g = _grad[key] ?? _grad['d']!;
    final big = key == 'd' ? 23.0 : 22.0;
    // (336) القيمة بتيجي ومعاها رمز العملة جوّاها؛ الموك بيرسمه أصغر (13)
    // جنب الرقم، فبنفصله بدل ما يتكرر.
    final hasCur = it.value.endsWith(widget.cur);
    final num = hasCur
        ? it.value.substring(0, it.value.length - widget.cur.length).trimRight()
        : it.value;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Rd.xxl),
        color: custom,
        gradient: custom != null
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(g[0]), Color(g[1]), Color(g[2])],
                stops: const [0, .6, 1],
              ),
        boxShadow: [
          BoxShadow(
              color: Color(g[1]).withValues(alpha: .36),
              blurRadius: 20,
              spreadRadius: -8,
              offset: const Offset(0, 10)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Rd.xxl),
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                  height: 1, color: Colors.white.withValues(alpha: .36)),
            ),
            Padding(
              padding: const EdgeInsets.all(Sp.x14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(it.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: .95),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(width: Sp.x6),
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: .20)),
                        child: AppIcon(_deckIcons[it.k] ?? 'coin',
                            size: 14, color: Colors.white),
                      ),
                    ],
                  ),
                  Center(
                    child: GestureDetector(
                      key: ValueKey('deck-value-${it.k}'),
                      onTap: it.onTap,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: Sp.x2),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(num,
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: big,
                                      fontWeight: FontWeight.w800,
                                      height: 1.0,
                                      letterSpacing: -.4)),
                              if (hasCur) ...[
                                const SizedBox(width: 4),
                                Text(widget.cur,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: Fs.sub,
                                        fontWeight: FontWeight.w600,
                                        height: 1.0)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(it.hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: .85),
                                fontSize: 10.5)),
                      ),
                      const SizedBox(width: Sp.x4),
                      for (var k = 0; k < count; k++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          curve: const Cubic(.4, 0, .2, 1),
                          width: k == cur ? 10 : 4,
                          height: 4,
                          margin: const EdgeInsetsDirectional.only(start: Sp.x4),
                          decoration: BoxDecoration(
                            color: k == cur
                                ? Colors.white
                                : Colors.white.withValues(alpha: .40),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                    ],
                  ),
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
        preview: _card(it, cur, cur, items.length),
        onEdit: it.onTap,
        swapOptions: widget.names,
        stackCards: [for (final e in items) (e.$2.k, e.$2.label)],
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 148,
          child: GestureDetector(
            onLongPress: menu,
            child: StackCarousel(
              key: _carKey,
              initial: cur,
              flat: widget.flat,
              // (336) الموك: الكارت بعرض الخانة، والكروت اللي ورا بتنزل تحت
              // بس من غير ما تتزح sideways.
              fraction: 1.0,
              peekX: 0,
              lift: 0,
              // الكروت اللي ورا بتتزاح ناحية الحرف الخارجي، بعيد عن الستاك التاني
              peekSign: (Directionality.of(context) == TextDirection.rtl ? 1.0 : -1.0) *
                  (widget.sid == 0 ? 1.0 : -1.0),
              // (336) هندسة الموك للستاك الصغير: (0,8,-25) بقياس .94 و
              // (0,15,-50) بقياس .88.
              depthDy1: 8,
              depthDy2: 15,
              depthScale1: .94,
              depthScale2: .88,
              // (189) والسحب كمان للخارج بس: الكارت اليمين يتسحب يمين والشمال
              // شمال، ومحدش يقدر يسحب كارت فوق الستاك التاني.
              oneWay: true,
              count: items.length,
              onPage: (v) => setState(() => _i = v),
              itemBuilder: (ctx, i) {
                final it = items[i].$2;
                // (336) دوسة على جسم الكارت بتقلّب الستاك زي الموك، ودوسة على
                // الرقم نفسه بتفتح محرّر الإحصائية (لو ليها محرّر).
                return GestureDetector(
                  key: ValueKey('deck-body-$i'),
                  onTap: () => _carKey.currentState?.cycle(),
                  behavior: HitTestBehavior.opaque,
                  child: _card(it, i, cur, items.length),
                );
              },
            ),
          ),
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
      padding: const EdgeInsets.only(bottom: Sp.x8),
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
                    borderRadius: BorderRadius.circular(Rd.m),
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
                              fontSize: Fs.bodyL,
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
