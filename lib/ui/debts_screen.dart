import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/logic/debt_logic.dart';
import '../core/logic/finance.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'stack_menu.dart';
import 'stack_group.dart';
import 'widgets.dart';

void openDebts(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const DebtsScreen()));

/// اختيار سلفة/دين مفتوح (من شاشة الإضافة) ثم شيت السداد.
void pickOpenSheet(BuildContext context, String type, {VoidCallback? onDone}) {
  showAppSheet(context, _PickOpen(type: type, onDone: onDone, outer: context));
}

void showRepaySheet(BuildContext context, Tx loan, {VoidCallback? onDone}) {
  showAppSheet(context, _RepaySheet(loan: loan, onDone: onDone));
}

/// صف سلفة/دين مفتوح
class _OpenRow extends StatelessWidget {
  final OpenItem it;
  final String cur;
  final String periodStart;
  final VoidCallback onTap;
  const _OpenRow({
    required this.it,
    required this.cur,
    required this.periodStart,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final l = it.tx;
    final debt = l.type == 'borrow';
    final col = debt ? const Color(0xFFF59E0B) : const Color(0xFF8B5CF6);
    final today = isoDay(DateTime.now());
    final old = periodStart.isNotEmpty && l.date.compareTo(periodStart) < 0;
    final late = it.due != null && it.due!.compareTo(today) < 0;
    final sub = StringBuffer(l.date);
    if (old) sub.write(' • ${t('from_prev')}');
    if (late) sub.write(' • ${t('late')}');
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: iosSurfaceOf(p),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: col.withValues(alpha: .22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(debt ? '💳' : '🤝', style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.note,
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                  Text(sub.toString(),
                      style: TextStyle(
                          fontSize: 12, color: late ? Sem.exp : p.mut)),
                  if (it.paid > 0)
                    Text(
                      t(debt ? 'repaid_debt' : 'repaid_loan')
                          .replaceFirst('{a}', fmtNum(it.paid))
                          .replaceFirst('{b}', fmtNum(l.amt)),
                      style: TextStyle(fontSize: 12, color: p.mut),
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${fmtNum(it.rem)} $cur'.trim(),
                    style: TextStyle(fontWeight: FontWeight.w800, color: col)),
                Text(t(debt ? 'tap_settle' : 'tap_collect'),
                    style: TextStyle(fontSize: 10, color: p.mut)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// كروت السلف والديون في الرئيسية
class DebtCards extends ConsumerWidget {
  final Period per;
  const DebtCards({super.key, required this.per});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final loans = openOf('loan', d.tx);
    final debts = openOf('borrow', d.tx);
    if (loans.isEmpty && debts.isEmpty) return const SizedBox.shrink();
    final cur = d.settings.cur;

    // ملخص مضغوط: صف لكل نوع، وضغطة واحدة تفتح شاشة الديون كاملة
    Widget row(String title, List<OpenItem> l, Color c) {
      final sum = l.fold<num>(0, (acc, x) => acc + x.rem);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
            ),
            Text('${l.length} · ${fmtNum(sum.round())} $cur',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.mut)),
          ],
        ),
      );
    }

    return IosCard(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const DebtsScreen())),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                if (loans.isNotEmpty) row(t('owed_to_me'), loans, const Color(0xFF34C759)),
                if (loans.isNotEmpty && debts.isNotEmpty)
                  Divider(height: 1, thickness: .5, color: p.line),
                if (debts.isNotEmpty) row(t('i_owe'), debts, const Color(0xFFFF3B30)),
              ],
            ),
          ),
          chev(context, size: 18),
        ],
      ),
    );
  }
}

/// شاشة الديون والسلف: ملخص + قايمتين
class DebtsScreen extends ConsumerWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final per = periodOf(d.settings.startDay, DateTime.now());
    final loans = openOf('loan', d.tx);
    final debts = openOf('borrow', d.tx);

    Widget total(String label, num v, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: iosSurfaceOf(p),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: p.mut)),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('${fmtNum(v.round())} $cur'.trim(),
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800, color: c)),
                ),
              ],
            ),
          ),
        );

    Widget section(String title, List<OpenItem> l) => l.isEmpty
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Text(title,
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800, color: p.text)),
              ),
              StackGroup(
                bare: true,
                frontInset: 8,
                bandRadius: 16,
                moreLabel: t('n_more').replaceFirst('{n}', d2a(l.length - 1)),
                rows: [
              for (final it in l)
                _OpenRow(
                  it: it,
                  cur: cur,
                  periodStart: per.si,
                  onTap: () => showRepaySheet(context, it.tx),
                ),
                ],
              ),
            ],
          );

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
            children: [
              IosSubHeader(title: t('debts_title')),
              Row(
                children: [
                  total(t('total_loans'), sumRem(loans), const Color(0xFF8B5CF6)),
                  const SizedBox(width: 10),
                  total(t('total_debts'), sumRem(debts), const Color(0xFFF59E0B)),
                ],
              ),
              if (loans.isEmpty && debts.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(30),
                  child: Text(t('no_debts_yet'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.mut, fontSize: 15)),
                ),
              section(t('owed_to_me'), loans),
              section(t('i_owe'), debts),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickOpen extends ConsumerWidget {
  final String type;
  final VoidCallback? onDone;
  final BuildContext outer;
  const _PickOpen({required this.type, required this.onDone, required this.outer});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final per = periodOf(d.settings.startDay, DateTime.now());
    final items = openOf(type, d.tx);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t(type == 'loan' ? 'owed_to_me' : 'i_owe'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(t(type == 'loan' ? 'no_open_loan' : 'no_open_debt'),
                textAlign: TextAlign.center, style: TextStyle(color: p.mut)),
          ),
        for (final it in items)
          _OpenRow(
            it: it,
            cur: d.settings.cur,
            periodStart: per.si,
            onTap: () {
              Navigator.pop(context);
              showRepaySheet(outer, it.tx, onDone: onDone);
            },
          ),
      ],
    );
  }
}

class _RepaySheet extends ConsumerStatefulWidget {
  final Tx loan;
  final VoidCallback? onDone;
  const _RepaySheet({required this.loan, this.onDone});

  @override
  ConsumerState<_RepaySheet> createState() => _RepaySheetState();
}

class _RepaySheetState extends ConsumerState<_RepaySheet> {
  bool _part = false;
  final _amt = TextEditingController();

  @override
  void dispose() {
    _amt.dispose();
    super.dispose();
  }

  /// تذكير واتساب: بيفتح واتساب برسالة جاهزة، وهو اللي يختار مين يبعتها.
  /// مفيش أي إرسال تلقائي.
  Future<void> _waRemind(num rem) async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final sm = ScaffoldMessenger.of(context);
    final d = ref.read(appProvider);
    final cur = d.settings.cur;
    final l = widget.loan;
    final name = l.note.trim();
    final due = l.extra['due'] is String ? '${l.extra['due']}' : '';
    final msg = t('wa_msg')
        .replaceFirst('{n}', name.isEmpty ? t('friend') : name)
        .replaceFirst('{r}', '${fmtNum(rem)} $cur'.trim())
        .replaceFirst('{d}', l.date)
        .replaceFirst('{due}',
            due.isEmpty ? '' : t('wa_due').replaceFirst('{d}', due));
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}');
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok) {
      await Clipboard.setData(ClipboardData(text: msg));
      sm.showSnackBar(SnackBar(content: Text(t('wa_copied'))));
    }
  }

  void _do(num amt, num rem) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final sm = ScaffoldMessenger.of(context);
    if (amt <= 0 || amt > rem + 0.001) {
      sm.showSnackBar(SnackBar(content: Text(t('bad_amount'))));
      return;
    }
    final debt = widget.loan.type == 'borrow';
    ref.read(appProvider.notifier).addRepay(widget.loan, amt);
    Navigator.pop(context);
    sm.showSnackBar(SnackBar(content: Text(t(debt ? 'settled_toast' : 'repaid_toast'))));
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final l = widget.loan;
    final debt = l.type == 'borrow';
    final rem = remaining(l, d.tx);
    final cur = d.settings.cur;
    final initial = l.note.trim().isEmpty ? '?' : l.note.trim().substring(0, 1).toUpperCase();
    final k = debt ? 'debt' : 'loan';

    Widget btn(String label, VoidCallback f, {bool primary = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: a.acc),
            ),
            child: Text(initial,
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(l.note,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 4),
        Center(child: Text(t('repay_q_$k'), style: TextStyle(color: p.mut))),
        const SizedBox(height: 4),
        Center(
          child: Text(
            t('remaining_of')
                .replaceFirst('{r}', '${fmtNum(rem)} $cur'.trim())
                .replaceFirst('{a}', fmtNum(l.amt))
                .replaceFirst('{d}', l.date),
            style: TextStyle(fontSize: 12, color: p.mut),
          ),
        ),
        const SizedBox(height: 14),
        btn('${t('repay_full_$k')} (${fmtNum(rem)})', () => _do(rem, rem), primary: true),
        if (!_part)
          btn(t('repay_part_$k'), () => setState(() => _part = true))
        else ...[
          TextField(
            controller: _amt,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(color: p.text, fontWeight: FontWeight.w800, fontSize: 18),
            decoration: InputDecoration(
              labelText: t('part_amt_$k'),
              labelStyle: TextStyle(color: p.mut),
              filled: true,
              fillColor: p.inp,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.line),
              ),
            ),
          ),
          const SizedBox(height: 8),
          btn(t('confirm'), () => _do(parseAmount(_amt.text) ?? 0, rem)),
        ],
        if (!debt) btn('📲 ${t('wa_remind')}', () => _waRemind(rem)),
        btn(t('repay_not_yet'), () {
          final sm = ScaffoldMessenger.of(context);
          Navigator.pop(context);
          sm.showSnackBar(SnackBar(content: Text(t('not_yet_toast'))));
        }),
      ],
    );
  }
}
