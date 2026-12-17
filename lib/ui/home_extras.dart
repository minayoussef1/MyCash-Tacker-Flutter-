import 'package:flutter/cupertino.dart';
import '../core/theme/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/debt_logic.dart';
import '../core/logic/finance.dart';
import '../core/logic/home_logic.dart';
import '../core/logic/plan_logic.dart';
import '../core/logic/report_logic.dart' show monthName;
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/notify/reminders.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'app_icons.dart';
import 'kit.dart';
import 'debts_screen.dart' show openDebts;
import '../core/i18n/names.dart';


Widget _head(AppScope a, String s) => Padding(
      padding: const EdgeInsets.only(top: Sp.x10, bottom: Sp.x8),
      child: Text(s, style: TextStyle(fontSize: Fs.bodyL, fontWeight: FontWeight.w800, color: a.pal.text)),
    );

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

// =====================================================================
// الجاي قريب
// =====================================================================
class UpcomingRow extends ConsumerWidget {
  const UpcomingRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final items = remItems(d, a.tr, DateTime.now())
        .where((i) => !i.key.startsWith('daily'))
        .take(4)
        .toList();
    if (items.isEmpty) return const SizedBox.shrink();
    final wds = wdNames(a.tr.lang);

    (String, String) split(String title) {
      final sp = title.indexOf(' ');
      if (sp > 0 && sp <= 4 && title.codeUnitAt(0) > 0x2000) {
        return (title.substring(0, sp), title.substring(sp + 1));
      }
      return ('🔔', title);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _head(a, t('up_title')),
        IosGroup(rows: [
          for (final it in items)
            () {
              final (ic, tx) = split(it.title);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => remRoute.value = (it.to, it.ref),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: a.acc[0].withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(iconOfEmojiOr(ic, CupertinoIcons.bell_fill),
                            size: 19, color: a.acc[0]),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(tx,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                          '${wds[it.at.weekday - 1]} ${it.at.day} ${monthName(it.at.month, d.settings.lang)}',
                          style: TextStyle(fontSize: Fs.small, color: p.mut)),
                    ],
                  ),
                ),
              );
            }(),
        ]),
      ],
    );
  }
}

// =====================================================================
// توقع نهاية الشهر
// =====================================================================
class ForecastCard extends ConsumerWidget {
  final Period per;
  final List<Tx> L;
  final int left;
  final num hero;
  const ForecastCard({super.key, required this.per, required this.L, required this.left, required this.hero});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final f = forecast(d, per, L, left, hero, DateTime.now());
    String m(num v) => amtText(v.round(), cur).trim();

    String ic = '🔮';
    List<InlineSpan> body;
    String? sub;
    if (f.kind == 'need') {
      body = [TextSpan(text: t('fc_need'))];
    } else {
      sub = '${t('fc_avg')}: ${fmtNum(f.avg.round())} · ${t('fc_safe')}: ${m(f.safe)}';
      if (f.kind == 'ok') {
        ic = '✅';
        final parts = t('fc_ok').split('{a}');
        body = [
          TextSpan(text: parts[0]),
          TextSpan(text: m(f.end), style: TextStyle(color: incText(p), fontWeight: FontWeight.w800)),
          TextSpan(text: parts.length > 1 ? parts[1] : ''),
        ];
      } else if (f.kind == 'short') {
        ic = '⚠️';
        body = [TextSpan(text: t('fc_short'), style: TextStyle(color: expText(p), fontWeight: FontWeight.w800))];
      } else {
        ic = '⚠️';
        body = [
          TextSpan(
            text: t('fc_run')
                .replaceFirst('{d}', '${f.day}')
                .replaceFirst('{m}', monthName(f.month, d.settings.lang)),
            style: TextStyle(color: expText(p), fontWeight: FontWeight.w800),
          ),
          TextSpan(text: ' — ${t('fc_before').replaceFirst('{n}', '${f.daysBefore}')}'),
        ];
      }
    }

    return _box(
      a,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: a.acc[0].withValues(alpha: .18),
              borderRadius: BorderRadius.circular(Rd.m),
            ),
            child: Icon(iconOfEmojiOr(ic, CupertinoIcons.sparkles),
                size: Fs.titleL, color: p.mut),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('fc_title'), style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
                const SizedBox(height: 2),
                Text.rich(TextSpan(style: TextStyle(fontSize: Fs.sub, color: p.text, height: 1.6), children: body)),
                if (sub != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Sp.x4),
                    child: Text(sub, style: TextStyle(fontSize: Fs.small, color: p.mut)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// ملخص الأسبوع
// =====================================================================
class WeekCard extends ConsumerWidget {
  const WeekCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final w = weekSummary(d.tx, DateTime.now());
    if (w == null) return const SizedBox.shrink();
    final cur = d.settings.cur;
    final lines = <String>[];
    if (w.cur <= 0) {
      lines.add(t('wk_none'));
    } else {
      lines.add(t('wk_spent').replaceFirst('{a}', amtText(w.cur.round(), cur).trim()));
      if (w.prev > 0) {
        lines.add(w.cur <= w.prev
            ? t('wk_less').replaceFirst('{p}', d2a(((1 - w.cur / w.prev) * 100).round()))
            : t('wk_more').replaceFirst('{p}', d2a(((w.cur / w.prev - 1) * 100).round())));
      }
      if (w.topCat != null) lines.add(t('wk_top').replaceFirst('{c}', catLabel(w.topCat!)));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _head(a, t('wk_title')),
        _box(
          a,
          Text(lines.join('\n'), style: TextStyle(fontSize: Fs.bodyS, height: 1.9, color: p.text)),
        ),
      ],
    );
  }
}

// =====================================================================
// نصيحة اليوم
// =====================================================================
class TipCard extends ConsumerWidget {
  final Period per;
  final List<Tx> L;
  final int left;
  final Sums s;
  final num avail, tithe;
  const TipCard({
    super.key,
    required this.per,
    required this.L,
    required this.left,
    required this.s,
    required this.avail,
    required this.tithe,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final tip = getTip(
        d: d, tr: a.tr, s: s, avail: avail, p: per, L: L, left: left, tithe: tithe, now: DateTime.now());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _head(a, t('tip_title')),
        Container(
          padding: const EdgeInsets.all(Sp.x14),
          decoration: BoxDecoration(
            color: a.acc[0].withValues(alpha: .12),
            borderRadius: BorderRadius.circular(Rd.xl),
            border: Border.all(color: a.acc[0].withValues(alpha: .35)),
          ),
          child: Row(
            children: [
              Text(tip.icon, style: const TextStyle(fontSize: Fs.p26)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(tip.text,
                    style: TextStyle(fontSize: Fs.bodyS, height: 1.7, fontWeight: FontWeight.w600, color: p.text)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// حكم اليوم: سطر واحد بيقولك ماشي كويس ولا لا، مبني على الرصيد بعد الديون والفواتير
class VerdictCard extends StatelessWidget {
  final num avail, income;
  final int left;
  final String cur;
  const VerdictCard({
    super.key,
    required this.avail,
    required this.income,
    required this.left,
    required this.cur,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final danger = avail < 0;
    final care = !danger && income > 0 && avail < income * .2;
    final safe = avail / (left > 0 ? left : 1);
    final msg = danger
        ? t('verdict_danger')
        : care
            ? t('verdict_care')
            : t('verdict_ok').replaceFirst('{v}', amtText(safe.round(), cur));
    final c = danger
        ? const Color(0xFFFF3B30)
        : care
            ? const Color(0xFFFF9500)
            : const Color(0xFF34C759);
    return IosCard(
      child: Row(
        children: [
          Container(
            width: Ic.tile,
            height: Ic.tile,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(Rd.xs)),
            child: Icon(
              danger
                  ? CupertinoIcons.exclamationmark_triangle_fill
                  : (care ? CupertinoIcons.exclamationmark_circle_fill : CupertinoIcons.checkmark_circle_fill),
              size: Ic.glyph,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(msg,
                style: TextStyle(fontSize: Fs.body, fontWeight: FontWeight.w600, color: p.text)),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// صفوف الرئيسية المختصرة: القادم، الأسبوع، التوقع، الخطة، النصيحة
// كل قسم في سطر واحد بدل كارت كامل، عشان الرئيسية تبقى شاشة واحدة
// =====================================================================
/// (242) بلوك «آخر العمليات»: سطر العنوان + زرار الكل + الصفوف.
/// بلوك مستقل عشان أي شكل جسم يركّبه زي ما هو.
class HomeOps extends StatelessWidget {
  final String title, allLabel;
  final VoidCallback onAll;
  final Widget rows;
  const HomeOps({
    super.key,
    required this.title,
    required this.allLabel,
    required this.onAll,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    // Match the gap before the preceding group (18pt margin + 18pt spacer).
    return Padding(
      padding: const EdgeInsets.only(top: Sp.x18 + Sp.x18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title,
                  style: TextStyle(
                      fontSize: Fs.bodyL, fontWeight: FontWeight.w800, color: p.text)),
              GestureDetector(
                onTap: onAll,
                child: Text(allLabel,
                    style: TextStyle(fontWeight: FontWeight.w700, color: a.acc[0])),
              ),
            ],
          ),
          const SizedBox(height: 8),
          rows,
        ],
      ),
    );
  }
}

class HomeQuickRows extends ConsumerWidget {
  final Period per;
  final List<Tx> L;
  final int left;
  final num hero;
  final Sums s;
  final num avail, tithe;
  final VoidCallback onPlan;

  const HomeQuickRows({
    super.key,
    required this.per,
    required this.L,
    required this.left,
    required this.hero,
    required this.s,
    required this.avail,
    required this.tithe,
    required this.onPlan,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final now = DateTime.now();
    final rows = <Widget>[];

    // (242) صفوف iOS مجمّعة زي المعتمد ٢٦: عنوان 16، قيمة 13 رمادي (maxWidth 150)،
    // سهم 18، من غير مربعات إيموجي، والخطوط الفاصلة بتوصل لأول الصف.
    // muted: سطر الحاشية (النصيحة) — ثانوي بس مقروء.
    // (336) الموك: كل صف بأيقونة مربعة 28 ملوّنة، عنوان 14، والفاصل بادئ
    // بعد الأيقونة (52pt).
    Widget row(String label,
        {String value = '',
        Color? valueColor,
        VoidCallback? onTap,
        bool muted = false,
        double maxValue = 150,
        int maxLines = 1,
        IconData icon = CupertinoIcons.circle_fill,
        Color? iconColor}) {
      final chip = iconColor ?? a.acc[0];
      final p = a.pal;
      return PressHighlight(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
          child: Row(
            children: [
              Container(
                width: Sp.x28,
                height: Sp.x28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: chip, borderRadius: BorderRadius.circular(Rd.xs)),
                child: Icon(icon, size: 16, color: Colors.white),
              ),
              const SizedBox(width: Sp.x12),
              Expanded(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: Fs.bodyS,
                        fontWeight: muted ? FontWeight.w500 : FontWeight.w600,
                        color: muted ? p.mut : p.text)),
              ),
              if (value.isNotEmpty) ...[
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxValue),
                  child: Text(value,
                      maxLines: maxLines,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: Fs.sub, color: valueColor ?? p.mut)),
                ),
                const SizedBox(width: 6),
              ],
              if (onTap != null) chev(context, size: 18),
            ],
          ),
        ),
      );
    }

    // 1.5) الديون والسلف: دايمًا موجودة، بتفتح شاشة الديون
    {
      final loanSum = openOf('loan', d.tx).fold<num>(0, (x, e) => x + e.rem);
      final debtSum = openOf('borrow', d.tx).fold<num>(0, (x, e) => x + e.rem);
      var v = t('home_debts_none');
      if (loanSum > 0 && debtSum > 0) {
        v = t('home_debts_val')
            .replaceFirst('{a}', fmtNum(loanSum.round()))
            .replaceFirst('{b}', fmtNum(debtSum.round()));
      } else if (loanSum > 0) {
        v = '${t('home_debts_l')} ${amtText(loanSum.round(), cur)}'.trim();
      } else if (debtSum > 0) {
        v = '${t('home_debts_b')} ${amtText(debtSum.round(), cur)}'.trim();
      }
      rows.add(row(t('home_debts_title'),
          value: v,
          maxValue: 190,
          icon: CupertinoIcons.money_dollar,
          iconColor: const Color(0xFF10B981),
          onTap: () => openDebts(context)));
    }

    // 2) ملخص الأسبوع
    final w = weekSummary(d.tx, now);
    if (w != null) {
      var v = t('wk_none');
      if (w.cur > 0) {
        v = amtText(w.cur.round(), cur).trim();
        if (w.prev > 0) {
          v += w.cur <= w.prev
              ? ' - ${t('wk_less2').replaceFirst('{n}', d2a(((1 - w.cur / w.prev) * 100).round()))}'
              : ' - ${t('wk_more2').replaceFirst('{n}', d2a(((w.cur / w.prev - 1) * 100).round()))}';
        }
      }
      rows.add(row(t('wk_title'),
          value: v,
          maxValue: 190,
          icon: CupertinoIcons.calendar_today,
          iconColor: const Color(0xFF3B82F6)));
    }

    // 3) توقع نهاية الشهر
    if (d.rest['showForecast'] != false) {
      final f = forecast(d, per, L, left, hero, now);
      var v = t('fc_need_s');
      Color? c;
      if (f.kind == 'ok') {
        v = amtText(f.end.round(), cur).trim();
        c = incText(a.pal);
      } else if (f.kind == 'short') {
        v = t('fc_short');
        c = expText(a.pal);
      } else if (f.kind == 'run') {
        v = d2a('${f.day}/${f.month}');
        c = const Color(0xFFFF9500);
      }
      rows.add(row(t('fc_title'),
          value: v,
          valueColor: c,
          icon: CupertinoIcons.chart_bar_alt_fill,
          iconColor: const Color(0xFF8B5CF6)));
    }

    // 4) الفواتير والخطة
    final plan = PlanData.from(d.rest);
    // (336) الصف الخامس كان بيكرر «فواتير الشهر» بتاع أول صف (تذكير) —
    // بقى صف الخطة زي الموك، والقيمة عدد الفواتير لما يكون فيه فواتير.
    rows.add(row(t('plan_cta'),
        value: plan.bills.isEmpty ? '' : d2a(plan.bills.length),
        icon: CupertinoIcons.scope,
        iconColor: const Color(0xFFF59E0B),
        onTap: onPlan));

    final up = remItems(d, a.tr, now).where((i) => !i.key.startsWith('daily')).toList();
    final tip = getTip(
        d: d, tr: a.tr, s: s, avail: avail, p: per, L: L, left: left, tithe: tithe, now: now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // (mock) «الجاي قريب»: تاب جوه تاب — كارت مطوي بسطر واحد وبيفتح
        // على التفاصيل، بدل ما ياخد صف دايم في القايمة.
        if (up.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, Sp.x12),
            child: _UpcomingFold(items: up),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, 7),
          child: Text(t('quick_look'),
              style: TextStyle(
                  fontSize: Fs.sub, fontWeight: FontWeight.w600, color: a.pal.mut)),
        ),
        IosGroup(rows: rows, dividerIndent: 52),
        const SizedBox(height: 18),
        // The Plan link stays in Quick Look. The separate tip already has a title.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x12, Sp.x14, Sp.x14),
            decoration: BoxDecoration(
              color: a.pal.card ?? Colors.white,
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    width: Sp.x28,
                    height: Sp.x28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: const Color(0xFFEC4899),
                        borderRadius: BorderRadius.circular(Rd.xs)),
                    child: const Icon(CupertinoIcons.lightbulb,
                        size: 16, color: Colors.white),
                  ),
                  const SizedBox(width: Sp.x12),
                  Text(t('tip_title'),
                      style: TextStyle(
                          fontSize: Fs.bodyS,
                          fontWeight: FontWeight.w700,
                          color: a.pal.text)),
                ]),
                const SizedBox(height: 8),
                Text(tip.text,
                    style: TextStyle(
                        fontSize: Fs.bodyS, height: 1.5, color: a.pal.mut)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}


/// (mock) «الجاي قريب» كارت مطوي: سطر واحد + عدّاد، وبيفتح على التفاصيل.
class _UpcomingFold extends StatefulWidget {
  final List<dynamic> items;
  const _UpcomingFold({required this.items});
  @override
  State<_UpcomingFold> createState() => _UpcomingFoldState();
}

class _UpcomingFoldState extends State<_UpcomingFold> {
  bool open = false;
  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final pal = a.pal;
    final first = widget.items.first;
    final n = widget.items.length;
    return Container(
      key: const ValueKey('upcoming-fold'),
      decoration: BoxDecoration(
        color: pal.card ?? Colors.white,
        borderRadius: BorderRadius.circular(Rd.l),
      ),
      child: Column(
        children: [
          PressHighlight(
            key: const ValueKey('upcoming-toggle'),
            onTap: () => setState(() => open = !open),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x12, Sp.x14, Sp.x12),
              child: Row(children: [
                Container(
                  width: Sp.x28,
                  height: Sp.x28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6),
                      borderRadius: BorderRadius.circular(Rd.xs)),
                  child: const Icon(CupertinoIcons.calendar,
                      size: 16, color: Colors.white),
                ),
                const SizedBox(width: Sp.x12),
                Expanded(
                  child: Text(AppScope.of(context).tr.t('coming_soon'),
                      style: TextStyle(
                          fontSize: Fs.bodyS,
                          fontWeight: FontWeight.w600,
                          color: pal.text)),
                ),
                if (n > 1)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: Sp.x2),
                    decoration: BoxDecoration(
                        color: pal.line, borderRadius: BorderRadius.circular(Rd.s)),
                    child: Text('$n',
                        style: TextStyle(
                            fontSize: Fs.small,
                            fontWeight: FontWeight.w700,
                            color: pal.mut)),
                  ),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: open ? .5 : 0,
                  duration: const Duration(milliseconds: 220),
                  child:
                      Icon(CupertinoIcons.chevron_down, size: 16, color: pal.mut),
                ),
              ]),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x12),
              child: Column(
                key: const ValueKey('upcoming-detail'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Divider(height: 1, color: pal.line),
                  const SizedBox(height: 8),
                  for (final it in widget.items.take(3))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: Sp.x6),
                      child: Row(children: [
                        Expanded(
                          child: Text('${it.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  TextStyle(fontSize: Fs.bodyS, color: pal.text)),
                        ),
                        const SizedBox(width: 8),
                        Text('${it.at.day}/${it.at.month}',
                            style: TextStyle(fontSize: Fs.sub, color: pal.mut)),
                      ]),
                    ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x12),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                    () {
                      final d = first.at.difference(DateTime.now()).inDays;
                      final tr = AppScope.of(context).tr;
                      final when = d <= 0
                          ? tr.t('when_today')
                          : (d == 1
                              ? tr.t('when_d1')
                              : (d == 2
                                  ? tr.t('when_d2')
                                  : tr
                                      .t('when_dn')
                                      .replaceFirst('{n}', d2a('$d'))));
                      return '${first.title} · $when';
                    }(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: Fs.sub, color: pal.mut)),
              ),
            ),
        ],
      ),
    );
  }
}
