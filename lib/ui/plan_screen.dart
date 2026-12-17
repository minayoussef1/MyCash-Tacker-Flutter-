import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/commit_logic.dart';
import 'receipts_screen.dart';
import '../core/logic/finance.dart';
import '../core/logic/plan_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'commit_pages.dart';
import 'field_dec.dart';
import 'ios_list.dart';
import 'rule_screen.dart';
import 'stack_menu.dart';
import 'wallets_screen.dart';
import 'widgets.dart';
import '../core/storage/receipt_image.dart';
import 'ios_feedback.dart';
import '../core/theme/tokens.dart';
import 'kit.dart';

void openPlan(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const PlanScreen()));

void _toast(BuildContext c, String m) =>
    toast(c, m);

InputDecoration _dec(AppScope a, String label, {String? hint}) =>
    fieldDec(a, label, hint: hint, dense: true);

Widget _btn(AppScope a, String label, VoidCallback f, {bool primary = true, Color? border}) =>
    GestureDetector(
      onTap: f,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? a.acc[0] : a.pal.inp,
          borderRadius: BorderRadius.circular(Rd.l),
          border: primary ? null : Border.all(color: border ?? a.pal.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: Fs.bodyL,
                color: primary ? Colors.white : (border ?? a.pal.text))),
      ),
    );

// (253) لون شريط الميزانية بقى تدرّج مستمر مش قفزات: أخضر لحد ٣٥٪، أصفر عند
// ٦٠٪، برتقالي عند ٨٥٪، وأحمر عند الحد — واللون بيتحرك مع طول الشريط.
const _rampStops = <(double, Color)>[
  (0.00, Color(0xFF22C55E)),
  (0.35, Color(0xFF22C55E)),
  (0.60, Color(0xFFEAB308)),
  (0.85, Color(0xFFF97316)),
  (1.00, Color(0xFFEF4444)),
];

Color _barColor(double r) {
  final t = r.clamp(0.0, 1.0).toDouble();
  for (var i = 0; i < _rampStops.length - 1; i++) {
    final a0 = _rampStops[i].$1, c0 = _rampStops[i].$2;
    final a1 = _rampStops[i + 1].$1, c1 = _rampStops[i + 1].$2;
    if (t <= a1) {
      final f = a1 == a0 ? 0.0 : ((t - a0) / (a1 - a0)).clamp(0.0, 1.0);
      return Color.lerp(c0, c1, f) ?? c1;
    }
  }
  return _rampStops.last.$2;
}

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

/// (253) شريط الميزانية: بيكبر في ٣٠٠ مللي واللون بيتحرك مع الطول على طول،
/// ولما يعدّي الحد بيبقى أحمر — من غير أي نبضة أو رجّة.
class _AnimatedBar extends StatefulWidget {
  final double r;
  const _AnimatedBar(this.r);

  @override
  State<_AnimatedBar> createState() => _AnimatedBarState();
}

class _AnimatedBarState extends State<_AnimatedBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: noAnim ? 0 : 300), value: 1);
  late double _from = widget.r, _to = widget.r;

  @override
  void didUpdateWidget(covariant _AnimatedBar old) {
    super.didUpdateWidget(old);
    if (old.r == widget.r) return;
    _from = _shown;
    _to = widget.r;
    if (noAnim) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  double get _shown {
    final t = Curves.easeOutCubic.transform(_c.value);
    return _from + (_to - _from) * t;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final r = _shown.clamp(0.0, 1.0).toDouble();
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            children: [
              Container(height: 7, color: a.pal.line),
              FractionallySizedBox(
                widthFactor: r,
                child: Container(height: 7, color: _barColor(r)),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// شاشة الخطة: ميزانيات + فواتير + أهداف (+ رابط المحافظ).
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  String _sub = '';

  /// لون الأيقونة المربعة على طريقة iOS حسب نوع الصف
  Color _iosTile(IconData ic) {
    if (ic == CupertinoIcons.flag_fill) return const Color(0xFFFF9500);
    if (ic == CupertinoIcons.doc_text_fill) return const Color(0xFFFF3B30);
    if (ic == CupertinoIcons.tv) return const Color(0xFFAF52DE);
    if (ic == CupertinoIcons.arrow_2_squarepath) return const Color(0xFF5AC8FA);
    if (ic == CupertinoIcons.person_2_fill) return const Color(0xFF34C759);
    if (ic == CupertinoIcons.star_circle_fill) return const Color(0xFFFFCC00);
    return const Color(0xFF007AFF);
  }

  Widget _menuRow(AppScope a, IconData ic, String label, String value, VoidCallback f) =>
      IosRow(icon: ic, color: _iosTile(ic), label: label, value: value, onTap: f);

  Widget _group(AppScope a, String title, List<Widget> rows) => Padding(
        padding: const EdgeInsets.only(bottom: Sp.x14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x6),
              child: Text(title,
                  style: TextStyle(fontWeight: FontWeight.w700, color: a.pal.mut)),
            ),
            IosGroup(rows: rows),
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
                style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: a.pal.text)),
          ),
          const SizedBox(height: 14),
          IosField(
            controller: n,
            autofocus: true,
            style: TextStyle(color: a.pal.text),
            decoration: _dec(a, t('bill_name')),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: IosField(
                  controller: m,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(color: a.pal.text),
                  decoration: _dec(a, t('amount')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: IosField(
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
      builder: (ctx) => CupertinoAlertDialog(
        content: Text(t('del_bill_q'), style: TextStyle(color: a.pal.text)),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          CupertinoDialogAction(isDestructiveAction: true, onPressed: () => Navigator.pop(ctx, true), child: Text(t('delete'))),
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
                style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: a.pal.text)),
          ),
          const SizedBox(height: 14),
          IosField(
            controller: n,
            autofocus: true,
            style: TextStyle(color: a.pal.text),
            decoration: _dec(a, t('goal_name')),
          ),
          const SizedBox(height: 10),
          IosField(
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
        if (x.type == 'expense') by[x.cat] = (by[x.cat] ?? 0) + x.base;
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
          // (307) حالة فاضية موحّدة بدل سطر نص جوه كارت
          if (plan.bills.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.x24),
              child: EmptyState(
                  a: a, icon: CupertinoIcons.doc_text, title: t('no_bills')),
            ),
          for (final b in plan.bills)
            Container(
              margin: const EdgeInsets.only(bottom: Sp.x8),
              padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x8),
              decoration: BoxDecoration(
                color: iosSurfaceOf(p),
                borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
              ),
              child: Row(
                children: [
                  const Text('🧾', style: TextStyle(fontSize: Fs.p22)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.name,
                            style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                        Text(t('due_day').replaceFirst('{d}', d2a(b.day)),
                            style: TextStyle(fontSize: Fs.small, color: p.mut)),
                      ],
                    ),
                  ),
                  Text('${fmtNum(b.amt)} $cur'.trim(),
                      style: TextStyle(fontWeight: FontWeight.w800, color: expText(p))),
                  PressScale(onTap: () => _delBill(b), child: Padding(padding: const EdgeInsets.all(Sp.x8), child: Icon(CupertinoIcons.trash, color: p.mut, size: 20))),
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
    } else if (_sub == 'rule') {
      title = t('rule_title');
      body = const RulePage();
    } else if (_sub == 'goals') {
      title = t('plan_goals');
      body = Column(
        children: [
          if (plan.goals.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.x24),
              child: EmptyState(
                  a: a, icon: CupertinoIcons.flag, title: t('no_goals')),
            ),
          for (final g in plan.goals)
            () {
              final sv = goalSaved(g, d.tx);
              final r = g.target > 0 ? sv / g.target : 0.0;
              return GestureDetector(
                onTap: () => showAppSheet(context, _GoalSheet(goalId: g.id)),
                child: Container(
                  margin: const EdgeInsets.only(bottom: Sp.x8),
                  padding: const EdgeInsets.all(Sp.x12),
                  decoration: BoxDecoration(
                    color: iosSurfaceOf(p),
                    borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text('🎯', style: TextStyle(fontSize: Fs.p22)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(g.name,
                                style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                          ),
                          Text(d2a('${(r * 100).round()}%'),
                              style: TextStyle(fontWeight: FontWeight.w800, color: a.acc[0])),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('${fmtNum(sv)} / ${fmtNum(g.target)} $cur'.trim(),
                          style: TextStyle(fontSize: Fs.small, color: p.mut)),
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
      final ruleM = d.rest['rule'] is Map
          ? Map<String, dynamic>.from(d.rest['rule'] as Map)
          : <String, dynamic>{};
      body = Column(
        children: [
          // (311) P3-09: نفس عنوان المجموعة زي باقي كروت الشاشة
          _group(a, t('fixed_title'), [const FixedCard(showTitle: false)]),
          _group(a, t('plan_planning'), [
            _menuRow(a, CupertinoIcons.flag_fill, t('plan_bud'),
                plan.budgets.isEmpty ? '' : d2a(plan.budgets.length), () => setState(() => _sub = 'bud')),
            _menuRow(a, CupertinoIcons.chart_bar_fill, t('rule_title'),
                ruleM['on'] == true ? '50/30/20' : '', () => setState(() => _sub = 'rule')),
          ]),
          _group(a, t('plan_commit'), [
            _menuRow(a, CupertinoIcons.doc_text_fill, t('plan_bills'),
                plan.bills.isEmpty ? '' : d2a(plan.bills.length), () => setState(() => _sub = 'bills')),
            _menuRow(a, CupertinoIcons.tv, t('plan_subs'),
                cd.subs.isEmpty ? '' : d2a(cd.subs.length), () => setState(() => _sub = 'subs')),
            _menuRow(a, CupertinoIcons.arrow_2_squarepath, t('plan_rec'),
                cd.recs.isEmpty ? '' : d2a(cd.recs.length), () => setState(() => _sub = 'rec')),
            _menuRow(a, CupertinoIcons.person_2_fill, t('plan_gam'),
                cd.gams.isEmpty ? '' : d2a(cd.gams.length), () => setState(() => _sub = 'gam')),
          ]),
          _group(a, t('plan_goals_w'), [
            _menuRow(a, CupertinoIcons.star_circle_fill, t('plan_goals'),
                plan.goals.isEmpty ? '' : d2a(plan.goals.length), () => setState(() => _sub = 'goals')),
            _menuRow(a, CupertinoIcons.creditcard_fill, t('plan_wal'),
                d2a(d.wallets.length), () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const WalletsScreen()))),
            _menuRow(a, CupertinoIcons.doc_text_fill, t('receipts'),
                d2a(d.tx.where((x) => (x.extra['img'] as String?)?.isNotEmpty == true).length),
                () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const ReceiptsScreen()))),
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
              padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x8, Sp.x16, Sp.x30),
              children: [
                Row(
                  children: [
                    PressScale(onTap: () => _sub.isEmpty ? Navigator.of(context).pop() : setState(() => _sub = ''), child: Padding(padding: const EdgeInsets.all(Sp.x8), child: BackChevron(color: AppScope.of(context).acc[0]))),
                    Expanded(
                      // (393) عنوان الشاشة عقدة عنوان لقارئ الشاشة.
                      child: Semantics(
                        header: true,
                        child: Text(title,
                            // (323) ٣٤ زي iOS
                            style: TextStyle(
                                fontSize: Fs.largeTitle,
                                fontWeight: FontWeight.w800,
                                color: p.text)),
                      ),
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
      margin: const EdgeInsets.only(bottom: Sp.x8),
      padding: const EdgeInsets.all(Sp.x12),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
      ),
      child: Row(
        children: [
          Text(widget.icon, style: const TextStyle(fontSize: Fs.p22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(catLabel(widget.cat),
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                Text(
                    '${a.tr.t('spent')} ${fmtNum(widget.spent)} ${widget.cur}${lim != null ? ' · ${(r * 100).round()}%' : ''}',
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
                if (lim != null) ...[
                  const SizedBox(height: 6),
                  _AnimatedBar(r.toDouble()),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: IosField(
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
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 6),
        Center(
          child: Text(
              '${fmtNum(sv)} / ${fmtNum(g.target)} $cur · ${t('goal_left')} ${fmtNum(g.target > sv ? g.target - sv : 0)}',
              style: TextStyle(color: p.mut)),
        ),
        const SizedBox(height: 12),
        IosField(
          controller: _amt,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text, fontSize: Fs.p18, fontWeight: FontWeight.w800),
          decoration: _dec(a, t('amount')),
        ),
        const SizedBox(height: 10),
        _btn(a, t('goal_deposit'), () => move(true)),
        const SizedBox(height: 8),
        _btn(a, t('goal_withdraw'), () => move(false), primary: false),
        const SizedBox(height: 16),
        Text(t('goal_edit'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
        const SizedBox(height: 8),
        IosField(
          controller: _name,
          style: TextStyle(color: p.text),
          decoration: _dec(a, t('goal_name')),
        ),
        const SizedBox(height: 8),
        IosField(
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
            builder: (ctx) => CupertinoAlertDialog(
        content: Text(t('del_goal_q'), style: TextStyle(color: p.text)),
              actions: [
                CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
                CupertinoDialogAction(isDestructiveAction: true, onPressed: () => Navigator.pop(ctx, true), child: Text(t('delete'))),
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
            margin: const EdgeInsets.only(bottom: Sp.x8),
            padding: const EdgeInsets.all(Sp.x12),
            decoration: BoxDecoration(
              color: iosSurfaceOf(p),
              borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
            ),
            child: child,
          ),
        );

    Widget head(String s) => Padding(
          padding: const EdgeInsets.only(top: Sp.x10, bottom: Sp.x8),
          child: Text(s, style: TextStyle(fontSize: Fs.bodyL, fontWeight: FontWeight.w800, color: p.text)),
        );

    if (plan.bills.isEmpty && plan.budgets.isEmpty) {
      return card(
        Row(
          children: [
            const Text('🎯', style: TextStyle(fontSize: Fs.big)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('plan_cta'),
                      style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
                  Text(t('plan_cta_sub'), style: TextStyle(fontSize: Fs.small, color: p.mut)),
                ],
              ),
            ),
            Icon(chevIconOf(context, start: false), color: p.mut),
          ],
        ),
        onTap: () => openPlan(context),
      );
    }

    final by = <String, num>{};
    for (final x in month) {
      if (x.type == 'expense') by[x.cat] = (by[x.cat] ?? 0) + x.base;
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
                    Text(paid ? '✅' : '🧾', style: const TextStyle(fontSize: Fs.p22)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.name, style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                          Text(
                            paid
                                ? t('paid_ok')
                                : (late ? t('late') : t('due_day').replaceFirst('{d}', d2a(b.day))),
                            style: TextStyle(
                                fontSize: Fs.small,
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
                                color: paid ? incText(p) : expText(p))),
                        if (!paid)
                          Text(t('tap_pay'), style: TextStyle(fontSize: Fs.p10, color: p.mut)),
                      ],
                    ),
                  ],
                ),
                onTap: () => showAppSheet(
                    context,
                    paid
                        ? _PaidBillSheet(
                            bill: b, tx: month.firstWhere((x) => x.bill == b.id))
                        : _PayBillSheet(bill: b)),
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
                      padding: const EdgeInsets.symmetric(vertical: Sp.x6),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${catIcon(e.key)} ${catLabel(e.key)}',
                                  style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
                              Text('${fmtNum(sp)} / ${fmtNum(e.value)}',
                                  style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          _AnimatedBar(r.toDouble()),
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
              padding: const EdgeInsets.symmetric(vertical: Sp.x8),
              child: Text(t('manage_plan'),
                  style: TextStyle(fontWeight: FontWeight.w700, color: a.acc[0])),
            ),
          ),
        ),
      ],
    );
  }
}

class _PayBillSheet extends ConsumerStatefulWidget {
  final Bill bill;
  const _PayBillSheet({required this.bill});

  @override
  ConsumerState<_PayBillSheet> createState() => _PayBillSheetState();
}

class _PayBillSheetState extends ConsumerState<_PayBillSheet> {
  String? _img;
  bool _busy = false;

  Future<void> _pick(bool camera) async {
    if (_busy) return;
    final t = AppScope.of(context).tr.t;
    setState(() => _busy = true);
    try {
      final path = await ReceiptImage.pick(camera: camera);
      if (path != null && mounted) setState(() => _img = path);
    } catch (_) {
      if (mounted) _toast(context, t('att_img_fail'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final cur = ref.read(appProvider).settings.cur;
    final bill = widget.bill;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: Text('🧾', style: TextStyle(fontSize: Fs.largeTitle))),
        const SizedBox(height: 6),
        Center(
          child: Text(bill.name,
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 4),
        Center(child: Text(t('pay_now_q'), style: TextStyle(color: p.mut))),
        const SizedBox(height: 4),
        Center(
          child: Text('${fmtNum(bill.amt)} $cur'.trim(),
              style: TextStyle(fontSize: Fs.p22, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _btn(
                  a,
                  _busy
                      ? t('img_busy')
                      : (_img == null ? '📷 ${t('att_camera')}' : '✅ ${t('bill_photo')}'),
                  () => _pick(true),
                  primary: false),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _btn(a, '🖼️ ${t('att_gallery')}',
                  () => _pick(false),
                  primary: false),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _btn(a, t('pay_now'), () {
          final n = ref.read(appProvider.notifier);
          n.payBill(bill, img: _img);
          final w = budgetWarning(ref.read(appProvider), a.tr, 'expense', kCatBills);
          Navigator.pop(context);
          _toast(context, w ?? t('paid_toast'));
        }),
        const SizedBox(height: 8),
        _btn(a, t('cancel'), () => Navigator.pop(context), primary: false),
      ],
    );
  }
}

/// فاتورة اتدفعت خلاص: بنقدر نضيف صورتها من غير ما نمسح الدفعة.
class _PaidBillSheet extends ConsumerStatefulWidget {
  final Bill bill;
  final Tx tx;
  const _PaidBillSheet({required this.bill, required this.tx});

  @override
  ConsumerState<_PaidBillSheet> createState() => _PaidBillSheetState();
}

class _PaidBillSheetState extends ConsumerState<_PaidBillSheet> {
  bool _busy = false;

  Future<void> _pick(bool camera) async {
    if (_busy) return;
    final t = AppScope.of(context).tr.t;
    setState(() => _busy = true);
    try {
      final path = await ReceiptImage.pick(camera: camera);
      if (path == null || !mounted) return;
      ref.read(appProvider.notifier).setTxImg(widget.tx.id, path);
      _toast(context, t('photo_saved'));
      Navigator.pop(context);
    } catch (_) {
      if (mounted) _toast(context, t('att_img_fail'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final cur = ref.read(appProvider).settings.cur;
    final bill = widget.bill;
    final has = (widget.tx.extra['img'] as String?)?.isNotEmpty == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: Text('✅', style: TextStyle(fontSize: Fs.huge))),
        const SizedBox(height: 6),
        Center(
          child: Text(bill.name,
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text('${fmtNum(bill.amt)} $cur'.trim(),
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.mut)),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(t(has ? 'bill_photo' : 'bill_photo_add'),
              style: TextStyle(color: p.mut, fontSize: Fs.sub)),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _btn(a, '📷 ${t('att_camera')}',
                  () => _pick(true),
                  primary: false),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _btn(a, '🖼️ ${t('att_gallery')}',
                  () => _pick(false),
                  primary: false),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _btn(a, t('cancel'), () => Navigator.pop(context), primary: false),
      ],
    );
  }
}
