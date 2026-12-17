import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/export/report_pdf.dart';
import '../core/logic/debt_logic.dart';
import '../core/logic/finance.dart';
import '../core/logic/plan_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/storage/profiles.dart';
import '../core/storage/store.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/fonts.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'widgets.dart';
import 'stack_menu.dart';
import 'package:flutter/cupertino.dart';
import 'ios_feedback.dart';
import '../core/theme/tokens.dart';

void openProfiles(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const ProfilesScreen()));

/// (240) أرقام الحساب اللي بتظهر في صفّه: الرصيد بعملته، فرق الشهر عن اللي
/// فات، المستحق (عليك/ليك)، ميزانية الشهر، وآخر عملية. كلها بتتحسب من نفس
/// بيانات الحساب اللي الشاشة كانت بتقراها أصلًا — مفيش أي تخزين جديد.
class _AccStat {
  final AppData data;
  final String name;
  final num bal;
  final num inc, exp;
  final num mom;
  final num owe, due;
  final num spent, limit;
  final Tx? last;
  const _AccStat({
    required this.data,
    required this.name,
    required this.bal,
    required this.inc,
    required this.exp,
    required this.mom,
    required this.owe,
    required this.due,
    required this.spent,
    required this.limit,
    required this.last,
  });

  String get cur => data.settings.cur;
}

/// الحسابات والعائلة: كل حساب ببياناته المنفصلة + تقرير العائلة للشهر الحالي
class ProfilesScreen extends ConsumerWidget {
  const ProfilesScreen({super.key});

  Future<String?> _ask(BuildContext context, String title, String initial) async {
    final a = AppScope.of(context);
    final c = TextEditingController(text: initial);
    final r = await showCupertinoDialog<String>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title, style: TextStyle(color: a.pal.text, fontSize: Fs.title)),
        content: Padding(
          padding: const EdgeInsets.only(top: Sp.x10),
          child: CupertinoTextField(
            controller: c,
            autofocus: true,
            style: TextStyle(color: a.pal.text),
            padding: const EdgeInsets.symmetric(horizontal: Sp.x10, vertical: 9),
            decoration: BoxDecoration(
              color: a.pal.inp,
              borderRadius: BorderRadius.circular(Rd.xs),
              border: Border.all(color: a.pal.line, width: .5),
            ),
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
        ),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx), child: Text(a.tr.t('cancel'))),
          CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(ctx, c.text),
              child: Text(a.tr.t('save'))),
        ],
      ),
    );
    c.dispose();
    final v = r?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  /// (240) بقت بترجّع كل أرقام الحساب مش الدخل والمصروف بس.
  Future<Map<String, _AccStat>> _stats(
      WidgetRef ref, ProfileState ps, String fallback) async {
    final out = <String, _AccStat>{};
    final now = DateTime.now();
    for (final p in ps.list) {
      final data = p.id == ps.active ? ref.read(appProvider) : await Store.readProfile(p.id);
      if (data == null) continue;
      final per = periodOf(data.settings.startDay, now);
      final prev = periodOf(data.settings.startDay, now, -1);
      final sm = sumsOf([
        for (final x in data.tx)
          if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
      ]);
      final old = sumsOf([
        for (final x in data.tx)
          if (x.date.compareTo(prev.si) >= 0 && x.date.compareTo(prev.ei) <= 0) x
      ]);
      num limit = 0;
      for (final v in PlanData.from(data.rest).budgets.values) {
        limit += v;
      }
      Tx? last;
      for (final x in data.tx) {
        if (last == null) {
          last = x;
        } else {
          final c = x.date.compareTo(last.date);
          if (c > 0 || (c == 0 && x.t >= last.t)) last = x;
        }
      }
      out[p.id] = _AccStat(
        data: data,
        name: p.name.isEmpty ? fallback : p.name,
        bal: totalBalance(data, sm),
        inc: sm.income,
        exp: sm.expense,
        mom: sm.bal - old.bal,
        owe: sumRem(openOf('borrow', data.tx)),
        due: sumRem(openOf('loan', data.tx)),
        spent: sm.expense,
        limit: limit,
        last: last,
      );
    }
    return out;
  }

  /// (240) تفاصيل الحساب تحت اسمه: الرصيد، فرق الشهر، المستحق، الميزانية
  /// بشريطها، وآخر عملية. كل سطر بيختفي لوحده لو مفيش بيانات وراه.
  Widget _accDetails(AppScope a, _AccStat st) {
    final p = a.pal;
    final t = a.tr.t;
    final cur = st.cur.trim();
    final suffix = cur.isEmpty ? '' : ' $cur';
    final small = TextStyle(fontSize: Fs.p12_5, color: p.mut, height: 1.5);
    final rows = <Widget>[];

    // (310) P2-11: الرصيد والتغيّر في سطر واحد بدل سطرين — نفس المعلومة، زحمة أقل
    final m = st.mom;
    final momTxt = m == 0
        ? t('prof_mom_same')
        : '${m > 0 ? '+' : ''}${fmtNum(m)}$suffix ${t('prof_mom')}';
    // (378) الصف ده Wrap مش Row: على الخط الكبير «+٢٥٠ ج.م الشهر ده»
    // مكانتش بتلاقي مساحة، فالصف كله كان بيعمل overflow ٢١px عند ١٠٠٪
    // و٣٣٠px عند ٢٠٠٪. الـ Wrap بينزل المجموعة التانية سطر لوحدها بدل
    // ما يقصّها، وعلى المقاس العادي الشكل هو هو (spaceBetween = Spacer).
    rows.add(Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Sp.x8,
      runSpacing: Sp.x2,
      children: [
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('${t('prof_bal')} ', style: small),
          Text('${fmtNum(st.bal)}$suffix',
              style: TextStyle(
                  fontSize: Fs.body,
                  fontWeight: FontWeight.w700,
                  color: p.text,
                  height: 1.2)),
        ]),
        Text(momTxt,
            style: TextStyle(
                fontSize: Fs.small,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: m > 0 ? incText(p) : (m < 0 ? expText(p) : p.mut))),
      ],
    ));

    // (240-3) المستحق: عليك / ليك
    rows.add(Text(
        '${t('prof_owe')} ${fmtNum(st.owe)}$suffix · ${t('prof_due')} ${fmtNum(st.due)}$suffix',
        style: small));

    // (310) P2-11: الميزانية والشريط في نفس السطر
    if (st.limit > 0) {
      final frac = (st.spent / st.limit).clamp(0.0, 1.0).toDouble();
      rows.add(Padding(
        padding: const EdgeInsets.only(top: Sp.x4),
        child: Row(
          children: [
            Text(
                '${t('prof_budget')}: ${fmtNum(st.spent)} ${t('prof_of')} ${fmtNum(st.limit)}$suffix',
                style: small),
            const SizedBox(width: Sp.x8),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: SizedBox(
                  height: 3,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: p.line),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FractionallySizedBox(
                          widthFactor: frac,
                          heightFactor: 1,
                          child: Container(color: a.acc[0]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ));
    }

    // (240-5) آخر عملية على الحساب
    final l = st.last;
    if (l != null) {
      final d = DateTime.tryParse(l.date);
      final who = l.note.isNotEmpty
          ? l.note
          : (l.cat.isNotEmpty ? catLabel(l.cat) : '');
      final when = d == null ? l.date : longDate(d, a.tr.lang);
      rows.add(Text('${t('prof_last')}: ${who.isEmpty ? when : '$who · $when'}',
          maxLines: 1, overflow: TextOverflow.ellipsis, style: small));
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 44, top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rows,
      ),
    );
  }

  // (239) صف الحساب: أفاتار صغير + الاسم و«الحساب الحالي» تحته، والقلم في
  // الآخر (والحذف جنبه لأي حساب مش شغال). نفس الضغطات ونفس الحوارات بالحرف.
  // (240) وتحتهم سطور التفاصيل.
  Widget _accRow(BuildContext context, WidgetRef ref, AppScope a,
      String curLabel, ProfileMeta m, bool active, String name, _AccStat? st) {
    final p = a.pal;
    final tt = a.tr.t;
    final n = ref.read(profilesProvider.notifier);
    return PressHighlight(
      haptic: false, // (239) الضغط على الحساب كان من غير هابتيك، ويفضل كده
      onTap: () async {
        if (active) return;
        final sm = Overlay.of(context, rootOverlay: true);
        await n.switchTo(m.id);
        toastOv(sm, tt('prof_switched'));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: a.acc[0].withValues(alpha: active ? .22 : .10),
                  ),
                  child: Text(name.substring(0, 1),
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: Fs.body,
                          color: a.acc[0])),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: TextStyle(
                              fontSize: Fs.title,
                              fontWeight: FontWeight.w600,
                              color: p.text)),
                      if (active)
                        Text(curLabel,
                            style: TextStyle(fontSize: Fs.small, color: a.acc[0])),
                    ],
                  ),
                ),
                // (374) زر القلم باسمه.
                Semantics(
                  button: true,
                  label: tt('prof_rename'),
                  child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () async {
                    final nn = await _ask(context, tt('prof_rename'), m.name);
                    if (nn != null) await n.rename(m.id, nn);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(Sp.x10),
                    child: Icon(CupertinoIcons.pencil, size: 20, color: p.mut),
                  ),
                  ),
                ),
                if (!active)
                  Semantics(
                    button: true,
                    label: '${tt('delete')} ${m.name}',
                    child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      final ok = await showIosAlert<bool>(
                        context,
                        content:
                            Text(tt('prof_del_q'), style: TextStyle(color: p.text)),
                        actions: [
                          IosAlertAction(tt('cancel'), null),
                          IosAlertAction(tt('delete'), true, destructive: true),
                        ],
                      );
                      if (ok == true) await n.remove(m.id);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(Sp.x10),
                      child:
                          Icon(CupertinoIcons.delete, size: 20, color: Sem.exp),
                    ),
                  ),
                  ),
              ],
            ),
            if (st != null) _accDetails(a, st),
          ],
        ),
      ),
    );
  }

  /// (240-6) تصدير تقرير العائلة PDF — نفس محرّك التقرير الموجود.
  Widget _pdfRow(BuildContext context, AppScope a, List<_AccStat> items) {
    final p = a.pal;
    final t = a.tr.t;
    return IosCard(
      padding: EdgeInsets.zero,
      child: PressHighlight(
        haptic: false,
        onTap: items.isEmpty
            ? null
            : () => showShareSheet(
                  context,
                  name: 'mycash-family-${isoDay(DateTime.now())}.pdf',
                  build: () => ReportPdf.family(
                      [for (final s in items) (s.name, s.data)], a.tr,
                      font: resolvePdfFont(items.first.data.rest['font'])),
                ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFD63028),
                  borderRadius: BorderRadius.circular(7),
                ),
                child:
                    const Icon(CupertinoIcons.doc_richtext, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('prof_pdf'),
                        style: TextStyle(
                            fontSize: Fs.bodyL,
                            fontWeight: FontWeight.w600,
                            color: p.text)),
                    Text(t('prof_pdf_sub'),
                        style: TextStyle(fontSize: Fs.small, color: p.mut)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// تقرير العائلة: دخل ومصروف كل حساب، والإجمالي **لكل عملة على حدة**
  /// (240) — ممنوع نجمع عملتين مختلفتين في رقم واحد.
  Widget _familyCard(AppScope a, Map<String, _AccStat> st, ProfileState ps) {
    final p = a.pal;
    final t = a.tr.t;
    final items = [
      for (final m in ps.list)
        if (st[m.id] != null) st[m.id]!
    ];
    final multi = items.map((e) => e.cur.trim()).toSet().length > 1;
    final byCur = <String, List<num>>{};
    for (final s in items) {
      final e = byCur.putIfAbsent(s.cur.trim(), () => <num>[0, 0]);
      e[0] += s.inc;
      e[1] += s.exp;
    }
    String money(num v, String c, {bool plus = false}) =>
        '${plus && v > 0 ? '+' : ''}${fmtNum(v)}${c.isEmpty ? '' : ' $c'}';

    return IosCard(
      child: Column(
        children: [
          for (final s in items)
            // (310) P2-12: كل رقم جنبه اسمه، وسطرين مش تلات أعمدة
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                  const SizedBox(height: Sp.x2),
                  // (378) دخل/مصروف: كل جوز في Row صغير، والاتنين في Wrap
                  // عشان عند ١٣٠٪+ الجوز التاني ينزل سطر بدل overflow ١١px.
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                        Text('${t('rep_income')} ',
                            style: TextStyle(
                                fontSize: Fs.small, color: p.mut)),
                        Text(
                            money(s.inc, multi ? s.cur.trim() : '',
                                plus: true),
                            style: const TextStyle(
                                fontSize: Fs.small,
                                color: Sem.inc,
                                fontWeight: FontWeight.w700)),
                      ]),
                      Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                        Text('${t('rep_expense')} ',
                            style: TextStyle(
                                fontSize: Fs.small, color: p.mut)),
                        Text(money(-s.exp, multi ? s.cur.trim() : ''),
                            style: const TextStyle(
                                fontSize: Fs.small,
                                color: Sem.exp,
                                fontWeight: FontWeight.w700)),
                      ]),
                    ],
                  ),
                ],
              ),
            ),
          if (items.length > 1) ...[
            Divider(color: p.line),
            for (final e in byCur.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                          byCur.length > 1
                              ? '${t('prof_total')} · ${e.key}'
                              : t('prof_total'),
                          style: TextStyle(
                              fontWeight: FontWeight.w800, color: p.text)),
                    ),
                    Text(
                        money(e.value[0] - e.value[1], multi ? e.key : '',
                            plus: true),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: e.value[0] - e.value[1] >= 0
                                ? Sem.inc
                                : Sem.exp)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final ps = ref.watch(profilesProvider);
    ref.watch(appProvider); // لتحديث التقرير مع تغيّر البيانات
    final n = ref.read(profilesProvider.notifier);
    final me = t('prof_me');
    String nameOf(ProfileMeta m) => m.name.isEmpty ? (m.id == 'p0' ? me : t('friend')) : m.name;

    // (239) «إضافة حساب» بقت صف جوه كارت الحسابات (دايرة + وكلام بلون التمييز)
    // بدل الزر الأزرق المصمت بعرض الشاشة. نفس الضغط ونفس حوار الاسم.
    final addRow = PressHighlight(
      haptic: false, // (239) زر الإضافة القديم كان من غير هابتيك
      onTap: () async {
        final nn = await _ask(context, t('prof_new'), '');
        if (nn != null) await n.add(nn);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
        child: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: a.acc[0], width: 1.6),
              ),
              child: Icon(CupertinoIcons.add, size: 15, color: a.acc[0]),
            ),
            const SizedBox(width: 12),
            Text(t('prof_add'),
                style: TextStyle(
                    fontSize: Fs.title,
                    fontWeight: FontWeight.w500,
                    color: a.acc[0])),
          ],
        ),
      ),
    );

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('set_family'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 40),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x12),
              child: Text(t('prof_hint'), style: TextStyle(fontSize: Fs.p13_5, color: p.mut, height: 1.7)),
            ),
            FutureBuilder<Map<String, _AccStat>>(
              future: _stats(ref, ps, me),
              builder: (ctx, snap) {
                final st = snap.data ?? const <String, _AccStat>{};
                final items = [
                  for (final m in ps.list)
                    if (st[m.id] != null) st[m.id]!
                ];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    IosGroup(
                      dividerIndent: 58,
                      rows: [
                        for (var i = 0; i < ps.list.length; i++)
                          _accRow(context, ref, a, t('prof_current'), ps.list[i],
                              ps.list[i].id == ps.active, nameOf(ps.list[i]), st[ps.list[i].id]),
                        addRow,
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x2, Sp.x4, Sp.x8),
                      child: Text(t('prof_report'),
                          style: TextStyle(
                              fontSize: Fs.sub,
                              fontWeight: FontWeight.w600,
                              color: p.mut)),
                    ),
                    _familyCard(a, st, ps),
                    _pdfRow(context, a, items),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
