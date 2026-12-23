import 'field_dec.dart';
import 'ios_select.dart';
import 'kit.dart' show chev;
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
import 'app_icons.dart';
import 'ios_feedback.dart';
import '../core/theme/sys.dart';

InputDecoration _dec(AppScope a, String label, {String? hint}) =>
    fieldDec(a, label, hint: hint, dense: true);

/// (417) `null` يعني الزرار متعطّل: باهت ومش بيتداس.
Widget _btn(AppScope a, String label, VoidCallback? f,
        {bool primary = true, Color? color, Color? fg, IconData? icon}) =>
    GestureDetector(
      onTap: f,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary
              ? (f == null
                  ? (color ?? a.acc[0]).withValues(alpha: .35)
                  : (color ?? a.acc[0]))
              : a.pal.inp,
          borderRadius: BorderRadius.circular(Rd.l),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon,
                  size: 17,
                  color: f == null
                      ? (primary ? Colors.white.withValues(alpha: .7) : a.pal.mut)
                      : (fg ?? (primary ? Colors.white : a.pal.text))),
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
                          ? (primary ? Colors.white.withValues(alpha: .7) : a.pal.mut)
                          : (fg ?? (primary ? Colors.white : a.pal.text)))),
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

Widget _title(AppScope a, String s) => Center(
      child: Text(s,
          style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: a.pal.text)),
    );

/// (529v) تاريخ قصير «٢٢/١٢» من نص ISO.
String _ddmm(String iso) {
  final p = iso.length >= 10 ? iso.substring(0, 10).split('-') : iso.split('-');
  if (p.length < 3) return iso;
  // (529v) نفس منسّق الأرقام اللي المبالغ بتستخدمه (fmtNum) عشان التاريخ
  // يطلع بنفس أرقام الشاشة — عربي-هندي في العربي، غربي في الغربي.
  final d = int.tryParse(p[2]) ?? 0;
  final m = int.tryParse(p[1]) ?? 0;
  return '${fmtNum(d)}/${fmtNum(m)}';
}

Widget _box(AppScope a, Widget child, {VoidCallback? onTap}) => GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: Sp.x8),
        padding: const EdgeInsets.all(Sp.x12),
        decoration: BoxDecoration(
          color: iosSurfaceOf(a.pal),
          borderRadius: BorderRadius.circular(cardRadiusLgOf(a.pal)),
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
    IosSelectField<String>(
      decoration: _dec(a, label),
      title: label,
      items: [
        for (final w in ws) IosSelectItem(w.id, walletLabel(w.name)),
      ],
      current: ws.any((w) => w.id == v) ? v : (ws.isEmpty ? null : ws.first.id),
      onChanged: f,
    );

// =====================================================================
// كارت المصاريف الثابتة (أول شاشة الخطة)
// =====================================================================
class FixedCard extends ConsumerWidget {
  // (311) P3-09: الشاشة اللي بتحط عنوان مجموعة مش محتاجة العنوان جوه الكارت كمان
  final bool showTitle;
  const FixedCard({super.key, this.showTitle = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final s = fixedSummary(d);
    final cur = d.settings.cur;
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.x14),
      child: IosCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showTitle)
              Text(t('fixed_title'), style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
            const SizedBox(height: 8),
            if (s.items.isEmpty)
              // (276) الحالة الفاضية بنفس مكوّن التطبيق
              EmptyState(
                a: a,
                icon: CupertinoIcons.doc_text,
                title: t('fixed_empty'),
                sub: t('fixed_empty_sub'),
                btnLabel: t('fixed_empty_btn'),
                onBtn: () => openPlan(context),
              )
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(amtText(s.total.round(), cur).trim(),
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
                  padding: const EdgeInsets.symmetric(vertical: Sp.x3),
                  child: Row(
                    children: [
                      Text(x.icon),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(x.name,
                            style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                      ),
                      // (311) P3-01: العملة على كل بند زي الإجمالي
                      Text(amtText(x.amt.round(), cur).trim(),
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
                  child: Text(amtText(v.round(), cur).trim(),
                      style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
                ),
              ],
            ),
          ),
        );

    return Column(
      children: [
        if (subs.isEmpty)
          Padding(
            padding: const EdgeInsets.all(Sp.x20),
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
                    child: Icon(
                        s.cat == kCatFun
                            ? CupertinoIcons.tv_fill
                            : iconOfEmojiOr(catIcon(s.cat), CupertinoIcons.tag_fill),
                        size: 20,
                        color: a.acc[0]),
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
                      // (415) تحذير الميزانية أليرت، مش توست: ده مال.
                      final w = budgetWarning(ref.read(appProvider), a.tr, 'expense', s.cat);
                      if (w != null && context.mounted) {
                        showIosAlert<void>(
                          context,
                          title: Text(a.tr.t('paid_toast'),
                              style: TextStyle(color: a.pal.text)),
                          content: Text(w, style: TextStyle(color: a.pal.mut)),
                          actions: [IosAlertAction(a.tr.t('ok'), null, bold: true)],
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: Sp.x10, vertical: Sp.x8),
                      decoration: BoxDecoration(
                        color: p.inp,
                        borderRadius: BorderRadius.circular(Rd.m),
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
        _btn(a, t('sub_add'), () => showAppSheet(context, const SubForm()),
            primary: false, icon: CupertinoIcons.add),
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
  late String _cat = widget.sub?.cat ?? kCatFun;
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

  /// (417) الاسم والمبلغ شرط الحفظ.
  bool get _canSave {
    final amt = parseAmount(_amt.text);
    return _name.text.trim().isNotEmpty && amt != null && amt > 0;
  }

  void _save() {
    final name = _name.text.trim();
    final amt = parseAmount(_amt.text);
    // (417) الزر متعطّل أصلًا؛ شبكة أمان.
    if (name.isEmpty || amt == null || amt <= 0) return;
    final n = ref.read(appProvider.notifier);
    final next = _dateStr(_next);
    final s = Sub(widget.sub?.id ?? 's${DateTime.now().millisecondsSinceEpoch}', name, amt,
        _cycle, next, _next.day, _cat,
        extra: widget.sub?.extra ?? const {});
    widget.sub == null ? n.addSub(s) : n.updateSub(s);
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
        _title(a, widget.sub == null ? t('sub_add') : t('sub_edit')),
        const SizedBox(height: 12),
        IosField(
          // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
          label: t('sub_name'),
          controller: _name,
          onChanged: (_) => setState(() {}),
          style: TextStyle(color: p.text),
          decoration: _dec(a, ''),
        ),
        const SizedBox(height: 10),
        IosField(
          // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
          label: t('amount'),
          controller: _amt,
          onChanged: (_) => setState(() {}),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text, fontWeight: FontWeight.w700),
          decoration: _dec(a, '', hint: '0'),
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
          items: [for (final c in kExpenseCats) (c.$2, catLabel(c.$2))],
        ),
        const SizedBox(height: 14),
        _btn(a, t('save'), _canSave ? _save : null),
        if (!_canSave) _whyLine(a, t('sub_fill')),
        if (widget.sub != null) ...[
          const SizedBox(height: 8),
          _btn(a, t('sub_del'), icon: CupertinoIcons.trash, () async {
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
              padding: const EdgeInsets.symmetric(vertical: Sp.x4),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0x38FF9500),
                      borderRadius: BorderRadius.circular(Rd.m),
                    ),
                    child: const Icon(CupertinoIcons.bell_fill,
                        size: 18, color: Sys.warningLight),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(o.$1.name,
                            style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                        // (529v) السطر بيقول التاريخ نفسه بدل صياغة نسبية
                        // كانت بتطلع غامضة («الآخر تحديثه»). «يتجدد في ٢٢/١٢».
                        Text(
                          (o.$2 < 0
                                  ? t('sub_renews_overdue')
                                  : t('sub_renews_on'))
                              .replaceFirst('{d}', _ddmm(o.$1.next)),
                          style: TextStyle(fontSize: Fs.small, color: p.mut),
                        ),
                      ],
                    ),
                  ),
                  Text(amtText(o.$1.amt, cur).trim(),
                      style: TextStyle(fontWeight: FontWeight.w800, color: expText(p))),
                  // (529v) الكارت بيفتح شاشة الخطة، فبياخد نفس سهم صف الحساب
                  // اللي تحته — الصفين يبقوا نفس النوع.
                  const SizedBox(width: 6),
                  chev(context, size: 12),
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
    // (529m) قايمة iOS واحدة: كارت مجمّع، صفوف بيضا بفواصل، شيفرون على كل
    // صف بيفتح شيت التعديل، وصف إضافة جوه نفس الكارت بـ+ بلون الأكسنت.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (recs.isEmpty)
          IosGroup(rows: [
            Padding(
              padding: const EdgeInsets.all(Sp.x16),
              child: Text(t('rec_none'), style: TextStyle(color: p.mut)),
            ),
          ]),
        if (recs.isNotEmpty)
          IosGroup(rows: [
            for (final r in recs)
              PressDim(
                onTap: () => showAppSheet(context, _RecEdit(rec: r)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: Sp.x14, vertical: Sp.x10),
                  child: Row(
                    children: [
                      Icon(
                          r.type == 'income'
                              ? CupertinoIcons.money_dollar_circle
                              : CupertinoIcons.arrow_2_circlepath,
                          size: 20,
                          color: p.mut),
                      const SizedBox(width: Sp.x10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontWeight: FontWeight.w600, color: p.text)),
                            Text(
                                r.extra['freq'] == 'b'
                                    ? '${t('rec_every2').replaceFirst('{d}', wdNames(a.tr.lang)[r.day.clamp(1, 7).toInt() - 1])} • ${catLabel(r.cat)}'
                                    : _daysOf(r.extra['days']).isNotEmpty
                                        ? '${t('rec_days_line').replaceFirst('{d}', _daysLabel(_daysOf(r.extra['days']), a.tr.lang))} • ${catLabel(r.cat)}'
                                        : '${t('rec_day_line').replaceFirst('{d}', d2a(r.day))} • ${catLabel(r.cat)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    TextStyle(fontSize: Fs.small, color: p.mut)),
                          ],
                        ),
                      ),
                      const SizedBox(width: Sp.x8),
                      Text(amtText(r.amt, cur).trim(),
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: r.type == 'income' ? incText(p) : expText(p))),
                      const SizedBox(width: Sp.x6),
                      Icon(CupertinoIcons.chevron_left, size: 13, color: p.mut),
                    ],
                  ),
                ),
              ),
            PressDim(
              onTap: () => showAppSheet(context, const _RecAdd()),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.add, size: 20, color: a.acc[0]),
                    const SizedBox(width: Sp.x10),
                    Text(t('rec_add'),
                        style: TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w600,
                            color: a.acc[0])),
                  ],
                ),
              ),
            ),
          ]),
      ],
    );
  }
}

/// (529m) شريط تنقّل الشيت زي آبل: إلغاء على الجانب الأول، العنوان في النص،
/// والحفظ إجراء على الجانب التاني (بيبهت لو الحفظ مش جاهز).
Widget _sheetNav(BuildContext context, AppScope a, String title,
    {VoidCallback? onCancel, VoidCallback? onSave, String? saveLabel}) {
  final p = a.pal;
  final t = a.tr.t;
  final on = onSave != null;
  return Padding(
    padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x6, Sp.x14, Sp.x10),
    child: Row(
      children: [
        PressDim(
          onTap: onCancel ?? () => Navigator.pop(context),
          child: Text(t('cancel'),
              style: TextStyle(fontSize: Fs.body, color: a.acc[0])),
        ),
        Expanded(
          child: Text(title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: Fs.title, fontWeight: FontWeight.w700, color: p.text)),
        ),
        PressDim(
          onTap: onSave,
          child: Text(saveLabel ?? t('save'),
              style: TextStyle(
                  fontSize: Fs.body,
                  fontWeight: FontWeight.w700,
                  color: on ? a.acc[0] : p.mut)),
        ),
      ],
    ),
  );
}

/// (529m) صف حقل في نموذج iOS: التسمية على الجانب الأول والقيمة على الآخر،
/// من غير أي إطار أو صندوق.
Widget _fieldRow(AppScope a, String label, TextEditingController c,
    {ValueChanged<String>? onChanged,
    TextInputType? keyboardType,
    String hint = ''}) {
  final p = a.pal;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x2),
    child: Row(
      children: [
        Text(label, style: TextStyle(fontSize: Fs.body, color: p.text)),
        const SizedBox(width: Sp.x12),
        Expanded(
          child: TextField(
            controller: c,
            onChanged: onChanged,
            keyboardType: keyboardType,
            // (531) الاتجاه من التطبيق نفسه: end في العربي = شمال، وفي
            // الفرنساوي/الإنجليزي = يمين. مفيش rtl ثابت هنا.
            textAlign: TextAlign.end,
            style: TextStyle(
                fontSize: Fs.body, fontWeight: FontWeight.w600, color: p.mut),
            decoration: InputDecoration(
              border: InputBorder.none,
              isDense: true,
              hintText: hint,
              hintStyle: TextStyle(fontSize: Fs.body, color: p.mut),
            ),
          ),
        ),
      ],
    ),
  );
}

/// (529m) اختيار أيام الأسبوع زي آبل: صفوف في المجموعة، وعلامة صح على
/// المختار — مش أزرار ملوّنة.
Widget _wdRows(AppScope a, List<int> days, ValueChanged<int> onTap) {
  final p = a.pal;
  final names = wdNames(a.tr.lang);
  return IosGroup(rows: [
    for (var wd = 1; wd <= 7; wd++)
      PressDim(
        onTap: () => onTap(wd),
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
          child: Row(
            children: [
              Expanded(
                child: Text(names[wd - 1],
                    style: TextStyle(fontSize: Fs.body, color: p.text)),
              ),
              if (days.contains(wd))
                Icon(CupertinoIcons.checkmark_alt, size: 18, color: a.acc[0]),
            ],
          ),
        ),
      ),
  ]);
}

/// (529m) صف حذف أحمر جوه المجموعة، بعرضها، من غير أيقونة.
Widget _deleteRow(AppScope a, String label, VoidCallback onTap) => PressDim(
      onTap: onTap,
      child: SizedBox(
        width: double.infinity,
        child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
        child: Row(children: [
          Expanded(
            child: Text(label,
                textAlign: TextAlign.start,
                style: const TextStyle(
                    fontSize: Fs.body,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFD93025))),
          ),
        ]),
      ),
      ),
    );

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

  /// (417) سبب تعطيل زرار الحفظ، أو null لو كل حاجة تمام.
  String? _why(AppScope a) {
    final t = a.tr.t;
    final amt = parseAmount(_amt.text);
    if (amt == null || amt <= 0) return t('fill_all');
    if (_week) return _days.isEmpty ? t('rec_days_err') : null;
    final day = parseAmount(_day.text)?.toInt() ?? 0;
    return (day < 1 || day > 31) ? t('fill_all') : null;
  }

  void _save() {
    final amt = parseAmount(_amt.text);
    final day = parseAmount(_day.text)?.toInt() ?? 0;
    // (417) الزر متعطّل أصلًا؛ شبكة أمان.
    if (amt == null || amt <= 0) return;
    if (_week && _days.isEmpty) return;
    if (!_week && (day < 1 || day > 31)) return;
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
    // (529m) شيت نموذج iOS: شريط تنقّل فيه إلغاء/حفظ، وحقول صفوف من غير
    // إطارات، وأيام الأسبوع صفوف بعلامة صح.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sheetNav(context, a, t('rec_add'),
            onSave: _why(a) == null ? _save : null),
        Seg<String>(
          value: _key,
          onChanged: (v) => setState(() => _key = v),
          items: [
            for (final c in kExpenseCats) ('expense|${c.$2}', catLabel(c.$2)),
            for (final c in kIncomeCats)
              ('income|${c.$2}', '${catLabel(c.$2)} (${t('type_income')})'),
          ],
        ),
        const SizedBox(height: Sp.x12),
        Seg<String>(
          value: _week ? 'w' : 'm',
          onChanged: (v) => setState(() => _week = v == 'w'),
          items: [('m', t('rec_mode_month')), ('w', t('rec_mode_days'))],
        ),
        const SizedBox(height: Sp.x14),
        IosGroup(rows: [
          _fieldRow(a, t('note'), _name),
          _fieldRow(a, t('amount'), _amt,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              hint: '0'),
          if (!_week)
            _fieldRow(a, t('rec_day'), _day,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.number,
                hint: '0'),
        ]),
        if (_week) ...[
          const SizedBox(height: Sp.x2),
          _wdRows(a, _days, (wd) {
            setState(() {
              if (_days.contains(wd)) {
                _days.remove(wd);
              } else {
                _days.add(wd);
              }
            });
          }),
        ],
        if (_why(a) != null) _whyLine(a, _why(a)!),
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

  /// (417) سبب تعطيل زرار الحفظ في وضع الأيام.
  String? _whyDays(AppScope a) {
    final t = a.tr.t;
    final amt = parseAmount(_amt.text);
    if (amt == null || amt <= 0) return t('bad_amount');
    return _days.isEmpty ? t('rec_days_err') : null;
  }

  /// (417) سبب تعطيل أزرار الحفظ في وضع الشهر.
  String? _whyMonth(AppScope a) {
    final amt = parseAmount(_amt.text);
    final day = parseAmount(_day.text)?.toInt() ?? 0;
    if (amt == null || amt <= 0 || day < 1 || day > 31) return a.tr.t('bad_amount');
    return null;
  }

  void _applyDays() {
    final amt = parseAmount(_amt.text);
    // (417) الزر متعطّل أصلًا؛ شبكة أمان.
    if (amt == null || amt <= 0) return;
    if (_days.isEmpty) return;
    ref.read(appProvider.notifier).updateRecDays(widget.rec.id, amt, _days);
    Navigator.pop(context);
  }

  void _apply(bool now) {
    final amt = parseAmount(_amt.text);
    final day = parseAmount(_day.text)?.toInt() ?? 0;
    // (417) الأزرار متعطّلة أصلًا؛ شبكة أمان.
    if (amt == null || amt <= 0 || day < 1 || day > 31) return;
    ref.read(appProvider.notifier).updateRec(widget.rec.id, amt, day, now);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    if (_days.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sheetNav(context, a, widget.rec.name,
              onSave: _whyDays(a) == null ? _applyDays : null),
          IosGroup(rows: [
            _fieldRow(a, t('amount'), _amt,
                onChanged: (_) => setState(() {}),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                hint: '0'),
          ]),
          _wdRows(a, _days, (wd) {
            setState(() {
              if (_days.contains(wd)) {
                _days.remove(wd);
              } else {
                _days.add(wd);
              }
            });
          }),
          if (_whyDays(a) != null) _whyLine(a, _whyDays(a)!),
          IosGroup(rows: [
            _deleteRow(a, t('delete'), () async {
              final ok = await _confirm(context, t('rec_del_q'));
              if (ok && mounted) {
                ref.read(appProvider.notifier).delRec(widget.rec.id);
                Navigator.pop(context);
              }
            }),
          ]),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sheetNav(context, a, widget.rec.name,
            onSave: _whyMonth(a) == null ? () => _apply(true) : null),
        // (529m) صفوف الشيت كلها في مجموعة واحدة: الحقول و«يسري من الشهر
        // الجاي» — من غير أي مسافة ولا مجموعة تانية حواليه.
        IosGroup(rows: [
          _fieldRow(a, t('amount'), _amt,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              hint: '0'),
          _fieldRow(a, t('rec_day'), _day,
              onChanged: (_) => setState(() {}),
              keyboardType: TextInputType.number,
              hint: '0'),
          PressDim(
            onTap: _whyMonth(a) == null ? () => _apply(false) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: Sp.x14, vertical: Sp.x12),
              child: Row(children: [
                Expanded(
                  child: Text(t('rec_from_next'),
                      textAlign: TextAlign.start,
                      style: TextStyle(fontSize: Fs.body, color: a.pal.text)),
                ),
              ]),
            ),
          ),
        ]),
        if (_whyMonth(a) != null) _whyLine(a, _whyMonth(a)!),
        SizedBox(
          width: double.infinity,
          child: IosGroup(rows: [
          _deleteRow(a, t('delete'), () async {
            final ok = await _confirm(context, t('rec_del_q'));
            if (ok && mounted) {
              ref.read(appProvider.notifier).delRec(widget.rec.id);
              Navigator.pop(context);
            }
          }),
          ]),
        ),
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
          padding: const EdgeInsets.symmetric(vertical: Sp.x3),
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
            padding: const EdgeInsets.all(Sp.x20),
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
                  line(t('gam_you_get'), amtText(g.pool, cur), c: Sem.inc),
                  line(t('gam_remaining'), amtText(left, cur)),
                  if (!started && ms.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: Sp.x4),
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
                    }),
                  ],
                  if (canGet) ...[
                    const SizedBox(height: 8),
                    _btn(a, t('gam_get_btn'),
                        () => showAppSheet(context, _GamGet(gam: g)),
                        color: Sys.incomeLight,
                        icon: CupertinoIcons.money_dollar),
                  ],
                ],
              ),
            );
          }(),
          ],
        ),
        const SizedBox(height: 6),
        _btn(a, t('gam_add'), () => showAppSheet(context, const _GamForm()),
            primary: false, icon: CupertinoIcons.add),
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

  /// (417) كل خانات الجمعية لازم تتظبط قبل الحفظ.
  bool get _canSave {
    final amt = parseAmount(_amt.text);
    final n = parseAmount(_n.text)?.toInt() ?? 0;
    final turn = parseAmount(_turn.text)?.toInt() ?? 0;
    return _name.text.trim().isNotEmpty &&
        amt != null &&
        amt > 0 &&
        n > 1 &&
        turn >= 1 &&
        turn <= n;
  }

  void _save() {
    final name = _name.text.trim();
    final amt = parseAmount(_amt.text);
    final n = parseAmount(_n.text)?.toInt() ?? 0;
    final turn = parseAmount(_turn.text)?.toInt() ?? 0;
    final hands = parseAmount(_hands.text)?.toInt() ?? 1;
    // (417) الزر متعطّل أصلًا؛ شبكة أمان.
    if (name.isEmpty || amt == null || amt <= 0 || n <= 1 || turn < 1 || turn > n) return;
    ref.read(appProvider.notifier).addGam(Gam(
          '${DateTime.now().millisecondsSinceEpoch}', name, amt, n, turn,
          hands < 1 ? 1 : hands, ymOf(_start), w: _w,
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    Widget numField(TextEditingController c, String l) => Expanded(
          child: IosField(
            controller: c,
            onChanged: (_) => setState(() {}),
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
        IosField(
          // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
          label: t('gam_name'),
            controller: _name,
            onChanged: (_) => setState(() {}),
            style: TextStyle(color: p.text),
            decoration: _dec(a, '')),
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
        _btn(a, t('gam_save'), _canSave ? _save : null),
        if (!_canSave) _whyLine(a, t('gam_fill')),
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
        _title(a, widget.gam.name),
        const SizedBox(height: 6),
        Center(child: Text(t('gam_get_hint'), style: TextStyle(color: p.mut, fontSize: Fs.sub))),
        const SizedBox(height: 12),
        IosField(
          // (514) التسمية فوق الحقل، والنص الجوّه مثال مش اسم مكرر.
          label: t('amount'),
          controller: _amt,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text, fontWeight: FontWeight.w800, fontSize: Fs.p18),
          decoration: _dec(a, '', hint: '0'),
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
        }),
      ],
    );
  }
}
