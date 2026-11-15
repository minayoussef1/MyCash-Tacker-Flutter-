import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/commit_logic.dart';
import '../core/logic/finance.dart';
import '../core/logic/plan_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'commit_pages.dart';
import 'stack_menu.dart';
import 'wallets_screen.dart';
import 'widgets.dart';

void openPlan(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const PlanScreen()));

void _toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

InputDecoration _dec(AppScope a, String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(color: a.pal.mut),
      filled: true,
      fillColor: a.pal.inp,
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: a.pal.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: a.pal.line),
      ),
    );

Widget _btn(AppScope a, String label, VoidCallback f, {bool primary = true, Color? border}) =>
    GestureDetector(
      onTap: f,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: primary ? LinearGradient(colors: a.acc) : null,
          color: primary ? null : a.pal.inp,
          borderRadius: BorderRadius.circular(16),
          border: primary ? null : Border.all(color: border ?? a.pal.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: primary ? Colors.white : (border ?? a.pal.text))),
      ),
    );

Color _barColor(double r) => r >= 1
    ? const Color(0xFFEF4444)
    : (r >= .8 ? const Color(0xFFF59E0B) : const Color(0xFF22C55E));

Widget _bar(AppScope a, double r, Color c) => ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Stack(
        children: [
          Container(height: 7, color: a.pal.line),
          FractionallySizedBox(
            widthFactor: r.clamp(0.0, 1.0).toDouble(),
            child: Container(height: 7, color: c),
          ),
        ],
      ),
    );

/// شاشة الخطة: ميزانيات + فواتير + أهداف (+ رابط المحافظ).
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  String _sub = '';

  Widget _menuRow(AppScope a, IconData ic, String label, String value, VoidCallback f) {
    final p = a.pal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: f,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(ic, color: a.acc[0], size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
            ),
            if (value.isNotEmpty)
              Text(value, style: TextStyle(color: p.mut, fontWeight: FontWeight.w600)),
            const SizedBox(width: 6),
            Icon(Icons.chevron_left_rounded, color: p.mut),
          ],
        ),
      ),
    );
  }

  Widget _group(AppScope a, String title, List<Widget> rows) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
              child: Text(title,
                  style: TextStyle(fontWeight: FontWeight.w700, color: a.pal.mut)),
            ),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(children: rows),
            ),
          ],
        ),
      );

  // ---------- فواتير ----------
  Future<void> _addBill() async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final n = TextEditingController(), m = TextEditingController(), dd = TextEditingController();
    await showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(t('add_bill'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: a.pal.text)),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: n,
            autofocus: true,
            style: TextStyle(color: a.pal.text),
            decoration: _dec(a, t('bill_name')),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: m,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(color: a.pal.text),
                  decoration: _dec(a, t('amount')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: dd,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: a.pal.text),
                  decoration: _dec(a, t('bill_day')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _btn(a, t('save'), () {
            final name = n.text.trim();
            final amt = parseAmount(m.text);
            final day = int.tryParse('${parseAmount(dd.text)?.toInt() ?? 0}') ?? 0;
            if (name.isEmpty || amt == null || amt <= 0 || day < 1 || day > 31) {
              _toast(context, t('fill_all'));
              return;
            }
            Navigator.pop(context);
            ref.read(appProvider.notifier).addBill(
                Bill('${DateTime.now().millisecondsSinceEpoch}', name, amt, day));
          }),
        ],
      ),
    );
    n.dispose();
    m.dispose();
    dd.dispose();
  }

  Future<void> _delBill(Bill b) async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: a.pal.panel,
        content: Text(t('del_bill_q'), style: TextStyle(color: a.pal.text)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('delete'), style: const TextStyle(color: Sem.exp))),
        ],
      ),
    );
    if (ok == true) ref.read(appProvider.notifier).delBill(b.id);
  }

  // ---------- أهداف ----------
  Future<void> _addGoal() async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final n = TextEditingController(), m = TextEditingController();
    await showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(t('add_goal'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: a.pal.text)),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: n,
            autofocus: true,
            style: TextStyle(color: a.pal.text),
            decoration: _dec(a, t('goal_name')),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: m,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(color: a.pal.text),
            decoration: _dec(a, t('goal_target')),
          ),
          const SizedBox(height: 14),
          _btn(a, t('save'), () {
            final name = n.text.trim();
            final amt = parseAmount(m.text);
            if (name.isEmpty || amt == null || amt <= 0) {
              _toast(context, t('goal_fill'));
              return;
            }
            Navigator.pop(context);
            ref.read(appProvider.notifier).addGoal(
                Goal('${DateTime.now().millisecondsSinceEpoch}', name, amt));
          }),
        ],
      ),
    );
    n.dispose();
    m.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final plan = PlanData.from(d.rest);
    final cd = CommitData.from(d.rest);
    final cur = d.settings.cur;
    final per = periodOf(d.settings.startDay, DateTime.now());
    final month = [
      for (final x in d.tx)
        if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
    ];

    String title = t('plan_title');
    Widget body;
    if (_sub == 'bud') {
      title = t('plan_bud');
      final by = <String, num>{};
      for (final x in month) {
        if (x.type == 'expense') by[x.cat] = (by[x.cat] ?? 0) + x.amt;
      }
      body = Column(children: [
        for (final c in kExpenseCats)
          _BudgetRow(
            key: ValueKey('bud-${c.$2}'),
            icon: c.$1,
            cat: c.$2,
            spent: by[c.$2] ?? 0,
            limit: plan.budgets[c.$2],
            cur: cur,
          ),
      ]);
    } else if (_sub == 'bills') {
      title = t('plan_bills');
      body = Column(
        children: [
          if (plan.bills.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(t('no_bills'), style: TextStyle(color: p.mut)),
            ),
          for (final b in plan.bills)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: p.glass,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.line),
              ),
              child: Row(
                children: [
                  const Text('🧾', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.name,
                            style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                        Text(t('due_day').replaceFirst('{d}', '${b.day}'),
                            style: TextStyle(fontSize: 12, color: p.mut)),
                      ],
                    ),
                  ),
                  Text('${fmtNum(b.amt)} $cur'.trim(),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: Sem.exp)),
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: p.mut, size: 20),
                    onPressed: () => _delBill(b),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          _btn(a, '➕ ${t('add_bill')}', _addBill, primary: false),
        ],
      );
    } else if (_sub == 'subs') {
      title = t('plan_subs');
      body = const SubsPage();
    } else if (_sub == 'rec') {
      title = t('plan_rec');
      body = const RecPage();
    } else if (_sub == 'gam') {
      title = t('plan_gam');
      body = const GamPage();
    } else if (_sub == 'goals') {
      title = t('plan_goals');
      body = Column(
        children: [
          if (plan.goals.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(t('no_goals'), style: TextStyle(color: p.mut)),
            ),
          for (final g in plan.goals)
            () {
              final sv = goalSaved(g, d.tx);
              final r = g.target > 0 ? sv / g.target : 0.0;
              return GestureDetector(
                onTap: () => showAppSheet(context, _GoalSheet(goalId: g.id)),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.glass,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('🎯', style: TextStyle(fontSize: 22)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(g.name,
                                style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                          ),
                          Text('${(r * 100).round()}%',
                              style: TextStyle(fontWeight: FontWeight.w800, color: a.acc[0])),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${fmtNum(sv)} / ${fmtNum(g.target)} $cur'.trim(),
                          style: TextStyle(fontSize: 12, color: p.mut)),
                      const SizedBox(height: 6),
                      _bar(a, r.toDouble(), a.acc[0]),
                    ],
                  ),
                ),
              );
            }(),
          const SizedBox(height: 6),
          _btn(a, '➕ ${t('add_goal')}', _addGoal, primary: false),
        ],
      );
    } else {
      body = Column(
        children: [
          const FixedCard(),
          _group(a, t('plan_planning'), [
            _menuRow(a, Icons.flag_rounded, t('plan_bud'),
                plan.budgets.isEmpty ? '' : '${plan.budgets.length}', () => setState(() => _sub = 'bud')),
          ]),
          _group(a, t('plan_commit'), [
            _menuRow(a, Icons.receipt_long_rounded, t('plan_bills'),
                plan.bills.isEmpty ? '' : '${plan.bills.length}', () => setState(() => _sub = 'bills')),
            _menuRow(a, Icons.tv_rounded, t('plan_subs'),
                cd.subs.isEmpty ? '' : '${cd.subs.length}', () => setState(() => _sub = 'subs')),
            _menuRow(a, Icons.repeat_rounded, t('plan_rec'),
                cd.recs.isEmpty ? '' : '${cd.recs.length}', () => setState(() => _sub = 'rec')),
            _menuRow(a, Icons.groups_rounded, t('plan_gam'),
                cd.gams.isEmpty ? '' : '${cd.gams.length}', () => setState(() => _sub = 'gam')),
          ]),
          _group(a, t('plan_goals_w'), [
            _menuRow(a, Icons.emoji_events_rounded, t('plan_goals'),
                plan.goals.isEmpty ? '' : '${plan.goals.length}', () => setState(() => _sub = 'goals')),
            _menuRow(a, Icons.account_balance_wallet_rounded, t('plan_wal'),
                '${d.wallets.length}', () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const WalletsScreen()))),
          ]),
        ],
      );
    }

    return PopScope(
      canPop: _sub.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _sub = '');
      },
      child: PageBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () =>
                          _sub.isEmpty ? Navigator.of(context).pop() : setState(() => _sub = ''),
                      icon: Icon(Icons.arrow_back_ios_new_rounded, color: p.text, size: 20),
                    ),
                    Expanded(
                      child: Text(title,
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                body,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// صف ميزانية فئة: المصروف + شريط تقدم + حقل الحد
class _BudgetRow extends ConsumerStatefulWidget {
  final String icon, cat, cur;
  final num spent;
  final num? limit;
  const _BudgetRow({
    super.key,
    required this.icon,
    required this.cat,
    required this.spent,
    required this.limit,
    required this.cur,
  });

  @override
  ConsumerState<_BudgetRow> createState() => _BudgetRowState();
}

class _BudgetRowState extends ConsumerState<_BudgetRow> {
  late final TextEditingController _c = TextEditingController(
      text: widget.limit == null
          ? ''
          : '${widget.limit == widget.limit!.truncate() ? widget.limit!.toInt() : widget.limit}');
  final FocusNode _f = FocusNode();

  void _save() => ref.read(appProvider.notifier).setBudget(widget.cat, parseAmount(_c.text));

  @override
  void initState() {
    super.initState();
    _f.addListener(() {
      if (!_f.hasFocus) _save();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final lim = widget.limit;
    final r = (lim != null && lim > 0) ? widget.spent / lim : 0.0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.glass,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          Text(widget.icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.cat,
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                Text(
                    '${a.tr.t('spent')} ${fmtNum(widget.spent)} ${widget.cur}${lim != null ? ' · ${(r * 100).round()}%' : ''}',
                    style: TextStyle(fontSize: 12, color: p.mut)),
                if (lim != null) ...[
                  const SizedBox(height: 6),
                  _bar(a, r.toDouble(), _barColor(r.toDouble())),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: TextField(
              controller: _c,
              focusNode: _f,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onSubmitted: (_) => _save(),
              style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
              decoration: _dec(a, '', hint: a.tr.t('no_limit')),
            ),
          ),
        ],
      ),
    );
  }
}

/// شيت الهدف: ركّن / اسحب / تعديل / مسح
class _GoalSheet extends ConsumerStatefulWidget {
  final String goalId;
  const _GoalSheet({required this.goalId});

  @override
  ConsumerState<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends ConsumerState<_GoalSheet> {
  final _amt = TextEditingController();
  TextEditingController? _name, _tgt;

  @override
  void dispose() {
    _amt.dispose();
    _name?.dispose();
    _tgt?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final g = PlanData.from(d.rest).goals.where((x) => x.id == widget.goalId).firstOrNull;
    if (g == null) return const SizedBox.shrink();
    final sv = goalSaved(g, d.tx);
    _name ??= TextEditingController(text: g.name);
    _tgt ??= TextEditingController(
        text: '${g.target == g.target.truncate() ? g.target.toInt() : g.target}');
    final n = ref.read(appProvider.notifier);

    void move(bool dep) {
      final v = parseAmount(_amt.text);
      if (v == null || v <= 0 || (!dep && v > sv + 0.001)) {
        _toast(context, t('bad_amount'));
        return;
      }
      n.goalMove(g, v, dep);
      Navigator.pop(context);
      _toast(context, dep && sv + v >= g.target ? t('goal_reached') : t('updated'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text('🎯 ${g.name}',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
              '${fmtNum(sv)} / ${fmtNum(g.target)} $cur · ${t('goal_left')} ${fmtNum(g.target > sv ? g.target - sv : 0)}',
              style: TextStyle(color: p.mut)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amt,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w800),
          decoration: _dec(a, t('amount')),
        ),
        const SizedBox(height: 10),
        _btn(a, t('goal_deposit'), () => move(true)),
        const SizedBox(height: 8),
        _btn(a, t('goal_withdraw'), () => move(false), primary: false),
        const SizedBox(height: 16),
        Text(t('goal_edit'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
        const SizedBox(height: 8),
        TextField(
          controller: _name,
          style: TextStyle(color: p.text),
          decoration: _dec(a, t('goal_name')),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _tgt,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text),
          decoration: _dec(a, t('goal_target')),
        ),
        const SizedBox(height: 10),
        _btn(a, t('save'), () {
          final nm = _name!.text.trim();
          final tv = parseAmount(_tgt!.text);
          if (nm.isEmpty || tv == null || tv <= 0) {
            _toast(context, t('goal_fill'));
            return;
          }
          n.updateGoal(g.id, nm, tv);
          Navigator.pop(context);
          _toast(context, t('updated'));
        }),
        const SizedBox(height: 8),
        _btn(a, '🗑 ${t('delete')}', () async {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: p.panel,
              content: Text(t('del_goal_q'), style: TextStyle(color: p.text)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
                TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(t('delete'), style: const TextStyle(color: Sem.exp))),
              ],
            ),
          );
          if (ok == true && mounted) {
            n.delGoal(g, sv);
            Navigator.pop(context);
          }
        }, primary: false, border: Sem.exp),
      ],
    );
  }
}

/// كروت الخطة في الرئيسية: فواتير الشهر + ميزانيات الشهر + رابط الإدارة.
class PlanCards extends ConsumerWidget {
  final List<Tx> month;
  final Period per;
  final int startDay;
  const PlanCards({super.key, required this.month, required this.per, required this.startDay});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final plan = PlanData.from(d.rest);
    final cur = d.settings.cur;
    final today = isoDay(DateTime.now());

    Widget card(Widget child, {VoidCallback? onTap}) => GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.glass,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.line),
            ),
            child: child,
          ),
        );

    Widget head(String s) => Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 8),
          child: Text(s, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.text)),
        );

    if (plan.bills.isEmpty && plan.budgets.isEmpty) {
      return card(
        Row(
          children: [
            const Text('🎯', style: TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('plan_cta'),
                      style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
                  Text(t('plan_cta_sub'), style: TextStyle(fontSize: 12, color: p.mut)),
                ],
              ),
            ),
            Icon(Icons.chevron_left_rounded, color: p.mut),
          ],
        ),
        onTap: () => openPlan(context),
      );
    }

    final by = <String, num>{};
    for (final x in month) {
      if (x.type == 'expense') by[x.cat] = (by[x.cat] ?? 0) + x.amt;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (plan.bills.isNotEmpty) ...[
          head(t('bills_month')),
          for (final b in plan.bills)
            () {
              final paid = billPaid(b, month);
              final late = !paid && billDueIso(b, per, startDay).compareTo(today) < 0;
              return card(
                Row(
                  children: [
                    Text(paid ? '✅' : '🧾', style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.name, style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                          Text(
                            paid
                                ? t('paid_ok')
                                : (late ? t('late') : t('due_day').replaceFirst('{d}', '${b.day}')),
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: late ? FontWeight.w800 : FontWeight.w500,
                                color: late ? Sem.exp : p.mut),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('${fmtNum(b.amt)} $cur'.trim(),
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: paid ? Sem.inc : Sem.exp)),
                        if (!paid)
                          Text(t('tap_pay'), style: TextStyle(fontSize: 10, color: p.mut)),
                      ],
                    ),
                  ],
                ),
                onTap: paid ? null : () => showAppSheet(context, _PayBillSheet(bill: b)),
              );
            }(),
        ],
        if (plan.budgets.isNotEmpty) ...[
          head(t('budgets_month')),
          card(
            Column(
              children: [
                for (final e in plan.budgets.entries)
                  () {
                    final sp = by[e.key] ?? 0;
                    final r = sp / e.value;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${catIcon(e.key)} ${e.key}',
                                  style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
                              Text('${fmtNum(sp)} / ${fmtNum(e.value)}',
                                  style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          _bar(a, r.toDouble(), _barColor(r.toDouble())),
                        ],
                      ),
                    );
                  }(),
              ],
            ),
          ),
        ],
        Center(
          child: GestureDetector(
            onTap: () => openPlan(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(t('manage_plan'),
                  style: TextStyle(fontWeight: FontWeight.w700, color: a.acc[0])),
            ),
          ),
        ),
      ],
    );
  }
}

class _PayBillSheet extends ConsumerWidget {
  final Bill bill;
  const _PayBillSheet({required this.bill});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final cur = ref.read(appProvider).settings.cur;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: Text('🧾', style: TextStyle(fontSize: 34))),
        const SizedBox(height: 6),
        Center(
          child: Text(bill.name,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 4),
        Center(child: Text(t('pay_now_q'), style: TextStyle(color: p.mut))),
        const SizedBox(height: 4),
        Center(
          child: Text('${fmtNum(bill.amt)} $cur'.trim(),
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        _btn(a, t('pay_now'), () {
          final n = ref.read(appProvider.notifier);
          n.payBill(bill);
          final w = budgetWarning(ref.read(appProvider), a.tr, 'expense', 'فواتير');
          Navigator.pop(context);
          _toast(context, w ?? t('paid_toast'));
        }),
        const SizedBox(height: 8),
        _btn(a, t('cancel'), () => Navigator.pop(context), primary: false),
      ],
    );
  }
}
