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
import 'category_symbols.dart';
import 'cat_picker.dart' show catColorOf;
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
import '../core/theme/sys.dart';

void openPlan(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const PlanScreen()));

InputDecoration _dec(AppScope a, String label, {String? hint}) =>
    fieldDec(a, label, hint: hint, dense: true);

/// (417) `null` يعني الزرار متعطّل: باهت ومش بيتداس.
Widget _btn(AppScope a, String label, VoidCallback? f,
        {bool primary = true, Color? border, IconData? icon}) =>
    GestureDetector(
      onTap: f,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary
              ? (f == null ? a.acc[0].withValues(alpha: .35) : a.acc[0])
              : a.pal.inp,
          borderRadius: BorderRadius.circular(Rd.l),
          border: primary ? null : Border.all(color: border ?? a.pal.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon,
                  size: 17,
                  color: f == null
                      ? a.pal.mut
                      : (primary ? Colors.white : (border ?? a.pal.text))),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: Fs.bodyL,
                      color: f == null
                          ? a.pal.mut
                          : (primary ? Colors.white : (border ?? a.pal.text)))),
            ),
          ],
        ),
      ),
    );

/// (417) سطر السبب تحت الزرار المتعطّل.
Widget _whyLine(AppScope a, String text) => Padding(
      padding: const EdgeInsets.only(top: Sp.x8),
      child: Text(text,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: Fs.small, color: a.pal.mut)),
    );

// (253) لون شريط الميزانية بقى تدرّج مستمر مش قفزات: أخضر لحد ٣٥٪، أصفر عند
// ٦٠٪، برتقالي عند ٨٥٪، وأحمر عند الحد — واللون بيتحرك مع طول الشريط.
const _rampStops = <(double, Color)>[
  (0.00, Sys.incomeLight),
  (0.35, Sys.incomeLight),
  (0.60, Color(0xFFEAB308)),
  (0.85, Sys.warningLight),
  (1.00, Sys.expenseLight),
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
  final Color? color;
  const _AnimatedBar(this.r, {this.color});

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
                child: Container(height: 7, color: widget.color ?? _barColor(r)),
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
  /// (490) الخطوات الفرعية (ميزانيات / فواتير / اشتراكات / مرتب / أقساط /
  /// أهداف / قاعدة) بقت راوت حقيقي فوق الخطة، فالسحب من الحافة وزرار الرجوع
  /// النظامي بيرجعوا للخطة زي أي شاشة جوه شاشة.
  final String initialSub;
  const PlanScreen({super.key, this.initialSub = ''});

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  String _sub = '';

  @override
  void initState() {
    super.initState();
    _sub = widget.initialSub;
  }

  /// (490) خطوة فرعية = راوت حقيقي فوق الخطة.
  void _openSub(String sub) => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PlanScreen(initialSub: sub)));

  /// لون الأيقونة المربعة على طريقة iOS حسب نوع الصف
  Color _iosTile(IconData ic) {
    if (ic == CupertinoIcons.flag_fill) return Sys.warningLight;
    if (ic == CupertinoIcons.doc_text_fill) return Sys.expenseLight;
    if (ic == CupertinoIcons.tv) return Sys.purpleLight;
    if (ic == CupertinoIcons.arrow_2_squarepath) return const Color(0xFF5AC8FA);
    if (ic == CupertinoIcons.person_2_fill) return Sys.incomeLight;
    if (ic == CupertinoIcons.star_circle_fill) return Sys.yellowLight;
    return Sys.blueLight;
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
    bool ok() {
      final amt = parseAmount(m.text);
      final day = parseAmount(dd.text)?.toInt() ?? 0;
      return n.text.trim().isNotEmpty && amt != null && amt > 0 && day >= 1 && day <= 31;
    }
    await showAppSheet(
      context,
      StatefulBuilder(builder: (context, setSB) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(t('add_bill'),
                style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: a.pal.text)),
          ),
          const SizedBox(height: 14),
          IosField(
            // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
            label: t('bill_name'),
            controller: n,
            autofocus: true,
            onChanged: (_) => setSB(() {}),
            style: TextStyle(color: a.pal.text),
            decoration: _dec(a, ''),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: IosField(
                  // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
                  label: t('amount'),
                  controller: m,
                  onChanged: (_) => setSB(() {}),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(color: a.pal.text),
                  decoration: _dec(a, '', hint: '0'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: IosField(
                  // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
                  label: t('bill_day'),
                  controller: dd,
                  onChanged: (_) => setSB(() {}),
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: a.pal.text),
                  decoration: _dec(a, '', hint: '0'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _btn(a, t('save'), ok()
              ? () {
                  final name = n.text.trim();
                  final amt = parseAmount(m.text)!;
                  final day = parseAmount(dd.text)!.toInt();
                  Navigator.pop(context);
                  ref.read(appProvider.notifier).addBill(
                      Bill('${DateTime.now().millisecondsSinceEpoch}', name, amt, day));
                }
              : null),
          if (!ok()) _whyLine(a, t('fill_all')),
        ],
      )),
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
    bool ok() {
      final amt = parseAmount(m.text);
      return n.text.trim().isNotEmpty && amt != null && amt > 0;
    }
    await showAppSheet(
      context,
      StatefulBuilder(builder: (context, setSB) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(t('add_goal'),
                style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: a.pal.text)),
          ),
          const SizedBox(height: 14),
          IosField(
            // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
            label: t('goal_name'),
            controller: n,
            autofocus: true,
            onChanged: (_) => setSB(() {}),
            style: TextStyle(color: a.pal.text),
            decoration: _dec(a, ''),
          ),
          const SizedBox(height: 10),
          IosField(
            // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
            label: t('goal_target'),
            controller: m,
            onChanged: (_) => setSB(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(color: a.pal.text),
            decoration: _dec(a, '', hint: '0'),
          ),
          const SizedBox(height: 14),
          _btn(a, t('save'), ok()
              ? () {
                  final name = n.text.trim();
                  final amt = parseAmount(m.text)!;
                  Navigator.pop(context);
                  ref.read(appProvider.notifier).addGoal(
                      Goal('${DateTime.now().millisecondsSinceEpoch}', name, amt));
                }
              : null),
          if (!ok()) _whyLine(a, t('goal_fill')),
        ],
      )),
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
                  Icon(CupertinoIcons.doc_text, size: 22, color: p.text),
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
                  Text(amtText(b.amt, cur).trim(),
                      style: TextStyle(fontWeight: FontWeight.w800, color: expText(p))),
                  PressDim(onTap: () => _delBill(b), child: Padding(padding: const EdgeInsets.all(Sp.x8), child: Icon(CupertinoIcons.trash, color: p.mut, size: 20))),
                ],
              ),
            ),
          const SizedBox(height: 6),
          _btn(a, t('add_bill'), _addBill,
              primary: false, icon: CupertinoIcons.add),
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
      title = t('rule_title').replaceFirst('{r}', ruleRatio());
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
                          Icon(CupertinoIcons.scope, size: 22, color: p.text),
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
          _btn(a, t('add_goal'), _addGoal,
              primary: false, icon: CupertinoIcons.add),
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
                plan.budgets.isEmpty ? '' : d2a(plan.budgets.length), () => _openSub('bud')),
            _menuRow(a, CupertinoIcons.chart_bar_fill, t('rule_title').replaceFirst('{r}', ruleRatio()),
                ruleM['on'] == true ? '50/30/20' : '', () => _openSub('rule')),
          ]),
          _group(a, t('plan_commit'), [
            _menuRow(a, CupertinoIcons.doc_text_fill, t('plan_bills'),
                plan.bills.isEmpty ? '' : d2a(plan.bills.length), () => _openSub('bills')),
            _menuRow(a, CupertinoIcons.tv, t('plan_subs'),
                cd.subs.isEmpty ? '' : d2a(cd.subs.length), () => _openSub('subs')),
            _menuRow(a, CupertinoIcons.arrow_2_squarepath, t('plan_rec'),
                cd.recs.isEmpty ? '' : d2a(cd.recs.length), () => _openSub('rec')),
            _menuRow(a, CupertinoIcons.person_2_fill, t('plan_gam'),
                cd.gams.isEmpty ? '' : d2a(cd.gams.length), () => _openSub('gam')),
          ]),
          _group(a, t('plan_goals_w'), [
            _menuRow(a, CupertinoIcons.star_circle_fill, t('plan_goals'),
                plan.goals.isEmpty ? '' : d2a(plan.goals.length), () => _openSub('goals')),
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

    // (490) مفيش PopScope بيبلع الرجوع: كل خطوة راوت، فالسحب من الحافة
    // بيرجع خطوة واحدة زي النظام.
    return PageBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x8, Sp.x16, Sp.x30),
              children: [
                Row(
                  children: [
                    PressDim(onTap: () => Navigator.of(context).maybePop(), child: Padding(padding: const EdgeInsets.all(Sp.x8), child: BackChevron(color: AppScope.of(context).acc[0]))),
                    Expanded(
                      // (393) عنوان الشاشة عقدة عنوان لقارئ الشاشة.
                      child: Semantics(
                        header: true,
                        // (503) العنوان وسطر الأيام في نفس الـText (سطر جديد
                        // جوّاه) عشان الاتنين يبدأوا من نفس الحرف على اليمين
                        // بالظبط — مش بلوكين منفصلين.
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(
                                text: title,
                                // (323) ٣٤ زي iOS
                                style: TextStyle(
                                    fontSize: Fs.largeTitle,
                                    fontWeight: FontWeight.w800,
                                    color: p.text)),
                            if (_sub == 'bud')
                              TextSpan(
                                  text: '\n'
                                      '${t('bud_days_left').replaceAll('{n}', d2a(daysLeftIn(per, DateTime.now())))}',
                                  style: TextStyle(
                                      fontSize: Fs.bodyS, color: p.mut)),
                          ]),
                        ),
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
    final hasLimit = lim != null && lim > 0;
    final r = hasLimit ? widget.spent / lim : 0.0;
    final over = hasLimit && widget.spent > lim;
    final t = a.tr.t;
    // (503) صف مضغوط زي «قبل»: اسم الفئة، تحته «صرفت ٣٠٠ من ٥٠٠ ج.م»،
    // والبار تحتها، والحقل على الطرف. الأيام بقت مرة واحدة في هيدر القسم.
    final line = hasLimit
        ? t('bud_spent_of')
            .replaceAll('{a}', fmtNum(widget.spent))
            .replaceAll('{b}', fmtNum(lim))
            .replaceAll('{cur}', widget.cur)
        : '${t('spent')} ${fmtNum(widget.spent)} ${widget.cur}';
    return Container(
      margin: const EdgeInsets.only(bottom: Sp.x8),
      padding: const EdgeInsets.all(Sp.x12),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 53),
        child: Row(
          children: [
            // (503) البادج: نفس شريحة الفئة الملوّنة اللي في الرئيسية
            // والسجل — مربّع ٤٠ بحواف ١٢٫٥ ورمز أبيض ١٩.
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: catColorOf(widget.cat),
                borderRadius: BorderRadius.circular(12.5),
              ),
              child:
                  Icon(categorySymbolOf(widget.cat), size: 19, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(catLabel(widget.cat),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.body,
                          fontWeight: FontWeight.w600,
                          color: p.text)),
                  const SizedBox(height: 2),
                  Text(line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: Fs.small, color: p.mut)),
                  if (hasLimit) ...[
                    const SizedBox(height: 6),
                    // (503) البار رمادي دايمًا، وأحمر بس لما يتعدّى.
                    _AnimatedBar(r.toDouble(),
                        color: over ? Sys.expenseLight : p.mut),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 84,
              child: IosField(
                controller: _c,
                focusNode: _f,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onSubmitted: (_) => _save(),
                showClear: false,
                style: TextStyle(
                    fontSize: Fs.sub, fontWeight: FontWeight.w700, color: p.text),
                decoration: _dec(a, '',
                    hint: hasLimit ? '' : a.tr.t('no_limit')),
              ),
            ),
          ],
        ),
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

    // (417) مبلغ الإيداع لازم أكبر من صفر، والسحب ما يعدّيش المسحوب.
    bool moveOk(bool dep) {
      final v = parseAmount(_amt.text);
      return v != null && v > 0 && (dep || v <= sv + 0.001);
    }

    bool goalOk() {
      final tv = parseAmount(_tgt!.text);
      return _name!.text.trim().isNotEmpty && tv != null && tv > 0;
    }

    void move(bool dep) {
      final v = parseAmount(_amt.text);
      // (417) الأزرار متعطّلة أصلًا؛ شبكة أمان.
      if (v == null || v <= 0 || (!dep && v > sv + 0.001)) return;
      n.goalMove(g, v, dep);
      Navigator.pop(context);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(g.name,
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
          // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
          label: t('amount'),
          controller: _amt,
          onChanged: (_) => setState(() {}),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text, fontSize: Fs.p18, fontWeight: FontWeight.w800),
          decoration: _dec(a, '', hint: '0'),
        ),
        const SizedBox(height: 10),
        _btn(a, t('goal_deposit'), moveOk(true) ? () => move(true) : null,
            icon: CupertinoIcons.plus),
        const SizedBox(height: 8),
        _btn(a, t('goal_withdraw'), moveOk(false) ? () => move(false) : null,
            primary: false, icon: CupertinoIcons.minus),
        if (!moveOk(false)) _whyLine(a, t('bad_amount')),
        const SizedBox(height: 16),
        Text(t('goal_edit'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
        const SizedBox(height: 8),
        IosField(
          // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
          label: t('goal_name'),
          controller: _name,
          onChanged: (_) => setState(() {}),
          style: TextStyle(color: p.text),
          decoration: _dec(a, ''),
        ),
        const SizedBox(height: 8),
        IosField(
          // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
          label: t('goal_target'),
          controller: _tgt,
          onChanged: (_) => setState(() {}),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text),
          decoration: _dec(a, '', hint: '0'),
        ),
        const SizedBox(height: 10),
        _btn(a, t('save'), goalOk()
            ? () {
                n.updateGoal(g.id, _name!.text.trim(), parseAmount(_tgt!.text)!);
                Navigator.pop(context);
              }
            : null),
        if (!goalOk()) _whyLine(a, t('goal_fill')),
        const SizedBox(height: 8),
        _btn(a, t('delete'), icon: CupertinoIcons.trash, () async {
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
            Icon(CupertinoIcons.scope, size: Fs.big, color: p.text),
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
                    Icon(paid ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.doc_text,
                        size: 22,
                        color: paid ? Sem.inc : p.text),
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
                        Text(amtText(b.amt, cur).trim(),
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
                              Text(catLabel(e.key),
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
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(CupertinoIcons.gear_alt_fill, size: 15, color: a.acc[0]),
                  const SizedBox(width: 6),
                  Text(t('manage_plan'),
                      style:
                          TextStyle(fontWeight: FontWeight.w700, color: a.acc[0])),
                ],
              ),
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
      if (mounted) {
        // (417) فشل الصورة: تنبيه واحد، والزرار اللي جرب تاني هو نفسه.
        showFailureAlert(context,
            title: t('att_img_fail'),
            message: t('att_img_fail'),
            actionLabel: t('ok'),
            onAction: () {});
      }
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
        Center(
            child: Icon(CupertinoIcons.doc_text, size: Fs.largeTitle, color: p.text)),
        const SizedBox(height: 6),
        Center(
          child: Text(bill.name,
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 4),
        Center(child: Text(t('pay_now_q'), style: TextStyle(color: p.mut))),
        const SizedBox(height: 4),
        Center(
          child: Text(amtText(bill.amt, cur).trim(),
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
                      : (_img == null ? t('att_camera') : t('bill_photo')),
                  () => _pick(true),
                  primary: false,
                  icon: _img == null ? CupertinoIcons.camera_fill : CupertinoIcons.checkmark_circle_fill),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _btn(a, t('att_gallery'),
                  () => _pick(false),
                  primary: false,
                  icon: CupertinoIcons.photo_fill),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _btn(a, t('pay_now'), () {
          final n = ref.read(appProvider.notifier);
          n.payBill(bill, img: _img);
          Navigator.pop(context);
        }, icon: CupertinoIcons.checkmark_circle_fill),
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
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        // (417) فشل الصورة: تنبيه واحد، والزرار اللي جرب تاني هو نفسه.
        showFailureAlert(context,
            title: t('att_img_fail'),
            message: t('att_img_fail'),
            actionLabel: t('ok'),
            onAction: () {});
      }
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
        Center(
            child: Icon(CupertinoIcons.checkmark_circle_fill,
                size: Fs.huge, color: Sem.inc)),
        const SizedBox(height: 6),
        Center(
          child: Text(bill.name,
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(amtText(bill.amt, cur).trim(),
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
              child: _btn(a, t('att_camera'),
                  () => _pick(true),
                  primary: false,
                  icon: CupertinoIcons.camera_fill),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _btn(a, t('att_gallery'),
                  () => _pick(false),
                  primary: false,
                  icon: CupertinoIcons.photo),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _btn(a, t('cancel'), () => Navigator.pop(context), primary: false),
      ],
    );
  }
}
