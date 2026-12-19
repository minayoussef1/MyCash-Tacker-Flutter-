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
import 'ios_nav_bar.dart';
import 'field_dec.dart';
import 'kit.dart';
import 'stack_menu.dart';
import 'stack_group.dart';
import 'widgets.dart';
import 'ios_feedback.dart';
import '../core/theme/tokens.dart';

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
  final bool hideName;
  const _OpenRow({
    this.hideName = false,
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
    final sub = StringBuffer(hideName ? '' : l.date);
    void add(String x) {
      if (sub.isNotEmpty) sub.write(' • ');
      sub.write(x);
    }
    if (old) add(t('from_prev'));
    if (late) add(t('late'));
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: Sp.x8),
        padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x10),
        decoration: BoxDecoration(
          color: iosSurfaceOf(p),
          borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: col.withValues(alpha: .22),
                borderRadius: BorderRadius.circular(Rd.m),
              ),
              child: Icon(debt ? CupertinoIcons.creditcard : CupertinoIcons.hand_raised,
                  size: 20, color: col),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(hideName ? d2a(l.date) : l.note,
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                  if (sub.isNotEmpty)
                    Text(sub.toString(),
                        style: TextStyle(
                            fontSize: Fs.small, color: late ? Sem.exp : p.mut)),
                  if (it.paid > 0)
                    Text(
                      t(debt ? 'repaid_debt' : 'repaid_loan')
                          .replaceFirst('{a}', fmtNum(it.paid))
                          .replaceFirst('{b}', fmtNum(l.amt)),
                      style: TextStyle(fontSize: Fs.small, color: p.mut),
                    ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(amtText(it.rem, cur).trim(),
                    style: TextStyle(fontWeight: FontWeight.w800, color: col)),
                Text(t(debt ? 'tap_settle' : 'tap_collect'),
                    style: TextStyle(fontSize: Fs.p10, color: p.mut)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// شخص واحد وكل بنوده المفتوحة (التجميع بالاسم المطابق بعد التقليم)
class _Person {
  final String name;
  final List<OpenItem> items;
  const _Person(this.name, this.items);
  num get rem => sumRem(items);
  String? get nearestDue {
    String? b;
    for (final i in items) {
      final v = i.due;
      if (v != null && (b == null || v.compareTo(b) < 0)) b = v;
    }
    return b;
  }
}

List<_Person> _groupPeople(List<OpenItem> l) {
  final m = <String, List<OpenItem>>{};
  for (final it in l) {
    (m[it.tx.note.trim()] ??= <OpenItem>[]).add(it);
  }
  final out = [for (final e in m.entries) _Person(e.key, e.value)];
  out.sort((a, b) => b.rem.compareTo(a.rem));
  return out;
}

String _countLabel(String Function(String) t, int n) => n == 1
    ? t('grp_n1')
    : n == 2
        ? t('grp_n2')
        : t('grp_n').replaceFirst('{n}', d2a(n));

/// صف شخص: إجمالي، عدد البنود، أقرب ميعاد، وسهم
class _PersonRow extends StatelessWidget {
  final _Person person;
  final bool debt;
  final String cur;
  final VoidCallback onTap;
  const _PersonRow({
    required this.person,
    required this.debt,
    required this.cur,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final col = debt ? const Color(0xFFF59E0B) : const Color(0xFF8B5CF6);
    final today = isoDay(DateTime.now());
    final nd = person.nearestDue;
    final late = nd != null && nd.compareTo(today) < 0;
    final name = person.name.isEmpty ? t('friend') : person.name;
    final sub = StringBuffer(_countLabel(t, person.items.length));
    if (nd != null) sub.write(' • ${t('grp_due').replaceFirst('{d}', d2a(nd))}');
    if (late) sub.write(' • ${t('late')}');
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: Sp.x8),
        padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x10),
        decoration: BoxDecoration(
          color: iosSurfaceOf(p),
          borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: col.withValues(alpha: .22),
                borderRadius: BorderRadius.circular(Rd.m),
              ),
              child: Text(name.substring(0, 1).toUpperCase(),
                  style: TextStyle(
                      fontSize: Fs.p18, fontWeight: FontWeight.w800, color: col)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                  Text(sub.toString(),
                      style: TextStyle(
                          fontSize: Fs.small, color: late ? Sem.exp : p.mut)),
                ],
              ),
            ),
            Text(amtText(person.rem.round(), cur).trim(),
                style: TextStyle(fontWeight: FontWeight.w800, color: col)),
            const SizedBox(width: 6),
            chev(context, size: 16),
          ],
        ),
      ),
    );
  }
}

/// مفتاح "حسب الشخص / كل البنود" (من غير أنيميشن)
class _GroupSwitch extends StatelessWidget {
  final bool on;
  final ValueChanged<bool> onChanged;
  const _GroupSwitch({required this.on, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    Widget seg(String label, bool v) {
      final sel = on == v;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(v),
          child: Container(
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: sel ? iosSurfaceOf(p) : Colors.transparent,
              borderRadius: BorderRadius.circular(Rd.xs),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: Fs.bodyS,
                    fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                    color: p.text)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(Sp.x2),
      decoration: BoxDecoration(
        color: p.inp,
        borderRadius: BorderRadius.circular(Rd.s),
      ),
      child: Row(children: [seg(t('grp_person'), true), seg(t('grp_all'), false)]),
    );
  }
}

/// ورقة الشخص: كل بنوده + سداد/استرداد الكل (بتأكيد)
class _PersonSheet extends ConsumerStatefulWidget {
  final String type;
  final String name;
  final BuildContext outer;
  const _PersonSheet({required this.type, required this.name, required this.outer});

  @override
  ConsumerState<_PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends ConsumerState<_PersonSheet> {
  bool _ask = false;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final per = periodOf(d.settings.startDay, DateTime.now());
    final debt = widget.type == 'borrow';
    final k = debt ? 'debt' : 'loan';
    final items = [
      for (final it in openOf(widget.type, d.tx))
        if (it.tx.note.trim() == widget.name) it
    ];
    final shown = widget.name.isEmpty ? t('friend') : widget.name;
    final total = amtText(sumRem(items).round(), cur).trim();

    Widget btn(String label, VoidCallback f, {bool primary = false}) => Padding(
          padding: const EdgeInsets.only(top: Sp.x8),
          child: GestureDetector(
            onTap: f,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary ? a.acc[0] : p.inp,
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: Fs.bodyL,
                      color: primary ? Colors.white : p.text)),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(shown,
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(
              t('grp_total')
                  .replaceFirst('{r}', total)
                  .replaceFirst('{c}', _countLabel(t, items.length)),
              style: TextStyle(fontSize: Fs.sub, color: p.mut)),
        ),
        const SizedBox(height: 12),
        for (final it in items)
          _OpenRow(
            it: it,
            hideName: true,
            cur: cur,
            periodStart: per.si,
            onTap: () {
              Navigator.pop(context);
              showRepaySheet(widget.outer, it.tx);
            },
          ),
        if (items.length > 1 && !_ask)
          btn(t('grp_all_$k').replaceFirst('{r}', total),
              () => setState(() => _ask = true),
              primary: true),
        if (items.length > 1 && _ask) ...[
          const SizedBox(height: 6),
          Text(
              t('grp_ask_$k')
                  .replaceFirst('{r}', total)
                  .replaceFirst('{n}', shown),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: Fs.sub, color: p.mut)),
          btn(t('confirm'), () {
            ref.read(appProvider.notifier).addRepayMany(
                [for (final it in items) it.tx], [for (final it in items) it.rem]);
            Navigator.pop(context);
            // (410) نجاح من غير رسالة.
          }, primary: true),
          btn(t('cancel'), () => setState(() => _ask = false)),
        ],
      ],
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
        padding: const EdgeInsets.symmetric(vertical: Sp.x10),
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
                  style: TextStyle(fontSize: Fs.bodyL, fontWeight: FontWeight.w700, color: p.text)),
            ),
            Text('${l.length} · ${fmtNum(sum.round())} $cur',
                style: TextStyle(fontSize: Fs.body, fontWeight: FontWeight.w700, color: p.mut)),
          ],
        ),
      );
    }

    return IosCard(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const DebtsScreen())),
      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x4),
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
  final bool embedded;
  const DebtsScreen({super.key, this.embedded = false});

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
    final grouped = d.rest['debtGroup'] != false;

    Widget total(String label, num v, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(Sp.x14),
            decoration: BoxDecoration(
              color: iosSurfaceOf(p),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: Fs.small, color: p.mut)),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(amtText(v.round(), cur).trim(),
                      style: TextStyle(
                          fontSize: Fs.titleL, fontWeight: FontWeight.w800, color: c)),
                ),
              ],
            ),
          ),
        );

    Widget section(String title, List<OpenItem> l, String type) => l.isEmpty
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: Sp.x16, bottom: Sp.x8),
                child: Text(title,
                    style: TextStyle(
                        fontSize: Fs.bodyL, fontWeight: FontWeight.w800, color: p.text)),
              ),
              if (grouped) ...[
                for (final g in _groupPeople(l))
                  _PersonRow(
                    person: g,
                    debt: type == 'borrow',
                    cur: cur,
                    onTap: () => showAppSheet(
                        context,
                        _PersonSheet(type: type, name: g.name, outer: context)),
                  ),
              ] else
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

    final kids = <Widget>[
              Row(
                children: [
                  total(t('total_loans'), sumRem(loans), const Color(0xFF8B5CF6)),
                  const SizedBox(width: 10),
                  total(t('total_debts'), sumRem(debts), const Color(0xFFF59E0B)),
                ],
              ),
              if (loans.isNotEmpty || debts.isNotEmpty) ...[
                const SizedBox(height: 12),
                _GroupSwitch(
                  on: grouped,
                  onChanged: (v) =>
                      ref.read(appProvider.notifier).setDebtGroup(v),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: Sp.x6, left: Sp.x4, right: Sp.x4),
                  child: Text(t(grouped ? 'grp_hint_on' : 'grp_hint_off'),
                      style: TextStyle(fontSize: Fs.small, color: p.mut)),
                ),
              ],
              if (loans.isEmpty && debts.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: EmptyState(
                      a: a,
                      icon: CupertinoIcons.checkmark_circle,
                      title: t('no_debts_yet'),
                      sub: t('no_debts_sub')),
                ),
              section(t('owed_to_me'), loans, 'loan'),
              section(t('i_owe'), debts, 'borrow'),
    ];
    if (embedded) {
      return LargeTitlePage(
        title: t('debts_title'),
        body: // (488) المحتوى بيفوت ورا الدوك: الحشو السفلي جوه الليستة.
              Padding(
                padding: EdgeInsets.zero,
                child: ListView(
            // (310) P2-01: حشو الصفحة 14 زي باقي الشاشات
            padding: EdgeInsets.fromLTRB(
                Sp.x14, Sp.x8, Sp.x14, dockBottomPad(context) + Sp.x12),
            children: kids,
          ),
              ),
      );
    }
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('debts_title'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x8, Sp.x14, Sp.x30),
          children: kids,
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
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(Sp.x16),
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
    final d = ref.read(appProvider);
    final cur = d.settings.cur;
    final l = widget.loan;
    final name = l.note.trim();
    final due = l.extra['due'] is String ? '${l.extra['due']}' : '';
    final msg = t('wa_msg')
        .replaceFirst('{n}', name.isEmpty ? t('friend') : name)
        .replaceFirst('{r}', amtText(rem, cur).trim())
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
    }
  }

  /// (417) المبلغ الجزئي لازم أكبر من صفر ومش أكتر من المتبقي.
  bool _partOk(num rem) {
    final amt = parseAmount(_amt.text) ?? 0;
    return amt > 0 && amt <= rem + 0.001;
  }

  void _do(num amt, num rem) {
    // (417) زر التأكيد بيتقفل؛ شبكة أمان.
    if (amt <= 0 || amt > rem + 0.001) return;
    ref.read(appProvider.notifier).addRepay(widget.loan, amt);
    Navigator.pop(context);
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

    Widget btn(String label, VoidCallback? f,
            {bool primary = false, IconData? icon}) => Padding(
          padding: const EdgeInsets.only(bottom: Sp.x8),
          child: GestureDetector(
            onTap: f,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary
                    ? (f == null ? a.acc[0].withValues(alpha: .35) : a.acc[0])
                    : p.inp,
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon,
                        size: 17,
                        color: primary
                            ? (f == null ? Colors.white.withValues(alpha: .7) : Colors.white)
                            : (f == null ? p.mut : p.text)),
                    const SizedBox(width: 7),
                  ],
                  Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: Fs.bodyL,
                            color: primary
                                ? (f == null ? Colors.white.withValues(alpha: .7) : Colors.white)
                                : (f == null ? p.mut : p.text))),
                  ),
                ],
              ),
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
                    fontSize: Fs.p26, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(l.note,
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 4),
        Center(child: Text(t('repay_q_$k'), style: TextStyle(color: p.mut))),
        const SizedBox(height: 4),
        Center(
          child: Text(
            t('remaining_of')
                .replaceFirst('{r}', amtText(rem, cur).trim())
                .replaceFirst('{a}', fmtNum(l.amt))
                .replaceFirst('{d}', l.date),
            style: TextStyle(fontSize: Fs.small, color: p.mut),
          ),
        ),
        const SizedBox(height: 14),
        btn('${t('repay_full_$k')} (${fmtNum(rem)})', () => _do(rem, rem),
            primary: true, icon: CupertinoIcons.checkmark_circle_fill),
        if (!_part)
          btn(t('repay_part_$k'), () => setState(() => _part = true),
              icon: CupertinoIcons.minus_circle)
        else ...[
          IosField(
            controller: _amt,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(color: p.text, fontWeight: FontWeight.w800, fontSize: Fs.p18),
            decoration: fieldDec(a, t('part_amt_$k')),
          ),
          const SizedBox(height: 8),
          btn(t('confirm'), _partOk(rem) ? () => _do(parseAmount(_amt.text) ?? 0, rem) : null),
          if (!_partOk(rem))
            Padding(
              padding: const EdgeInsets.only(bottom: Sp.x8),
              child: Text(t('bad_amount'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: Fs.small, color: p.mut)),
            ),
        ],
        if (!debt)
          btn(t('wa_remind'), () => _waRemind(rem),
              icon: CupertinoIcons.chat_bubble_text_fill),
        btn(t('repay_not_yet'), () {
          Navigator.pop(context);
        }),
      ],
    );
  }
}
