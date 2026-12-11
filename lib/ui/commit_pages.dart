import 'ios_list.dart';
import '../core/theme/tokens.dart';
import 'wheel_pickers.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/strings.dart';
import '../core/logic/commit_logic.dart';
import '../core/logic/plan_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'plan_screen.dart' show openPlan;
import 'stack_menu.dart';
import 'stack_group.dart';
import 'widgets.dart';
import '../core/i18n/names.dart';
import 'ios_feedback.dart';

void _toast(BuildContext c, String m) =>
    toast(c, m);

InputDecoration _dec(AppScope a, String label) => InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: a.pal.mut),
      filled: true,
      fillColor: a.pal.inp,
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Rd.l),
        borderSide: BorderSide(color: a.pal.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Rd.l),
        borderSide: BorderSide(color: a.pal.line),
      ),
    );

Widget _btn(AppScope a, String label, VoidCallback f,
        {bool primary = true, Color? color, Color? fg}) =>
    GestureDetector(
      onTap: f,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? (color ?? a.acc[0]) : a.pal.inp,
          borderRadius: BorderRadius.circular(Rd.l),
          border: primary ? null : Border.all(color: a.pal.line),
        ),
        child: Text(label,
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: Fs.bodyL,
                color: fg ?? (primary ? Colors.white : a.pal.text))),
      ),
    );

Widget _title(AppScope a, String s) => Center(
      child: Text(s,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: a.pal.text)),
    );

Widget _box(AppScope a, Widget child, {VoidCallback? onTap}) => GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: iosSurfaceOf(a.pal),
          borderRadius: BorderRadius.circular(Rd.xl),
        ),
        child: child,
      ),
    );

Future<bool> _confirm(BuildContext context, String q) async {
  final a = AppScope.of(context);
  final t = a.tr.t;
  final ok = await showIosAlert<bool>(
    context,
    content: Text(q, style: TextStyle(color: a.pal.text)),
    actions: [
      IosAlertAction(t('cancel'), null),
      IosAlertAction(t('delete'), true, destructive: true),
    ],
  );
  return ok == true;
}

String _dateStr(DateTime d) => isoOf(d.year, d.month, d.day);

Widget _walletDrop(AppScope a, List<Wallet> ws, String? v, ValueChanged<String> f, String label) =>
    InputDecorator(
      decoration: _dec(a, label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: v,
          isDense: true,
          isExpanded: true,
          dropdownColor: a.pal.panel,
          style: TextStyle(color: a.pal.text, fontSize: Fs.body),
          items: [
            for (final w in ws)
              DropdownMenuItem(value: w.id, child: Text('${w.ico} ${walletLabel(w.name)}')),
          ],
          onChanged: (x) => f(x ?? v ?? ws.first.id),
        ),
      ),
    );

// =====================================================================
// كارت المصاريف الثابتة (أول شاشة الخطة)
// =====================================================================
class FixedCard extends ConsumerWidget {
  const FixedCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final s = fixedSummary(d);
    final cur = d.settings.cur;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: IosCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t('fixed_title'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
            const SizedBox(height: 8),
            if (s.items.isEmpty)
              // (276) الحالة الفاضية بنفس مكوّن التطبيق
              EmptyState(
                a: a,
                icon: CupertinoIcons.doc_text,
                title: t('fixed_empty'),
              )
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${fmtNum(s.total.round())} $cur'.trim(),
                      style: TextStyle(fontSize: Fs.big, fontWeight: FontWeight.w800, color: p.text)),
                  if (s.pct != null)
                    // s.pct property عامة فمش بتتضيق تلقائي — الـ if فوق ضامن إنها موجودة
                    Text(t('fixed_pct').replaceFirst('{p}', d2a(s.pct!)),
                        style: TextStyle(fontWeight: FontWeight.w700, color: a.acc[0])),
                ],
              ),
              Text(t('fixed_total'), style: TextStyle(fontSize: Fs.small, color: p.mut)),
              const SizedBox(height: 8),
              for (final x in s.items.take(6))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Text(x.icon),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(x.name,
                            style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                      ),
                      Text(fmtNum(x.amt.round()),
                          style: TextStyle(color: p.text, fontWeight: FontWeight.w700)),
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

// =====================================================================
// الاشتراكات
// =====================================================================
String _subBadge(Tr tr, int d) {
  if (d < 0) return tr.t('sub_late');
  if (d == 0) return tr.t('sub_today');
  if (d == 1) return tr.t('sub_tomorrow');
  return tr.t('sub_in').replaceFirst('{n}', '$d');
}

class SubsPage extends ConsumerWidget {
  const SubsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final subs = [...CommitData.from(d.rest).subs]..sort((x, y) => x.next.compareTo(y.next));
    final tm = subs.fold<num>(0, (v, s) => v + s.monthly);

    Widget tot(String l, num v) => Expanded(
          child: _box(
            a,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l, style: TextStyle(fontSize: Fs.small, color: p.mut)),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('${fmtNum(v.round())} $cur'.trim(),
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
                ),
              ],
            ),
          ),
        );

    return Column(
      children: [
        if (subs.isEmpty)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(t('sub_none'), style: TextStyle(color: p.mut)),
          )
        else ...[
          Row(
            children: [
              tot(t('sub_total_m'), tm),
              const SizedBox(width: 8),
              tot(t('sub_total_y'), tm * 12),
            ],
          ),
          StackGroup(
            bare: true,
            frontInset: 8,
            bandRadius: 16,
            moreLabel: t('n_more').replaceFirst('{n}', d2a(subs.length - 1)),
            rows: [
          for (final s in subs)
            _box(
              a,
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: a.acc[0].withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(Rd.m),
                    ),
                    child: Text(s.cat == 'ترفيه' ? '📺' : catIcon(s.cat),
                        style: const TextStyle(fontSize: Fs.titleL)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.name, style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                        Text(
                            '${s.next} · ${t(s.cycle == 'y' ? 'cycle_y' : 'cycle_m')}'
                            '${daysTo(s.next) <= 3 ? ' · ${_subBadge(a.tr, daysTo(s.next))}' : ''}',
                            style: TextStyle(
                                fontSize: Fs.small,
                                color: daysTo(s.next) <= 3 ? Sem.exp : p.mut)),
                      ],
                    ),
                  ),
                  Text(fmtNum(s.amt),
                      style: TextStyle(fontWeight: FontWeight.w800, color: expText(p))),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      ref.read(appProvider.notifier).subPay(s);
                      final w = budgetWarning(ref.read(appProvider), a.tr, 'expense', s.cat);
                      _toast(context, w ?? t('paid_toast'));
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: p.inp,
                        borderRadius: BorderRadius.circular(Rd.m),
                        border: Border.all(color: p.line),
                      ),
                      child: Text(t('sub_paid_btn'),
                          style: TextStyle(fontSize: Fs.small, fontWeight: FontWeight.w700, color: p.text)),
                    ),
                  ),
                ],
              ),
              onTap: () => showAppSheet(context, SubForm(sub: s)),
            ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        _btn(a, '➕ ${t('sub_add')}', () => showAppSheet(context, const SubForm()), primary: false),
      ],
    );
  }
}

class SubForm extends ConsumerStatefulWidget {
  final Sub? sub;
  const SubForm({super.key, this.sub});

  @override
  ConsumerState<SubForm> createState() => _SubFormState();
}

class _SubFormState extends ConsumerState<SubForm> {
  late final _name = TextEditingController(text: widget.sub?.name ?? '');
  late final _amt = TextEditingController(
      text: widget.sub == null ? '' : '${widget.sub!.amt == widget.sub!.amt.truncate() ? widget.sub!.amt.toInt() : widget.sub!.amt}');
  late String _cycle = widget.sub?.cycle ?? 'm';
  late String _cat = widget.sub?.cat ?? 'ترفيه';
  late DateTime _next = _parse(widget.sub?.next) ?? DateTime.now();

  static DateTime? _parse(String? s) {
    if (s == null || s.length < 10) return null;
    return DateTime.tryParse(s.substring(0, 10));
  }

  @override
  void dispose() {
    _name.dispose();
    _amt.dispose();
    super.dispose();
  }

  void _save() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final name = _name.text.trim();
    final amt = parseAmount(_amt.text);
    if (name.isEmpty || amt == null || amt <= 0) {
      _toast(context, t('sub_fill'));
      return;
    }
    final n = ref.read(appProvider.notifier);
    final next = _dateStr(_next);
    final s = Sub(widget.sub?.id ?? 's${DateTime.now().millisecondsSinceEpoch}', name, amt,
        _cycle, next, _next.day, _cat,
        extra: widget.sub?.extra ?? const {});
    widget.sub == null ? n.addSub(s) : n.updateSub(s);
    Navigator.pop(context);
    _toast(context, t('updated'));
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(a, widget.sub == null ? t('sub_add') : t('sub_edit')),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          style: TextStyle(color: p.text),
          decoration: _dec(a, t('sub_name')),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _amt,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
          decoration: _dec(a, t('amount')),
        ),
        const SizedBox(height: 10),
        Seg<String>(
          value: _cycle,
          onChanged: (v) => setState(() => _cycle = v),
          items: [('m', t('cycle_m')), ('y', t('cycle_y'))],
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () async {
            final r = await pickDateWheel(
              context,
              initial: _next,
              first: DateTime(2000),
              last: DateTime(2100),
            );
            if (r != null) setState(() => _next = r);
          },
          child: InputDecorator(
            decoration: _dec(a, t('sub_next')),
            child: Text(_dateStr(_next), style: TextStyle(color: p.text)),
          ),
        ),
        const SizedBox(height: 10),
        Seg<String>(
          value: _cat,
          onChanged: (v) => setState(() => _cat = v),
          items: [for (final c in kExpenseCats) (c.$2, '${c.$1} ${catLabel(c.$2)}')],
        ),
        const SizedBox(height: 14),
        _btn(a, t('save'), _save),
        if (widget.sub != null) ...[
          const SizedBox(height: 8),
          _btn(a, '🗑 ${t('sub_del')}', () async {
            final ok = await _confirm(context, t('sub_del_q'));
            if (ok && mounted) {
              ref.read(appProvider.notifier).delSub(widget.sub!.id);
              Navigator.pop(context);
            }
          }, primary: false, fg: Sem.exp),
        ],
      ],
    );
  }
}

/// تنبيه الاشتراكات القريبة في الرئيسية (خلال 3 أيام)
class SubsAlert extends ConsumerWidget {
  const SubsAlert({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final due = [
      for (final s in CommitData.from(d.rest).subs)
        if (daysTo(s.next) <= 3) (s, daysTo(s.next))
    ]..sort((x, y) => x.$2.compareTo(y.$2));
    if (due.isEmpty) return const SizedBox.shrink();
    return _box(
      a,
      Column(
        children: [
          for (final o in due.take(2))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0x38F59E0B),
                      borderRadius: BorderRadius.circular(Rd.m),
                    ),
                    child: const Text('🔔', style: TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(o.$1.name,
                            style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                        Text(
                          o.$2 < 0
                              ? t('sub_renew_late')
                              : o.$2 == 0
                                  ? t('sub_renew_today')
                                  : o.$2 == 1
                                      ? t('sub_renew_tom')
                                      : t('sub_renew_in').replaceFirst('{n}', d2a(o.$2)),
                          style: TextStyle(fontSize: Fs.small, color: p.mut),
                        ),
                      ],
                    ),
                  ),
                  Text('${fmtNum(o.$1.amt)} $cur'.trim(),
                      style: TextStyle(fontWeight: FontWeight.w800, color: expText(p))),
                ],
              ),
            ),
        ],
      ),
      onTap: () => openPlan(context),
    );
  }
}

// =====================================================================
// العمليات المتكررة
// =====================================================================

/// أيام الأسبوع المحفوظة في العملية المتكررة (1 = الاتنين ... 7 = الحد)
List<int> _daysOf(dynamic v) {
  if (v is! List) return <int>[];
  final out = <int>[];
  for (final x in v) {
    final wd = x is num ? x.toInt() : (int.tryParse('$x') ?? 0);
    if (wd >= 1 && wd <= 7 && !out.contains(wd)) out.add(wd);
  }
  out.sort();
  return out;
}

String _daysLabel(List<int> days, String lang) =>
    [for (final d in days) wdNames(lang, short: true)[d - 1]].join(' · ');

Widget _wdChips(AppScope a, List<int> sel, void Function(int) onTap) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var wd = 1; wd <= 7; wd++)
          GestureDetector(
            onTap: () => onTap(wd),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: sel.contains(wd)
                    ? a.acc[0].withValues(alpha: .16)
                    : a.pal.inp,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: sel.contains(wd) ? a.acc[0] : a.pal.line),
              ),
              child: Text(wdNames(a.tr.lang, short: true)[wd - 1],
                  style: TextStyle(
                      fontSize: Fs.sub,
                      fontWeight: FontWeight.w700,
                      color: sel.contains(wd) ? a.acc[0] : a.pal.text)),
            ),
          ),
      ],
    );

class RecPage extends ConsumerWidget {
  const RecPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final recs = CommitData.from(d.rest).recs;
    return Column(
      children: [
        if (recs.isEmpty)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(t('rec_none'), style: TextStyle(color: p.mut)),
          ),
        for (final r in recs)
          _box(
            a,
            Row(
              children: [
                Text(r.type == 'income' ? '💰' : '🔁', style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.name, style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                      Text(
                          r.extra['freq'] == 'b'
                              ? '${t('rec_every2').replaceFirst('{d}', wdNames(a.tr.lang)[r.day.clamp(1, 7).toInt() - 1])} • ${catLabel(r.cat)}'
                              : _daysOf(r.extra['days']).isNotEmpty
                              ? '${t('rec_days_line').replaceFirst('{d}', _daysLabel(_daysOf(r.extra['days']), a.tr.lang))} • ${catLabel(r.cat)}'
                              : '${t('rec_day_line').replaceFirst('{d}', d2a(r.day))} • ${catLabel(r.cat)}',
                          style: TextStyle(fontSize: Fs.small, color: p.mut)),
                    ],
                  ),
                ),
                Text('${fmtNum(r.amt)} $cur'.trim(),
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: r.type == 'income' ? incText(p) : expText(p))),
              ],
            ),
            onTap: () => showAppSheet(context, _RecEdit(rec: r)),
          ),
        const SizedBox(height: 6),
        _btn(a, '➕ ${t('rec_add')}', () => showAppSheet(context, const _RecAdd()), primary: false),
      ],
    );
  }
}

class _RecAdd extends ConsumerStatefulWidget {
  const _RecAdd();

  @override
  ConsumerState<_RecAdd> createState() => _RecAddState();
}

class _RecAddState extends ConsumerState<_RecAdd> {
  String _key = 'expense|${kExpenseCats.first.$2}';
  bool _week = false;
  final List<int> _days = [];
  final _name = TextEditingController(), _amt = TextEditingController(), _day = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _amt.dispose();
    _day.dispose();
    super.dispose();
  }

  void _save() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final amt = parseAmount(_amt.text);
    final day = parseAmount(_day.text)?.toInt() ?? 0;
    if (amt == null || amt <= 0) {
      _toast(context, t('fill_all'));
      return;
    }
    if (_week && _days.isEmpty) {
      _toast(context, t('rec_days_err'));
      return;
    }
    if (!_week && (day < 1 || day > 31)) {
      _toast(context, t('fill_all'));
      return;
    }
    final parts = _key.split('|');
    final ty = parts[0], cat = parts[1];
    final now = DateTime.now();
    final nx = day > now.day ? now : DateTime(now.year, now.month + 1, 1);
    ref.read(appProvider.notifier).addRec(RecItem(
          'r${now.millisecondsSinceEpoch}', ty, cat,
          _name.text.trim().isEmpty ? cat : _name.text.trim(), amt,
          _week ? 1 : day, ymOf(_week ? now : nx),
          extra: _week
              ? {'days': _days, 'from': isoDay(now), 'lastDay': ''}
              : const {},
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(a, t('rec_add')),
        const SizedBox(height: 12),
        Seg<String>(
          value: _key,
          onChanged: (v) => setState(() => _key = v),
          items: [
            for (final c in kExpenseCats) ('expense|${c.$2}', '${c.$1} ${catLabel(c.$2)}'),
            for (final c in kIncomeCats) ('income|${c.$2}', '${c.$1} ${catLabel(c.$2)} (${t('type_income')})'),
          ],
        ),
        const SizedBox(height: 12),
        Seg<String>(
          value: _week ? 'w' : 'm',
          onChanged: (v) => setState(() => _week = v == 'w'),
          items: [('m', t('rec_mode_month')), ('w', t('rec_mode_days'))],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          style: TextStyle(color: p.text),
          decoration: _dec(a, t('note')),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _amt,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                decoration: _dec(a, t('amount')),
              ),
            ),
            if (!_week) ...[
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _day,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
                  decoration: _dec(a, t('rec_day')),
                ),
              ),
            ],
          ],
        ),
        if (_week) ...[
          const SizedBox(height: 12),
          Text(t('rec_days_hint'),
              style: TextStyle(fontSize: Fs.small, fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 8),
          _wdChips(a, _days, (wd) {
            setState(() {
              if (_days.contains(wd)) {
                _days.remove(wd);
              } else {
                _days.add(wd);
              }
            });
          }),
        ],
        const SizedBox(height: 14),
        _btn(a, t('save'), _save),
      ],
    );
  }
}

class _RecEdit extends ConsumerStatefulWidget {
  final RecItem rec;
  const _RecEdit({required this.rec});

  @override
  ConsumerState<_RecEdit> createState() => _RecEditState();
}

class _RecEditState extends ConsumerState<_RecEdit> {
  late final _amt = TextEditingController(
      text: '${widget.rec.amt == widget.rec.amt.truncate() ? widget.rec.amt.toInt() : widget.rec.amt}');
  late final _day = TextEditingController(text: '${widget.rec.day}');
  late List<int> _days = _daysOf(widget.rec.extra['days']);

  @override
  void dispose() {
    _amt.dispose();
    _day.dispose();
    super.dispose();
  }

  void _applyDays() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final amt = parseAmount(_amt.text);
    if (amt == null || amt <= 0) {
      _toast(context, t('bad_amount'));
      return;
    }
    if (_days.isEmpty) {
      _toast(context, t('rec_days_err'));
      return;
    }
    ref.read(appProvider.notifier).updateRecDays(widget.rec.id, amt, _days);
    Navigator.pop(context);
    _toast(context, t('updated'));
  }

  void _apply(bool now) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final amt = parseAmount(_amt.text);
    final day = parseAmount(_day.text)?.toInt() ?? 0;
    if (amt == null || amt <= 0 || day < 1 || day > 31) {
      _toast(context, t('bad_amount'));
      return;
    }
    ref.read(appProvider.notifier).updateRec(widget.rec.id, amt, day, now);
    Navigator.pop(context);
    _toast(context, t('updated'));
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    if (_days.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(a, '${widget.rec.type == 'income' ? '💰' : '🔁'} ${widget.rec.name}'),
          const SizedBox(height: 4),
          Center(
            child: Text(
                '${t('rec_days_line').replaceFirst('{d}', _daysLabel(_days, a.tr.lang))} · ${t('rec_edit')}',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.mut)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amt,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
            decoration: _dec(a, t('amount')),
          ),
          const SizedBox(height: 12),
          Text(t('rec_days_hint'),
              style: TextStyle(fontSize: Fs.small, fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 8),
          _wdChips(a, _days, (wd) {
            setState(() {
              if (_days.contains(wd)) {
                _days.remove(wd);
              } else {
                _days.add(wd);
              }
            });
          }),
          const SizedBox(height: 14),
          _btn(a, t('save'), _applyDays),
          const SizedBox(height: 8),
          _btn(a, '🗑 ${t('delete')}', () async {
            final ok = await _confirm(context, t('rec_del_q'));
            if (ok && mounted) {
              ref.read(appProvider.notifier).delRec(widget.rec.id);
              Navigator.pop(context);
            }
          }, primary: false, fg: Sem.exp),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(a, '${widget.rec.type == 'income' ? '💰' : '🔁'} ${widget.rec.name}'),
        const SizedBox(height: 4),
        Center(child: Text(t('rec_edit'), style: TextStyle(color: p.mut))),
        const SizedBox(height: 12),
        TextField(
          controller: _amt,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
          decoration: _dec(a, t('amount')),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _day,
          keyboardType: TextInputType.number,
          style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
          decoration: _dec(a, t('rec_day')),
        ),
        const SizedBox(height: 14),
        _btn(a, t('rec_from_now'), () => _apply(true)),
        const SizedBox(height: 8),
        _btn(a, t('rec_from_next'), () => _apply(false), primary: false),
        const SizedBox(height: 8),
        _btn(a, '🗑 ${t('delete')}', () async {
          final ok = await _confirm(context, t('rec_del_q'));
          if (ok && mounted) {
            ref.read(appProvider.notifier).delRec(widget.rec.id);
            Navigator.pop(context);
          }
        }, primary: false, fg: Sem.exp),
      ],
    );
  }
}

// =====================================================================
// الجمعيات
// =====================================================================
class GamPage extends ConsumerWidget {
  const GamPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final lang = d.settings.lang;
    final gams = CommitData.from(d.rest).gams;
    final now = DateTime.now();
    final curYm = ymOf(now);

    Widget line(String l, String v, {Color? c}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l, style: TextStyle(color: p.mut)),
              Text(v, style: TextStyle(fontWeight: FontWeight.w700, color: c ?? p.text)),
            ],
          ),
        );

    return Column(
      children: [
        if (gams.isEmpty)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(t('gam_none'), style: TextStyle(color: p.mut)),
          ),
        StackGroup(
          bare: true,
          frontInset: 8,
          bandRadius: 16,
          moreLabel: t('n_more').replaceFirst('{n}', d2a(gams.length - 1)),
          rows: [
        for (final g in gams)
          () {
            final ms = gamMonths(g, now);
            final paid = ms.where((m) => gamPaidOf(g, m, d.tx)).length;
            final got = gamGot(g, d.tx);
            final turnYm = ms.isEmpty ? '' : ms[(g.turn - 1).clamp(0, ms.length - 1).toInt()];
            final nx = gamNextMonth(g, d.tx, now);
            final canGet = !got && turnYm.isNotEmpty && curYm.compareTo(turnYm) >= 0;
            final left = (g.months - paid) * g.pay;
            final started = ms.isNotEmpty && curYm.compareTo(ms.first) >= 0;
            final r = g.months > 0 ? paid / g.months : 0.0;
            return _box(
              a,
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(g.name,
                            style: TextStyle(
                                fontSize: Fs.bodyL, fontWeight: FontWeight.w800, color: p.text)),
                      ),
                      GestureDetector(
                        onTap: () async {
                          final ok = await _confirm(context, t('gam_del_q'));
                          if (ok) ref.read(appProvider.notifier).delGam(g.id);
                        },
                        child: Icon(CupertinoIcons.delete, color: p.mut, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Stack(
                      children: [
                        Container(height: 7, color: p.line),
                        FractionallySizedBox(
                          widthFactor: r.clamp(0.0, 1.0).toDouble(),
                          child: Container(height: 7, color: a.acc[0]),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  line(t('gam_paid'), '$paid / ${g.months} ${t('gam_month_unit')}'),
                  line(t('gam_amt'),
                      '${fmtNum(g.pay)} $cur${g.hands > 1 ? ' (${g.hands} ${t('gam_hands_unit')})' : ''}'),
                  line(t('gam_your_turn'),
                      '${t('gam_month_unit')} ${d2a(g.turn)} • ${monthLabel(turnYm, lang)}'),
                  line(t('gam_you_get'), '${fmtNum(g.pool)} $cur${got ? ' ✅' : ''}', c: Sem.inc),
                  line(t('gam_remaining'), '${fmtNum(left)} $cur'),
                  if (!started && ms.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('${t('gam_starts_in')} ${monthLabel(ms.first, lang)}',
                          style: TextStyle(fontSize: Fs.small, color: p.mut)),
                    ),
                  if (nx != null) ...[
                    const SizedBox(height: 8),
                    _btn(a, t('gam_pay_btn').replaceFirst('{m}', monthLabel(nx, lang)), () {
                      final w = (g.w != null && d.wallets.any((x) => x.id == g.w))
                          ? g.w
                          : (d.wallets.isEmpty ? null : d.wallets.first.id);
                      ref.read(appProvider.notifier).gamPayNow(g, nx, w, t('gam_note_pay'));
                      _toast(context, t('gam_pay_done'));
                    }),
                  ],
                  if (canGet) ...[
                    const SizedBox(height: 8),
                    _btn(a, t('gam_get_btn'),
                        () => showAppSheet(context, _GamGet(gam: g)),
                        color: const Color(0xFF10B981)),
                  ],
                ],
              ),
            );
          }(),
          ],
        ),
        const SizedBox(height: 6),
        _btn(a, '➕ ${t('gam_add')}', () => showAppSheet(context, const _GamForm()), primary: false),
      ],
    );
  }
}

class _GamForm extends ConsumerStatefulWidget {
  const _GamForm();

  @override
  ConsumerState<_GamForm> createState() => _GamFormState();
}

class _GamFormState extends ConsumerState<_GamForm> {
  final _name = TextEditingController(), _amt = TextEditingController(),
      _n = TextEditingController(), _turn = TextEditingController(), _hands = TextEditingController();
  DateTime _start = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String? _w;

  @override
  void initState() {
    super.initState();
    final d = ref.read(appProvider);
    final last = d.rest['lastW'];
    _w = d.wallets.any((x) => x.id == last)
        ? '$last'
        : (d.wallets.isEmpty ? null : d.wallets.first.id);
  }

  @override
  void dispose() {
    for (final c in [_name, _amt, _n, _turn, _hands]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final name = _name.text.trim();
    final amt = parseAmount(_amt.text);
    final n = parseAmount(_n.text)?.toInt() ?? 0;
    final turn = parseAmount(_turn.text)?.toInt() ?? 0;
    final hands = parseAmount(_hands.text)?.toInt() ?? 1;
    if (name.isEmpty || amt == null || amt <= 0 || n <= 1 || turn < 1 || turn > n) {
      _toast(context, t('gam_fill'));
      return;
    }
    ref.read(appProvider.notifier).addGam(Gam(
          '${DateTime.now().millisecondsSinceEpoch}', name, amt, n, turn,
          hands < 1 ? 1 : hands, ymOf(_start), w: _w,
        ));
    Navigator.pop(context);
    _toast(context, t('gam_added'));
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    Widget numField(TextEditingController c, String l) => Expanded(
          child: TextField(
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
            decoration: _dec(a, l),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(a, t('gam_add')),
        const SizedBox(height: 12),
        TextField(controller: _name, style: TextStyle(color: p.text), decoration: _dec(a, t('gam_name'))),
        const SizedBox(height: 10),
        Row(children: [numField(_amt, t('gam_amt')), const SizedBox(width: 10), numField(_n, t('gam_months'))]),
        const SizedBox(height: 10),
        Row(children: [numField(_turn, t('gam_turn')), const SizedBox(width: 10), numField(_hands, t('gam_hands'))]),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () async {
            final r = await pickDateWheel(
              context,
              initial: _start,
              first: DateTime(2000),
              last: DateTime(2100),
            );
            if (r != null) setState(() => _start = DateTime(r.year, r.month, 1));
          },
          child: InputDecorator(
            decoration: _dec(a, t('gam_start')),
            child: Text(monthLabel(ymOf(_start), d.settings.lang), style: TextStyle(color: p.text)),
          ),
        ),
        if (d.wallets.length > 1) ...[
          const SizedBox(height: 10),
          _walletDrop(a, d.wallets, _w, (v) => setState(() => _w = v), t('gam_wallet')),
        ],
        const SizedBox(height: 14),
        _btn(a, t('gam_save'), _save),
      ],
    );
  }
}

class _GamGet extends ConsumerStatefulWidget {
  final Gam gam;
  const _GamGet({required this.gam});

  @override
  ConsumerState<_GamGet> createState() => _GamGetState();
}

class _GamGetState extends ConsumerState<_GamGet> {
  late final _amt = TextEditingController(
      text: '${widget.gam.pool == widget.gam.pool.truncate() ? widget.gam.pool.toInt() : widget.gam.pool}');
  String? _w;

  @override
  void initState() {
    super.initState();
    final d = ref.read(appProvider);
    final g = widget.gam;
    _w = (g.w != null && d.wallets.any((x) => x.id == g.w))
        ? g.w
        : (d.wallets.isEmpty ? null : d.wallets.first.id);
  }

  @override
  void dispose() {
    _amt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(a, '💰 ${widget.gam.name}'),
        const SizedBox(height: 6),
        Center(child: Text(t('gam_get_hint'), style: TextStyle(color: p.mut, fontSize: Fs.sub))),
        const SizedBox(height: 12),
        TextField(
          controller: _amt,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text, fontWeight: FontWeight.w800, fontSize: 18),
          decoration: _dec(a, t('amount')),
        ),
        if (d.wallets.length > 1) ...[
          const SizedBox(height: 10),
          _walletDrop(a, d.wallets, _w, (v) => setState(() => _w = v), t('wallet')),
        ],
        const SizedBox(height: 14),
        _btn(a, t('gam_get_confirm'), () {
          final v = parseAmount(_amt.text);
          if (v == null || v <= 0) return;
          ref.read(appProvider.notifier).gamCollect(widget.gam, v, _w, t('gam_note_get'));
          Navigator.pop(context);
          _toast(context, t('gam_get_done'));
        }),
      ],
    );
  }
}
