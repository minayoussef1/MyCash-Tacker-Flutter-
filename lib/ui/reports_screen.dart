import 'dart:math' as math;
import '../core/theme/tokens.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/names.dart';
import '../core/logic/finance.dart';
import '../core/logic/home_logic.dart';
import '../core/models/cats.dart';
import '../core/logic/report_logic.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/state/log_focus.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'add_screen.dart';
import 'export_sheet.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'stack_menu.dart';
import '../core/theme/sys.dart';

/// (398) لون الفئة من جدول cats، والمخصصة اللي مالهاش لون بتاخد الرمادي.
Color _catColorOf(String c) => Color(kCatTints[c] ?? 0xFF8E8E93);

/// (335) مقطع معزول من الشمال لليمين: النسبة والمبلغ الموقّع بيتقروا 65% و-288
/// زي المرجع، بدل ما الـbidi ينقل العلامة على الشمال.
String _ltr(String s) => '$s\u200e';

/// (335) مبلغ بمنزلتين عشريتين دايمًا زي كارت المرجع: 288 -> 288.00، والسالب
/// بعلامته من fmtNum (بيطلع ورا الأرقام في العربي زي السجل).
String _amount2(num v) => fmtMoney(v);

/// (516) «آخر ٣ أشهر» برقم اللغة: الحرف الثابت كان فيه 3 لاتيني.
String _qLabel(String Function(String) t) =>
    t('rep_q').replaceFirst('{n}', fmtNum(3));

/// التقارير: ملخص + حسب البند + خلال الوقت + مقارنة الشهور + تحليل.
class ReportsScreen extends ConsumerStatefulWidget {
  final ValueChanged<int> onGo;

  /// (362) لما الرئيسية تفتح التقارير على فترة محددة (أسبوع «ملخص الأسبوع»)،
  /// الشاشة بتبدأ على الوضع المخصص بنفس الفترة بدل شهر كامل.
  final DateTimeRange? initialRange;

  /// (490) الشاشات الفرعية (حسب البند / خلال الوقت / مقارنة / تحليل /
  /// المستحق / الجهة / الوسم) بقت راوت حقيقي فوق التقارير، مش تبديل جوه نفس
  /// الراوت: السحب من الحافة وزرار الرجوع النظامي بيرجعوا للتقارير،
  /// والصفحة اللي وراها بتبان أثناء السحب.
  final String initialSub;
  const ReportsScreen(
      {super.key, required this.onGo, this.initialRange, this.initialSub = ''});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  /// (493) مقبض زر الفلاتر — القايمة بتتلزق فيه زي UIMenu.
  final GlobalKey _filterKey = GlobalKey();
  String _mode = 'm';

  @override
  void initState() {
    super.initState();
    final r = widget.initialRange;
    if (r != null) {
      _mode = 'c';
      _custom = r;
    }
    _sub = widget.initialSub;
  }
  int _off = 0;
  DateTimeRange? _custom;
  String _sub = '';

  /// (253) اتجاه السحب: 1 = الشهر الأقدم جاي من اليمين
  int _dir = 1;

  /// (490) خطوة فرعية = راوت حقيقي فوق التقارير.
  void _openSub(String sub) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ReportsScreen(
              onGo: widget.onGo,
              initialRange: widget.initialRange,
              initialSub: sub,
            )));
  }

  /// (335) ضغطة على بند في التقارير بتفتح تبويب السجل مفلتر على البند
  /// والفترة اللي التقرير واقف عليها. الرقم 2 = تبويب السجل في الشل.
  void _openLedgerFor(String cat, ReportRange r) {
    ref.read(logFocusProvider.notifier).state =
        LogFocus(cat: cat, from: r.si, to: r.ei, label: r.label);
    widget.onGo(2);
  }

  String get _lKey => 'l$_mode|$_off|${_mode == 'c' ? _custom : ''}';
  String get _bKey => 'b$_mode|$_off';

  void _go(int d) {
    if (_mode == 'c') return;
    setState(() {
      _dir = d;
      _off += d;
    });
  }

  void _swipe(DragEndDetails e) {
    final v = e.primaryVelocity ?? 0;
    if (v < -180) {
      _go(1); // سحب لشمال = الشهر اللي فات
    } else if (v > 180) {
      _go(-1);
    }
  }

  /// (253) الشهر الجديد بييجي من ناحية والقديم بيخرج من الناحية التانية
  Widget _slideFx(String curKey, Widget child, Animation<double> anim) {
    final isIn = child.key == ValueKey<String>(curKey);
    final dx = (isIn ? _dir : -_dir).toDouble();
    final pos = isIn
        ? Tween<Offset>(begin: Offset(dx, 0), end: Offset.zero).animate(anim)
        : Tween<Offset>(begin: Offset.zero, end: Offset(dx, 0)).animate(anim);
    return SlideTransition(
        position: pos, child: FadeTransition(opacity: anim, child: child));
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final s = d.settings;
    final cur = s.cur;
    final now = DateTime.now();
    final r = _mode == 'c'
        ? customReportRange(_custom!.start, _custom!.end, s.lang)
        : reportRange(_mode, _off, s.startDay, now, s.lang);
    final L = inRange(d.tx, r);
    // (376) فترة مفيهاش ولا حركة: مفيش تصدير، والإجراء هو تسجيل حركة.
    final emptyPeriod = L.isEmpty && _sub.isEmpty;
    final sm = sumsOf(L);
    // (522) توقع نهاية الشهر انتقل من الرئيسية هنا: نفس الحساب بالحرف
    // (forecast على شهر النهارده مش على فترة التقرير)، فمفيش نسخة تانية.
    final perNow = periodOf(s.startDay, now);
    final monthL = [
      for (final x in d.tx)
        if (x.date.compareTo(perNow.si) >= 0 && x.date.compareTo(perNow.ei) <= 0) x
    ];
    final monthSm = sumsOf(monthL);
    final fc = forecast(d, perNow, monthL, daysLeftIn(perNow, now), monthSm.bal, now);
    String money(num v) => '${_amount2(v)} $cur'.trim();
    // (271) العملات: الأرقام فوق كلها بالعملة الأساسية، وبنقول بأي سعر
    // اتحوّلت، ولو فيه عمليات من غير سعر بنقول إنها مش داخلة في الأرقام.
    final fxUsed = <String>{};
    var fxSkip = 0;
    for (final x in L) {
      if (x.cur.isEmpty) continue;
      if (rateOf(d, x.cur) > 0) {
        fxUsed.add(x.cur);
      } else {
        fxSkip++;
      }
    }
    final fxLine = <String>[
      if (fxUsed.isNotEmpty)
        t('rep_fx').replaceFirst('{x}',
            fxUsed.map((c) => '${d2a(rateOf(d, c))} $cur/$c').join(' · ')),
      if (fxSkip > 0) t('rep_fx_skip').replaceFirst('{n}', d2a(fxSkip)),
    ];

    final subTitles = {
      'cat': t('rep_cat'),
      'time': t(_mode == 'c'
          ? 'rep_time_range'
          : _mode == 'y'
              ? 'rep_time_m'
              : (_mode == 'q' ? 'rep_time_w' : 'rep_time_d')),
      'cmp': t('rep_cmp'),
      'ins': t('rep_ins'),
      'worth': t('rep_netw_s'),
      'payee': t('rep_payee'),
      'tag': t('rep_tag'),
    };

    Widget body;
    // (307) P2-18: فترة مفيهاش ولا حركة — حالة فاضية واحدة بدل أربع صفوف أصفار
    if (L.isEmpty && _sub.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.only(top: Sp.x30),
        child: EmptyState(
            a: a,
            icon: CupertinoIcons.chart_bar_alt_fill,
            title: t('rep_empty'),
            sub: t('rep_empty_sub'),
            btnLabel: t('add_tx'),
            onBtn: () => openAddScreen(context)),
      );
    } else if (_sub == 'cat') {
      body = _catBody(a, L, sm.expense, cur, r);
    } else if (_sub == 'time') {
      body = Column(children: [
        _Card(child: _BarsChart(bars: expenseBars(_mode, r, L))),
        const SizedBox(height: 12),
        _netWorth(a, d, now),
      ]);
    } else if (_sub == 'cmp') {
      body = _cmpBody(a, d, now);
    } else if (_sub == 'ins') {
      body = _insBody(a, L, cur);
    } else if (_sub == 'worth') {
      body = _netWorth(a, d, now);
    } else if (_sub == 'payee') {
      body =
          _groupBody(a, expenseByPayee(L), sm.expense, cur, t('rep_no_payee'));
    } else if (_sub == 'tag') {
      body = _groupBody(a, expenseByTag(L), sm.expense, cur, t('rep_no_tag'));
    } else {
      // (329) الشكل الجديد: هيرو + «أين تذهب أموالك؟» + «تحليل وإحصاءات متقدمة»
      final label = r.label.isEmpty ? _qLabel(t) : r.label;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // (268) في وضع السنة: اتجاه 12 شهر قبل الأرقام (زي ما كان)
          if (_mode == 'y') ...[
            _yearCard(a, d, r, cur),
            const SizedBox(height: 12),
          ],
          _heroCard(a, sm, L, cur, label, money, t),
          // (522) كارت التوقع: مكانه في التقرير بعد الهيرو.
          if (fc.kind == 'ok' && fc.end > 0) ...[
            const SizedBox(height: 12),
            _proposalCard(context, a, p,
                icon: CupertinoIcons.calendar,
                title: '${t('fc_title')}: ${amtText(fc.end.round(), cur)}',
                sub: t('month_left_sub')
                    .replaceFirst('{pct}', fmtNum(20))
                    .replaceFirst(
                        '{alt}', amtText((fc.end + monthSm.income * 20 / 100).round(), cur)),
                tap: false),
          ],
          if (fxLine.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x6, Sp.x8, Sp.x6, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in fxLine)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Sp.x3),
                      child: Text(line,
                          style: TextStyle(fontSize: Fs.p11_5, color: p.mut)),
                    ),
                ],
              ),
            ),
          IosGroupHeader(title: t('rep_where'), tight: true),
          const SizedBox(height: Sp.x8),
          _catCard(a, L, sm.expense, cur, r, t),
          IosGroupHeader(title: t('rep_adv'), tight: true),
          const SizedBox(height: Sp.x8),
          _advCard(a, d, now, L, r, t),
        ],
      );
    }

    // (488) المحتوى بيفوت ورا الدوك: الحشو السفلي جوه الليستة.
    final bodyList = Padding(
      padding: EdgeInsets.zero,
      child: GestureDetector(
        // (253) سحب أفقي بين الشهور من غير ما يلمس الأسهم
        onHorizontalDragEnd: _swipe,
        child: ListView(
          // (333) الماكيت: حافة الكارت 14pt من حرف الشاشة (كانت 16)
          padding: EdgeInsets.fromLTRB(
              Sp.x14, Sp.x8, Sp.x14, dockBottomPad(context) + Sp.x12),
          children: [
            if (_sub.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: Sp.x14),
                child: Row(
                  children: [
                    IosBackButton(onTap: () => Navigator.of(context).maybePop()),
                    Expanded(
                      child: Center(
                        child: Text(subTitles[_sub]!,
                            // (323) نفس مقاس شريط التنقل (١٧)
                            style: TextStyle(
                                fontSize: Fs.navTitle,
                                fontWeight: FontWeight.w800,
                                color: p.text)),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
            _ReportSegments(
              mode: _mode,
              onChanged: (v) {
                if (v == 'c') {
                  _pickRange(r);
                } else if (v != _mode) {
                  setState(() {
                    _mode = v;
                    _off = 0;
                  });
                }
              },
            ),
            SizedBox(
              height: 59,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: [
                    if (_mode != 'c')
                      // (377) كان IconButton ب٤٨×٤٨ من غير اسم في الشجرة.
                      TapArea(
                        onTap: () => _go(-1),
                        label: t('a11y_prev'),
                        child: Icon(CupertinoIcons.chevron_left,
                            size: 17, color: p.mut),
                      )
                    else
                      const SizedBox(width: 48),
                    Expanded(
                      child: GestureDetector(
                        key: const ValueKey('report-month-open'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _pickRange(r),
                        child: AnimatedSwitcher(
                          duration: Duration(milliseconds: noAnim ? 0 : 280),
                          transitionBuilder: (c, an) => _slideFx(_lKey, c, an),
                          child: Row(
                            key: ValueKey<String>(_lKey),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                  child: Text(_mode == 'q' ? _qLabel(t) : r.label,
                                      textDirection: a.tr.isAr
                                          ? TextDirection.rtl
                                          : TextDirection.ltr,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: Fs.bodyS,
                                          height: 1,
                                          fontWeight: FontWeight.w700,
                                          color: p.text))),
                              const SizedBox(width: 7),
                              Icon(CupertinoIcons.calendar,
                                  size: 15, color: p.text),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_mode != 'c')
                      TapArea(
                        onTap: () => _go(1),
                        label: t('a11y_next'),
                        // (379) سهم «التالي» من القاعدة الواحدة: بيشاور على
                        // الحرف اللي بيقف عليه، فبيقلب في العربي.
                        child: Icon(chevIconOf(context, start: false),
                            size: 17, color: p.mut),
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
            if (_sub.isEmpty) ..._perfCards(d, now, cur),
            AnimatedSwitcher(
              duration: Duration(milliseconds: noAnim ? 0 : 280),
              transitionBuilder: (c, an) => _slideFx(_bKey, c, an),
              layoutBuilder: (cur0, prev) => Stack(
                alignment: AlignmentDirectional.topStart,
                children: [...prev, if (cur0 != null) cur0],
              ),
              child: KeyedSubtree(key: ValueKey<String>(_bKey), child: body),
            ),
          ],
        ),
      ),
    );
    // (402) صفحة التقارير بقت نفس صفحة التطبيق بالظبط (كانت #F1F2F4، لون
    // تالت ما بيطابقش لا الصفحة ولا الكارت).
    final pageColor = p.page;
    if (_sub.isNotEmpty)
      return ColoredBox(
          color: pageColor,
          child: bodyList); // صفحة فرعية: شريطها الحالي كما هو
    return ColoredBox(
        color: pageColor,
        child: LargeTitlePage(
          title: t('rep_title'),
          // (333) الماكيت: الكبسولات على نفس سطر العنوان، مش سطر لوحدها فوقه
          trailingInTitle: true,
          // (329) تحت العنوان: الفترة الحالية + أيقونة تقويم، زي الماكيت
          underTitle: _rangeChip(a, r, t),
          trailing: [
            // (329) زر التحكم: بيجمع التحليلات اللي الماكيت مش بيعرضها في الشاشة
            // الرئيسية (التاجر/الوسم/صافي الثروة) — مفيش زر ميّت.
            RoundBtn(
              key: _filterKey,
              size: 38,
              onTap: _moreMenu,
              child: Icon(CupertinoIcons.slider_horizontal_3,
                  size: 18, color: p.text, semanticLabel: t('rep_more')),
            ),
            const SizedBox(width: Sp.x8),
            // (376) مفيش تصدير لفترة فاضية: الزرار بيختفي بدل ما يصدّر PDF فاضي.
            if (!emptyPeriod)
              // (258) كارت الملف بيطلع من الزرار ده بالظبط — (329) بقى كبسولة بيضا
              Builder(builder: (btn) {
                return GestureDetector(
                  onTap: () {
                    final box = btn.findRenderObject() as RenderBox?;
                    openExportSheet(
                      context,
                      d: d,
                      tr: a.tr,
                      range: ReportRange(r.s, r.e, r.si, r.ei,
                          r.label.isEmpty ? _qLabel(t) : r.label),
                      from: box != null && box.hasSize
                          ? box.localToGlobal(Offset.zero) & box.size
                          : null,
                    );
                  },
                  child: Container(
                    height: 38,
                    padding: const EdgeInsetsDirectional.only(
                        start: Sp.x14, end: Sp.x12),
                    decoration: BoxDecoration(
                      color: p.panel,
                      borderRadius: BorderRadius.circular(Rd.pill),

                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(t('export_pdf'),
                            style: TextStyle(
                                fontSize: Fs.sub,
                                height: 1,
                                fontWeight: FontWeight.w700,
                                color: p.text)),
                        const SizedBox(width: Sp.x6),
                        Icon(CupertinoIcons.share,
                            size: 17,
                            color: a.acc[0],
                            semanticLabel: t('export_pdf')),
                      ],
                    ),
                  ),
                );
              }),
          ],
          body: bodyList,
        ));
  }

  // ---------- (329) الشكل الجديد ----------

  /// (493) مستطيل الزرار في إحداثيات الشاشة، عشان القايمة تتلزق فيه.
  Rect? _anchorOf(GlobalKey k) {
    final ctx = k.currentContext;
    if (ctx == null) return null;
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _moreMenu() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    showMenuDialog(
        context,
        null,
        [
          MenuRow(t('rep_payee'), CupertinoIcons.briefcase_fill,
              () => _openSub('payee')),
          MenuRow(t('rep_tag'), CupertinoIcons.tag_fill,
              () => _openSub('tag')),
          MenuRow(t('rep_netw_s'), CupertinoIcons.chart_pie_fill,
              () => _openSub('worth')),
        ],
        header: t('rep_more'),
        anchor: _anchorOf(_filterKey));
  }

  /// (356) شيت واحد للتاريخ: عجلة شهر/سنة، أو فترة مخصصة بعجلة تحت كل طرف.
  Future<void> _pickRange(ReportRange current) async {
    final pick = await showAppSheet<ReportPick>(
      context,
      ReportRangeSheet(
        initial: _custom ?? DateTimeRange(start: current.s, end: current.e),
        initialMonth: current.s,
      ),
      compact: true,
    );
    if (!mounted || pick == null) return;
    final month = pick.month;
    if (month != null) {
      // الشهر المالي بيبدأ من startDay، فالفارق بيتحسب من بداية الشهر الحالي.
      final d = ref.read(appProvider);
      final base = periodOf(d.settings.startDay, DateTime.now()).s;
      setState(() {
        _mode = 'm';
        _off = (month.year - base.year) * 12 + (month.month - base.month);
        _custom = null;
      });
      return;
    }
    final range = pick.range;
    if (range == null) return;
    setState(() {
      _mode = 'c';
      _custom = range;
      _off = 0;
    });
  }

  /// الفترة الحالية تحت العنوان: «ديسمبر 2026» + أيقونة تقويم.
  Widget _rangeChip(AppScope a, ReportRange r, String Function(String) t) {
    final p = a.pal;
    final label = r.label.isEmpty ? t('rep_q') : r.label;
    // (377) الشريحة عقدة واحدة: كانت بتطلع عنصرين من غير اسم جوه عنصر
    // مسمّى، والجرد الجديد كشفهم.
    return ExcludeSemantics(
      child: Padding(
      padding: const EdgeInsetsDirectional.only(start: Sp.x2, top: Sp.x2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: Fs.small,
                      height: 1,
                      fontWeight: FontWeight.w600,
                      color: p.mut))),
          const SizedBox(width: Sp.x6),
          Icon(CupertinoIcons.calendar,
              size: 14, color: p.mut, semanticLabel: label),
        ],
      ),
      ),
    );
  }

  Widget _cardBox(AppScope a, List<Widget> kids) => Container(
        decoration: BoxDecoration(
          color: iosSurfaceOf(a.pal),
          borderRadius: BorderRadius.circular(cardRadiusOf(a.pal)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: kids),
      );

  /// هيرو: صافي المتبقي + عدد العمليات + الدونات + وسوم الدخل/المصروف/السلف.
  Widget _heroCard(AppScope a, Sums sm, List<Tx> L, String cur, String label,
      String Function(num) money, String Function(String) t) {
    final p = a.pal;
    final dark = p.text.computeLuminance() > .5;
    final net = sm.bal;
    final loans = sm.loan - sm.repay;
    // (335) وسوم الهيرو: الدخل بعلامة + والمصروف بعلامة - من غير كسور،
    // والسلف من غير علامة — زي ما الصورة بتعرضهم.
    String pillMoney(num v, int sign) => sign == 0
        ? amtText(v.abs(), cur).trim()
        : '${_ltr('${sign > 0 ? '+' : '-'}${fmtNum(v.abs())}')} $cur'.trim();
    // (331) الحلقة = المصروفات مقسّمة على البنود بألوان البنود نفسها، بنفس
    // ترتيب كارت «المصروفات حسب البند» تحتها. آخر البنود بتتلم في شريحة رمادية
    // عشان الحلقة تفضل مقروءة لو البنود كتير.
    final byCat = expenseByCat(L);
    final shown = byCat.take(5).toList();
    final rest = byCat.skip(5).fold<num>(0, (x, e) => x + e.value);
    final parts = <(Color, double)>[
      for (final e in shown) (_catColorOf(e.key), e.value.toDouble()),
      if (rest > 0) (Sys.grayLight, rest.toDouble()),
    ];
    final total = parts.fold<double>(0, (s, e) => s + e.$2);
    Widget legend(String txt, Color c, IconData ic) => Container(
          padding: const EdgeInsetsDirectional.only(
              start: Sp.x6, end: Sp.x8, top: 5, bottom: 5),
          decoration: BoxDecoration(
            color: c.withValues(alpha: dark ? .22 : .12),
            borderRadius: BorderRadius.circular(Rd.pill),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(ic, size: 12, color: c),
            const SizedBox(width: Sp.x4),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(txt,
                    maxLines: 1,
                    style: TextStyle(
                        fontSize: Fs.p10,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: c)),
              ),
            ),
          ]),
        );
    return _cardBox(a, [
      Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x12, Sp.x14, Sp.x10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // الدونات على الشمال في RTL (آخر عنصر)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('rep_net_left'),
                      style: TextStyle(
                          fontSize: Fs.sub,
                          height: 1.0,
                          fontWeight: FontWeight.w600,
                          color: p.mut)),
                  const SizedBox(height: Sp.x4),
                  Text(money(net),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.p25,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                          color: net < 0 ? expText(p) : incText(p))),
                  const SizedBox(height: Sp.x4),
                  Text(
                      '${t('rep_ops').replaceFirst('{n}', d2a(L.length)).replaceFirst('{w}', opsWord(a.tr.isAr, L.length))} • $label',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.small, height: 1.0, color: p.mut)),
                ],
              ),
            ),
            const SizedBox(width: Sp.x10),
            SizedBox(
              width: 82,
              height: 82,
              child: CustomPaint(painter: _RingPainter(parts, total)),
            ),
          ],
        ),
      ),
      // (331) التلاتة في سطر واحد زي الماكيت: كل واحد بياخد تلته، والنص
      // بيصغّر لوحده لو طال بدل ما ينزل سطر تاني.
      Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x14, 0, Sp.x14, Sp.x10),
        child: Row(
          children: [
            Expanded(
              child: legend('${t('rep_inc_s')}: ${pillMoney(sm.income, 1)}',
                  Sys.incomeLight, CupertinoIcons.arrow_up_right),
            ),
            const SizedBox(width: Sp.x4),
            Expanded(
              child: legend('${t('rep_exp_s')}: ${pillMoney(sm.expense, -1)}',
                  Sys.expenseLight, CupertinoIcons.arrow_down_left),
            ),
            const SizedBox(width: Sp.x4),
            Expanded(
              child: legend('${t('rep_loan_s')}: ${pillMoney(loans, 0)}',
                  Sys.purpleLight, CupertinoIcons.person_fill),
            ),
          ],
        ),
      ),
    ]);
  }

  /// المصروفات حسب البند: أول ٣ بنود + «عرض الكل».
  Widget _catCard(AppScope a, List<Tx> L, num total, String cur, ReportRange r,
      String Function(String) t) {
    final p = a.pal;
    final dark = p.text.computeLuminance() > .5;
    final cats = expenseByCat(L).take(3).toList();
    final metaStyle = TextStyle(
        fontSize: Fs.p12_5,
        height: 1,
        fontWeight: FontWeight.w600,
        color: dark ? const Color(0xFFBCBCC3) : const Color(0xFF48484E));
    Widget row(MapEntry<String, num> e) {
      final c = _catColorOf(e.key);
      final f = total <= 0 ? 0.0 : (e.value / total).clamp(0.0, 1.0);
      final glyph = switch (e.key) {
        kCatFood => const AppIcon.raw(
            r'<path d="M3 9a9 7 0 0 1 18 0v1H3zm-1 3h20v2H2zm1 4h18v1a3 3 0 0 1-3 3H6a3 3 0 0 1-3-3z"/>',
            size: 24,
            color: Colors.white,
            filled: true,
          ),
        final category => Icon(
            switch (category) {
              kCatTransport => CupertinoIcons.car_fill,
              kCatBills => CupertinoIcons.bolt_fill,
              kCatShopping => CupertinoIcons.cart_fill,
              kCatHealth => CupertinoIcons.heart_fill,
              kCatFun => CupertinoIcons.game_controller_solid,
              kCatEdu => CupertinoIcons.book_fill,
              kCatDebts => CupertinoIcons.creditcard_fill,
              _ => CupertinoIcons.tag_fill,
            },
            size: 24,
            color: Colors.white),
      };
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openLedgerFor(e.key, r),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: c, borderRadius: BorderRadius.circular(Rd.l)),
                child: glyph,
              ),
              const SizedBox(width: Sp.x8),
              Expanded(
                  child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(catLabel(e.key),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: Fs.body,
                                height: 1,
                                fontWeight: FontWeight.w600,
                                color: p.text))),
                    const SizedBox(width: Sp.x6),
                    // (335) المبلغ والنسبة في سطر واحد زي المرجع، والنسبة
                    // بتترسم LTR عشان الـ% تيجي بعد الرقم (65%) مش قبله.
                    Expanded(
                        child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Flexible(
                            child: Text(amtText(e.value.round(), cur),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: metaStyle)),
                        Text(' · ', style: metaStyle),
                        Text('${d2a((f * 100).round())}%',
                            textDirection: TextDirection.ltr,
                            maxLines: 1,
                            style: metaStyle),
                      ],
                    )),
                  ]),
                  const SizedBox(height: Sp.x4),
                  Stack(alignment: AlignmentDirectional.centerStart, children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                          color: p.line.withValues(alpha: .55),
                          borderRadius: BorderRadius.circular(Rd.pill)),
                      child: const SizedBox(width: double.infinity, height: 7),
                    ),
                    if (f > 0)
                      FractionallySizedBox(
                        widthFactor: f,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                              color: c,
                              borderRadius: BorderRadius.circular(Rd.pill)),
                          child: const SizedBox(height: 7),
                        ),
                      ),
                  ]),
                ],
              )),
            ]),
          ),
        ),
      );
    }

    return _cardBox(a, [
      Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x6, Sp.x8, Sp.x2),
        child: Row(
          children: [
            Expanded(
              child: Text(t('rep_cat'),
                  style: TextStyle(
                      fontSize: Fs.body,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      color: p.text)),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openSub('cat'),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Sp.x6, vertical: Sp.x4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(t('rep_all'),
                      style: TextStyle(
                          fontSize: Fs.small,
                          height: 1,
                          fontWeight: FontWeight.w600,
                          color: a.acc[0])),
                  Icon(chevIconOf(context, start: false),
                      size: 13, color: a.acc[0]),
                ]),
              ),
            ),
          ],
        ),
      ),
      if (cats.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x4, Sp.x14, Sp.x16),
          child: Text(t('rep_no_exp'),
              style: TextStyle(fontSize: Fs.sub, color: p.mut)),
        )
      else
        for (final category in cats) row(category),
      const SizedBox(height: Sp.x8),
    ]);
  }

  /// تحليل وإحصاءات متقدمة: تلات صفوف، كل واحد بيفتح صفحته.
  Widget _advCard(AppScope a, AppData d, DateTime now, List<Tx> L,
      ReportRange r, String Function(String) t) {
    final p = a.pal;
    final dark = p.text.computeLuminance() > .5;
    final bars = expensePreview(r, L);
    final maxV = bars.fold<double>(0, (m, b) => math.max(m, b));
    // مقارنة الشهر الحالي باللي فاته — من البيانات نفسها، ومن غير رقم مخترع.
    final s = d.settings;
    final cm = reportRange('m', 0, s.startDay, now, s.lang);
    final pm = reportRange('m', -1, s.startDay, now, s.lang);
    final curExp = sumsOf(inRange(d.tx, cm)).expense;
    final prevExp = sumsOf(inRange(d.tx, pm)).expense;
    String? pctTxt;
    if (prevExp > 0 && curExp > 0) {
      final pct = ((curExp - prevExp) * 100 / prevExp).round();
      pctTxt = pct <= 0
          ? t('rep_less').replaceFirst('{p}', d2a(pct.abs()))
          : t('rep_up').replaceFirst('{p}', d2a(pct));
    }
    final warn = sumsOf(L).expense > sumsOf(L).income;

    Widget pill(String txt, Color c) => Container(
          padding: const EdgeInsetsDirectional.only(
              start: 7, end: 9, top: 3, bottom: 3),
          decoration: BoxDecoration(
            color: c.withValues(alpha: dark ? .24 : .14),
            borderRadius: BorderRadius.circular(Rd.pill),
          ),
          child: Text(txt,
              style: TextStyle(
                  fontSize: Fs.cap, fontWeight: FontWeight.w700, color: c)),
        );

    Widget row({
      required IconData icon,
      required Color col,
      required String title,
      required String sub,
      Widget? trailing,
      required VoidCallback onTap,
    }) =>
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Sp.x14, 9, Sp.x12, 9),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: col, borderRadius: BorderRadius.circular(Rd.s)),
                  child: Icon(icon, size: 17, color: Colors.white),
                ),
                const SizedBox(width: Sp.x10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: Fs.bodyS,
                              height: 1,
                              fontWeight: FontWeight.w700,
                              color: p.text)),
                      const SizedBox(height: 1),
                      Text(sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: Fs.p11_5, color: p.mut)),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  trailing,
                  const SizedBox(width: Sp.x6),
                ],
                Icon(chevIconOf(context, start: false), size: 14, color: p.mut),
              ],
            ),
          ),
        );

    Widget sep() => Padding(
          padding:
              const EdgeInsetsDirectional.only(start: Sp.x14 + 32 + Sp.x10),
          child: Container(height: .5, color: dark ? p.line : kSepLine),
        );

    return _cardBox(a, [
      row(
        icon: CupertinoIcons.chart_bar_fill,
        col: const Color(0xFF5AC8FA),
        title: t(_mode == 'c'
            ? 'rep_time_range'
            : _mode == 'y'
                ? 'rep_time_m'
                : _mode == 'q'
                    ? 'rep_time_w'
                    : 'rep_time_d'),
        sub: t(_mode == 'm' ? 'rep_day_sub' : 'rep_range_sub'),
        trailing: _MiniBars(bars: bars, max: maxV),
        onTap: () => _openSub('time'),
      ),
      sep(),
      row(
        icon: CupertinoIcons.arrow_left_right,
        col: Sys.indigoLight,
        title: t('rep_cmp'),
        sub: '${cm.label} ${t('rep_vs')} ${pm.label}${pctTxt == null ? '' : ' ($pctTxt)'}',
        trailing:
            pill('↗ ${cm.label.split(' ').first}', Sys.incomeLight),
        onTap: () => _openSub('cmp'),
      ),
      sep(),
      row(
        icon: CupertinoIcons.lightbulb_fill,
        col: Sys.tealLight,
        title: t('rep_ins'),
        sub: t('rep_ins_sub'),
        trailing: warn ? pill(t('rep_alert'), Sys.warningLight) : null,
        onTap: () => _openSub('ins'),
      ),
    ]);
  }

  // ---------- حسب البند ----------
  Widget _catBody(
      AppScope a, List<Tx> L, num total, String cur, ReportRange r) {
    final t = a.tr.t;
    final p = a.pal;
    final ent = expenseByCat(L);
    if (ent.isEmpty) {
      return _Card(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Sp.x12),
            child: Text(t('rep_no_exp'), style: TextStyle(color: p.mut)),
          ),
        ),
      );
    }
    return _Card(
      child: Row(
        children: [
          SizedBox(
            width: 140,
            height: 140,
            child: _DonutTap(
              parts: [
                for (final e in ent)
                  (_catColorOf(e.key), (e.value / total).toDouble())
              ],
              values: [for (final e in ent) e.value],
              labels: [for (final e in ent) catLabel(e.key)],
              total: total,
              cur: cur,
              valueStyle: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: Fs.bodyL,
                  color: p.text),
              curStyle: TextStyle(fontSize: Fs.cap, color: p.mut),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              children: [
                for (final e in ent)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Sp.x4),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                              color: _catColorOf(e.key), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(catLabel(e.key),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: p.text, fontWeight: FontWeight.w600)),
                        ),
                        CountUp(
                            value: (e.value / total * 100),
                            fmt: (v) => _ltr(d2a('${v.round()}%')),
                            style: TextStyle(
                                fontWeight: FontWeight.w800, color: p.text)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// (268) قايمة تجميع بسيطة: اسم، مبلغ، ونسبة من المصروف الكلي.
  Widget _groupBody(AppScope a, List<MapEntry<String, num>> ent, num total,
      String cur, String emptyName) {
    final t = a.tr.t;
    final p = a.pal;
    if (ent.isEmpty) {
      return _Card(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Sp.x12),
            child: Text(t('rep_no_exp'), style: TextStyle(color: p.mut)),
          ),
        ),
      );
    }
    final mx = ent.first.value;
    return _Card(
      child: Column(
        children: [
          for (final e in ent)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.key.isEmpty ? emptyName : e.key,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: Fs.p14_5,
                                fontWeight: FontWeight.w700,
                                color: e.key.isEmpty ? p.mut : p.text)),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: Container(
                            height: 5,
                            width: (mx <= 0 ? 0 : 160 * (e.value / mx))
                                .clamp(2, 160)
                                .toDouble(),
                            color: a.acc[0].withValues(alpha: .55),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(amtText(e.value, cur),
                          style: TextStyle(
                              fontSize: Fs.p14_5,
                              fontWeight: FontWeight.w800,
                              color: p.text)),
                      if (total > 0)
                        Text('${d2a('${(e.value / total * 100).round()}')}%',
                            style: TextStyle(fontSize: Fs.p11_5, color: p.mut)),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// (268) السنة كلها: 12 شهر، دخل ومصروف جانب لجانب، والمجموع تحت.
  Widget _yearCard(AppScope a, AppData d, ReportRange r, String cur) {
    final t = a.tr.t;
    final p = a.pal;
    final year = r.s.year;
    final tr = yearTrend(d.tx, year);
    num mx = 1;
    num inc = 0, exp = 0;
    for (final m in tr) {
      mx = math.max(mx, math.max(m.income, m.expense));
      inc += m.income;
      exp += m.expense;
    }
    const green = Sys.incomeLight;
    const red = Sys.expenseLight;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(t('rep_year'),
                  style: TextStyle(
                      fontSize: Fs.p15_5,
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              const Spacer(),
              Text(fmtNum(year), style: TextStyle(fontSize: Fs.sub, color: p.mut)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 118,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final m in tr)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Sp.x2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 5,
                                height: 4 + 84 * (m.income / mx),
                                decoration: BoxDecoration(
                                  color: green,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Container(
                                width: 5,
                                height: 4 + 84 * (m.expense / mx),
                                decoration: BoxDecoration(
                                  color: red,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(d2a('${m.m}'),
                              style: TextStyle(fontSize: Fs.p9_5, color: p.mut)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: green, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text(t('rep_trend_in'),
                  style: TextStyle(fontSize: Fs.p11_5, color: p.mut)),
              const SizedBox(width: 12),
              Container(
                  width: 8,
                  height: 8,
                  decoration:
                      const BoxDecoration(color: red, shape: BoxShape.circle)),
              const SizedBox(width: 5),
              Text(t('rep_trend_out'),
                  style: TextStyle(fontSize: Fs.p11_5, color: p.mut)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(amtText(inc, cur),
                  style: const TextStyle(
                      fontSize: Fs.bodyS,
                      fontWeight: FontWeight.w800,
                      color: green)),
              const Spacer(),
              Text(amtText(exp, cur),
                  style: const TextStyle(
                      fontSize: Fs.bodyS,
                      fontWeight: FontWeight.w800,
                      color: red)),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- صافي الثروة ----------
  Widget _netWorth(AppScope a, AppData d, DateTime now) {
    final t = a.tr.t;
    final p = a.pal;
    final pts = netWorthPoints(d, now);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('rep_networth'),
              style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 10),
          SizedBox(
            height: 120,
            child: CustomPaint(
              size: const Size(double.infinity, 120),
              painter: _LinePainter(
                  [for (final x in pts) x.$2.toDouble()], a.acc[0], p.line),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final x in pts)
                Text(monthName(x.$1, d.settings.lang),
                    style: TextStyle(fontSize: Fs.p10, color: p.mut)),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- مقارنة الشهور ----------
  Widget _cmpBody(AppScope a, AppData d, DateTime now) {
    final t = a.tr.t;
    final p = a.pal;
    if (d.tx.isEmpty) {
      // (276) حالة فاضية حقيقية بدل سطر رمادي في كارت فاضي
      return _Card(
        child: EmptyState(
          a: a,
          icon: CupertinoIcons.chart_bar,
          title: t('rep_no_data'),
          sub: t('rep_no_data_sub'),
        ),
      );
    }
    final data = monthCompare(d, now);
    final mx =
        data.fold<num>(1, (m, x) => math.max(m, math.max(x.income, x.expense)));
    const h = 96.0;
    Widget bar(num v, Color c, double o) => Container(
          width: 14,
          height: math.max(2.0, (v / mx * h).toDouble()),
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(
            color: c.withValues(alpha: o),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        );
    final cu = data[5], pr = data[4];
    final ch = pr.expense > 0
        ? ((cu.expense - pr.expense) / pr.expense * 100).round()
        : null;
    return _Card(
      child: Column(
        children: [
          Row(
            children: [
              for (final x in data)
                Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: h,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            bar(x.income, Sem.inc, x.cur ? 1 : .65),
                            bar(x.expense, Sem.exp, x.cur ? 1 : .65),
                          ],
                        ),
                      ),
                      const SizedBox(height: Sp.x4),
                      Text(monthName(x.month, d.settings.lang),
                          style: TextStyle(
                              fontSize: Fs.p10,
                              fontWeight:
                                  x.cur ? FontWeight.w800 : FontWeight.w500,
                              color: x.cur ? p.text : p.mut)),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                      color: Sem.inc, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(t('type_income'),
                  style: TextStyle(color: p.mut, fontSize: Fs.small)),
              const SizedBox(width: 14),
              Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                      color: Sem.exp, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text(t('type_expense'),
                  style: TextStyle(color: p.mut, fontSize: Fs.small)),
            ],
          ),
          if (ch != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(t('rep_vs_prev'),
                    style: TextStyle(color: p.mut, fontSize: Fs.sub)),
                Text(d2a('${ch > 0 ? '↑' : (ch < 0 ? '↓' : '')} ${ch.abs()}%'),
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: ch > 0 ? expText(p) : incText(p))),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ---------- تحليل الأداء (182): الشهر مقارنة بعادة المستخدم ----------

  /// كروت «الشهر عامل إزاي»: بتوصّف سلوك الشهر مش مجرد إجماليات.
  List<Widget> _perfCards(AppData d, DateTime now, String cur) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final s = d.settings;
    final out = <Widget>[];
    final cur0 = reportRange('m', 0, s.startDay, now, s.lang);
    final elapsed =
        now.difference(DateTime(cur0.s.year, cur0.s.month, cur0.s.day)).inDays +
            1;

    num expBetween(String si, String ei) {
      num v = 0;
      for (final x in d.tx) {
        if (x.type != 'expense') continue;
        if (x.date.compareTo(si) < 0 || x.date.compareTo(ei) > 0) continue;
        final b = baseOrNull(x);
        if (b != null) v += b;
      }
      return v;
    }

    // أ) أخف/أتقل من العادة: مصاريف نفس المدة المنقضية من آخر ٣ شهور
    if (elapsed >= 3) {
      final curExp = expBetween(cur0.si, cur0.ei);
      var prevSum = 0.0;
      var prevN = 0;
      for (var k = 1; k <= 3; k++) {
        final pr = reportRange('m', -k, s.startDay, now, s.lang);
        var e = pr.s.add(Duration(days: elapsed - 1));
        if (e.isAfter(pr.e)) e = pr.e;
        final v = expBetween(pr.si, isoDay(e));
        if (v > 0) {
          prevSum += v;
          prevN++;
        }
      }
      if (curExp > 0 && prevN > 0 && prevSum > 0) {
        final avg = prevSum / prevN;
        final ratio = curExp / avg;
        if (ratio <= 0.85 || ratio >= 1.15) {
          final light = ratio <= 0.85;
          final pct = ((ratio - 1) * 100).abs().round();
          out.add(_perfRow(
            icon: light
                ? CupertinoIcons.arrow_down_right
                : CupertinoIcons.arrow_up_right,
            color: light ? Sys.incomeLight : Sys.warningLight,
            title: t(light ? 'rp_lighter' : 'rp_heavier'),
            line: t(light ? 'rp_line_below' : 'rp_line_above')
                .replaceFirst('{amt}', fmtNum(curExp))
                .replaceFirst('{cur}', cur)
                .replaceFirst('{pct}', pctNum(pct)),
          ));
        }
      }
    }

    // ب) فواتير ناقصة: كان بيسجلها في الشهرين اللي فاتوا والشهر ده لسه
    if (elapsed >= 5) {
      final hasNow = inRange(d.tx, cur0)
          .any((x) => x.type == 'expense' && x.cat == kCatBills);
      if (!hasNow) {
        var prevHad = 0;
        for (var k = 1; k <= 2; k++) {
          final pr = reportRange('m', -k, s.startDay, now, s.lang);
          if (inRange(d.tx, pr)
              .any((x) => x.type == 'expense' && x.cat == kCatBills)) {
            prevHad++;
          }
        }
        if (prevHad == 2) {
          out.add(_perfRow(
            icon: CupertinoIcons.bell_fill,
            color: Sys.tealLight,
            title: t('rp_no_bills_t'),
            line: t('rp_no_bills_l'),
          ));
        }
      }
    }
    return out;
  }

  /// صف كارت الأداء: أيقونة ملوّنة + عنوان + سطر توضيحي (نفس ستايل كروت الملف).
  Widget _perfRow(
      {required IconData icon,
      required Color color,
      required String title,
      required String line}) {
    final p = AppScope.of(context).pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: Sp.x12),
      child: _Card(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(Rd.m)),
              child: Icon(icon, size: 22, color: const Color(0xFFFFFFFF)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: Fs.bodyL,
                          fontWeight: FontWeight.w700,
                          color: p.text)),
                  const SizedBox(height: 3),
                  Text(line,
                      style:
                          TextStyle(fontSize: Fs.p12_5, height: 1.4, color: p.mut)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- ملخص وتحليل ----------
  Widget _insBody(AppScope a, List<Tx> L, String cur) {
    final t = a.tr.t;
    final p = a.pal;
    final cats = expenseByCat(L);
    if (cats.isEmpty) {
      return _Card(
        child: Center(
            child: Text(t('rep_no_exp'), style: TextStyle(color: p.mut))),
      );
    }
    Widget line(String l, String v, {String? sub}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Expanded(
                child: Text.rich(TextSpan(children: [
                  TextSpan(
                      text: l,
                      style: TextStyle(
                          color: p.text, fontWeight: FontWeight.w600)),
                  if (sub != null)
                    TextSpan(
                        text: ' · $sub',
                        style: TextStyle(color: p.mut, fontSize: Fs.small)),
                ])),
              ),
              Text('$v $cur'.trim(),
                  style: TextStyle(fontWeight: FontWeight.w800, color: p.text)),
            ],
          ),
        );
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('rep_sum_exp'),
              style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 6),
          for (final e in cats.take(3))
            line(catLabel(e.key), fmtNum(e.value.round())),
          const SizedBox(height: 10),
          Text(t('rep_most'),
              style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 6),
          for (final it in topItems(L))
            line(it.name, fmtNum(it.v.round()),
                sub: t('rep_times').replaceFirst('{n}', fmtNum(it.n))),
        ],
      ),
    );
  }
}

class _BarsChart extends StatefulWidget {
  final List<Bar> bars;
  const _BarsChart({required this.bars});

  @override
  State<_BarsChart> createState() => _BarsChartState();
}

/// (251) الأعمدة بتبدأ من الصفر كل مرة الشهر يتغيّر: أول فريم بتنزل لقاعدتها،
/// وبعدين كل عمود بيطلع لطوله الحقيقي في ٤٥٠ مللي، واحد ورا التاني بفرق ٤٠
/// مللي. إيقاف الحركة = الأعمدة كاملة على طول.
class _BarsChartState extends State<_BarsChart>
    with SingleTickerProviderStateMixin {
  static const int _grow = 450, _gap = 40;
  late final AnimationController _c = AnimationController(vsync: this)
    ..duration = _dur(widget.bars.length);
  late String _sig = _signature(widget.bars);

  Duration _dur(int n) =>
      Duration(milliseconds: _grow + _gap * (n > 1 ? n - 1 : 0));

  static String _signature(List<Bar> b) =>
      b.map((x) => '${x.lab}:${x.v}').join('|');

  @override
  void initState() {
    super.initState();
    if (!noAnim) _c.forward();
  }

  @override
  void didUpdateWidget(covariant _BarsChart old) {
    super.didUpdateWidget(old);
    final s = _signature(widget.bars);
    if (s != _sig) {
      _sig = s;
      _c.duration = _dur(widget.bars.length);
      if (noAnim) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// نسبة ظهور العمود i دلوقتي (٠ = على القاعدة، ١ = طوله الكامل)
  double _at(int i) {
    if (noAnim) return 1;
    final total = _dur(widget.bars.length).inMilliseconds;
    final ms = _c.value * total - i * _gap;
    final f = (ms / _grow).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(f);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final bars = widget.bars;
    final mx = bars.fold<num>(1, (m, b) => math.max(m, b.v));
    final top = niceTop(mx);
    final ticks = [top, top * 2 / 3, top / 3, 0];
    final n = bars.length;
    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Padding(
              padding: const EdgeInsets.only(bottom: Sp.x18),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final v in ticks)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(fmtNum(v.round()),
                          style: TextStyle(fontSize: Fs.p10, color: p.mut)),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: _c,
              builder: (ctx, _) => Row(
                children: [
                  for (var i = 0; i < n; i++)
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: bars[i].v > 0
                                    ? math.max(
                                            0.02,
                                            (bars[i].v / top)
                                                .clamp(0.0, 1.0)
                                                .toDouble()) *
                                        _at(i)
                                    : 0.0,
                                child: Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 1),
                                  decoration: BoxDecoration(
                                    color: a.acc[0],
                                    borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(4)),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 18,
                            child: Center(
                              child: Text(
                                (n <= 12 ||
                                        i == 0 ||
                                        (i + 1) % 5 == 0 ||
                                        i == n - 1)
                                    ? bars[i].lab
                                    : '',
                                style: TextStyle(fontSize: Fs.p9, color: p.mut),
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// (253) الدونات: بيرسم أقواسه في ٧٠٠ مللي بعد ما الشهر يستقر، ولو دوست على
/// قوس بيكبر شوية ويلف لحد ما يبقى فوق، وقيمته تظهر في النص.
class _DonutTap extends StatefulWidget {
  final List<(Color, double)> parts;
  final List<num> values;
  final List<String> labels;
  final num total;
  final String cur;
  final TextStyle valueStyle, curStyle;
  const _DonutTap({
    required this.parts,
    required this.values,
    required this.labels,
    required this.total,
    required this.cur,
    required this.valueStyle,
    required this.curStyle,
  });

  @override
  State<_DonutTap> createState() => _DonutTapState();
}

class _DonutTapState extends State<_DonutTap> with TickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
      vsync: this, duration: Duration(milliseconds: noAnim ? 0 : 700));
  late final AnimationController _sel = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: noAnim ? 0 : 300),
      value: 1);
  int? _i;
  double _rotFrom = 0;

  @override
  void initState() {
    super.initState();
    if (noAnim) {
      _draw.value = 1;
    } else {
      // الأقواس بتبدأ ترسم بعد ما الشهر يستقر في مكانه
      Future<void>.delayed(const Duration(milliseconds: 260), () {
        if (mounted) _draw.forward();
      });
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    _sel.dispose();
    super.dispose();
  }

  double _target() {
    final i = _i;
    if (i == null) return 0;
    var acc = 0.0;
    for (var k = 0; k < i && k < widget.parts.length; k++) {
      acc += widget.parts[k].$2;
    }
    return -acc * 2 * math.pi;
  }

  double get _rot {
    final st = Curves.easeOutCubic.transform(_sel.value);
    return _rotFrom + (_target() - _rotFrom) * st;
  }

  void _pick(int? i) {
    _rotFrom = _rot;
    setState(() => _i = i);
    if (noAnim) {
      _sel.value = 1;
    } else {
      _sel.forward(from: 0);
    }
  }

  void _hit(Offset p, Size s) {
    final v = p - Offset(s.width / 2, s.height / 2);
    if (v.distance < s.shortestSide * .21) {
      if (_i != null) _pick(null); // دوسة في النص بترجّع الإجمالي
      return;
    }
    var a = math.atan2(v.dy, v.dx) + math.pi / 2 - _rot;
    a = a % (2 * math.pi);
    if (a < 0) a += 2 * math.pi;
    var acc = 0.0;
    for (var k = 0; k < widget.parts.length; k++) {
      final sweep = widget.parts[k].$2 * 2 * math.pi;
      if (a >= acc && a < acc + sweep) {
        _pick(_i == k ? null : k);
        return;
      }
      acc += sweep;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sel = _i;
    final v =
        (sel != null && sel < widget.values.length) ? widget.values[sel] : null;
    final lab =
        (sel != null && sel < widget.labels.length) ? widget.labels[sel] : null;
    return LayoutBuilder(
      builder: (ctx, cons) {
        final size = cons.biggest;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _hit(d.localPosition, size),
          child: AnimatedBuilder(
            animation: Listenable.merge([_draw, _sel]),
            builder: (_, __) => CustomPaint(
              painter: _DonutPainter(
                widget.parts,
                Curves.easeOutCubic.transform(_draw.value),
                sel,
                Curves.easeOutCubic.transform(_sel.value),
                _rot,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (v == null)
                      CountUp(
                          value: widget.total.toDouble(),
                          fmt: (x) => fmtNum(x.round()),
                          style: widget.valueStyle)
                    else
                      Text(fmtNum(v.round()), style: widget.valueStyle),
                    if (lab != null)
                      Text(lab,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: widget.curStyle),
                    Text(widget.cur, style: widget.curStyle),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<(Color, double)> parts;
  final double t; // 0 = لسه بيبدأ … 1 = مكتمل
  final int? sel;
  final double selT;
  final double rot;
  const _DonutPainter(this.parts, this.t, this.sel, this.selT, this.rot);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 24.0;
    var start = -math.pi / 2 + rot;
    for (var i = 0; i < parts.length; i++) {
      final (c, f) = parts[i];
      final sweep = f * math.pi * 2 * t.clamp(0.0, 1.0);
      if (sweep <= 0) continue;
      final on = i == sel;
      final grow = on ? 3.0 * selT : 0.0;
      final rect = (Offset.zero & size).deflate(stroke / 2 - grow);
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + (on ? 2.0 * selT : 0),
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.parts != parts ||
      old.t != t ||
      old.sel != sel ||
      old.selT != selT ||
      old.rot != rot;
}

class _LinePainter extends CustomPainter {
  final List<double> vals;
  final Color line, grid;
  const _LinePainter(this.vals, this.line, this.grid);

  @override
  void paint(Canvas canvas, Size size) {
    if (vals.length < 2) return;
    const pad = 10.0;
    final w = size.width, h = size.height;
    final mx = vals.fold<double>(1, math.max);
    final mn = vals.fold<double>(0, math.min);
    final span = (mx - mn) == 0 ? 1.0 : (mx - mn);
    double x(int i) => pad + i * (w - 2 * pad) / (vals.length - 1);
    double y(double v) => h - pad - ((v - mn) / span) * (h - 2 * pad);

    canvas.drawLine(
        Offset(pad, y(0)),
        Offset(w - pad, y(0)),
        Paint()
          ..color = grid
          ..strokeWidth = 1);

    final path = Path()..moveTo(x(0), y(vals[0]));
    for (var i = 1; i < vals.length; i++) {
      path.lineTo(x(i), y(vals[i]));
    }
    final fill = Path.from(path)
      ..lineTo(x(vals.length - 1), h - pad)
      ..lineTo(x(0), h - pad)
      ..close();
    canvas.drawPath(fill, Paint()..color = line.withValues(alpha: .15));
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < vals.length; i++) {
      canvas.drawCircle(Offset(x(i), y(vals[i])), 3.5, Paint()..color = line);
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter old) =>
      old.vals != vals || old.line != line;
}

/// كارت iOS: أبيض مستدير بدون زجاج (بيتابع الوضع الفاتح/الداكن)
class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: Sp.x14),
      padding: const EdgeInsets.all(Sp.x14),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: .08) : Colors.white,
        borderRadius: BorderRadius.circular(Rd.l),
        // (402) مفيش حد حوالين الكارت — الشعرة بين الصفوف بس.
      ),
      child: child,
    );
  }
}

/// (329) دونات بحلقتين: حلقة خارجية بالأجزاء وحلقة داخلية رفيعة بمساحة فاضية.
class _RingPainter extends CustomPainter {
  final List<(Color, double)> parts;
  final double total;
  const _RingPainter(this.parts, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 0.06; // فاصل صغير بين الأجزاء زي الماكيت
    final c = size.center(Offset.zero);
    final outerR = size.width / 2 - 7;
    final outer = Rect.fromCircle(center: c, radius: outerR);
    // (335) الحلقة الداخلية رجعت زي الصورة: نفس تقسيم البنود بحجم صغير
    // جوّه الفتحة، فاللي فيها هو نفس البيانات مش زينة فاضية.
    if (total <= 0) return;
    var a0 = -math.pi / 2;
    for (final (col, v) in parts) {
      final sweep = (v / total) * math.pi * 2;
      if (sweep <= 0) continue;
      final s = math.max(0.0, sweep - gap);
      canvas.drawArc(
          outer,
          a0 + gap / 2,
          s,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 13
            ..color = col);
      a0 += sweep;
    }
    final inner = Rect.fromCircle(center: c, radius: 11);
    var b0 = -math.pi / 2;
    for (final (col, v) in parts) {
      final sweep = (v / total) * math.pi * 2;
      if (sweep <= 0) continue;
      canvas.drawArc(
          inner,
          b0 + gap / 2,
          math.max(0.0, sweep - gap),
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 4
            ..color = col);
      b0 += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.total != total || old.parts != parts;
}

/// (329) مصغّر لأعمدة المصروفات جوه صف «المصروفات خلال الأيام».
class _MiniBars extends StatelessWidget {
  final List<double> bars;
  final double max;
  const _MiniBars({required this.bars, required this.max});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final acc = AppScope.of(context).acc[0];
    final v = bars;
    if (max <= 0) return const SizedBox(width: 54);
    return SizedBox(
      width: 54,
      height: 26,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < v.length; i++)
            Container(
              width: 4,
              height: v[i] > 0 ? math.max(3, 25 * (v[i] / max)) : 0,
              decoration: BoxDecoration(
                color: v[i] == max ? acc : p.mut.withValues(alpha: .35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}

/// Reports uses the compact, inset control from its reference, not the shared
/// settings control. The text scales down only if a localized label cannot fit.
class _ReportSegments extends StatelessWidget {
  final String mode;
  final ValueChanged<String> onChanged;
  const _ReportSegments({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final dark = p.brightness == Brightness.dark;
    const modes = ['m', 'q', 'y', 'c'];
    final selected = modes.indexOf(mode);
    // (377) المسار المرسوم ٣٢ ومساحة الدوس ٤٤، زي الـsegmented بتاع iOS.
    return SizedBox(
      height: 44,
      child: LayoutBuilder(builder: (context, box) {
        const pad = 2.0;
        final w = (box.maxWidth - pad * 2) / modes.length;
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 6,
              height: 32,
              child: Container(
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF27272B) : const Color(0xFFE3E4E7),
                  borderRadius: BorderRadius.circular(Rd.xs),
                ),
              ),
            ),
            for (var i = 1; i < modes.length; i++)
              PositionedDirectional(
                  start: pad + w * i,
                  top: 12,
                  bottom: 12,
                  child: ColoredBox(
                      color: dark
                          ? const Color(0xFF4A4A4F)
                          : const Color(0xFFC2C3C9),
                      child: const SizedBox(width: .5))),
            AnimatedPositionedDirectional(
              duration:
                  noAnim ? Duration.zero : const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              start: pad + selected * w + 1,
              width: w - 2,
              top: 9,
              height: 26,
              child: DecoratedBox(
                  decoration: BoxDecoration(
                color: dark ? const Color(0xFF505055) : Colors.white,
                borderRadius: BorderRadius.circular(Rd.xs),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x1F000000),
                      blurRadius: 3,
                      offset: Offset(0, 1))
                ],
              )),
            ),
            Row(children: [
              for (var i = 0; i < modes.length; i++)
                Expanded(
                    child: Semantics(
                  button: true,
                  selected: i == selected,
                  child: PressDim(
                    key: ValueKey('report-period-${modes[i]}'),
                    onTap: () => onChanged(modes[i]),
                    child: SizedBox(
                      height: 50,
                      child: Center(
                          child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Sp.x4),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(a.tr.t('rep_${modes[i]}'),
                                maxLines: 1,
                                style: TextStyle(
                                    color: p.text,
                                    fontSize: Fs.small,
                                    height: 1,
                                    fontWeight: i == selected
                                        ? FontWeight.w700
                                        : FontWeight.w600))),
                      )),
                    ),
                  ),
                )),
            ]),
          ],
        );
      }),
    );
  }
}

/// (356) نتيجة شيت التاريخ: شهر/سنة، أو فترة مخصصة.
class ReportPick {
  final DateTime? month;
  final DateTimeRange? range;

  /// (452) «كل الوقت»: مفيش شهر ومفيش فترة.
  final bool all;
  const ReportPick.month(this.month)
      : range = null,
        all = false;
  const ReportPick.range(this.range)
      : month = null,
        all = false;
  const ReportPick.all()
      : month = null,
        range = null,
        all = true;
}

/// (356) شيت واحد للتاريخ في التقارير: عجلة شهر/سنة زي آبل، أو فترة مخصصة
/// بعجلة تاريخ تحت كل طرف (نفس عجلة السجل)، مع «إلغاء/تطبيق» في الآخر.
class ReportRangeSheet extends StatefulWidget {
  final DateTimeRange initial;
  final DateTime initialMonth;

  /// (452) صف «كل الوقت» فوق الاختيارين. التقارير مش بتطلبه، السجل بيطلبه.
  final bool showAll;
  const ReportRangeSheet(
      {super.key,
      required this.initial,
      required this.initialMonth,
      this.showAll = false});

  @override
  State<ReportRangeSheet> createState() => _ReportRangeSheetState();
}

class _ReportRangeSheetState extends State<ReportRangeSheet> {
  late DateTime _start = widget.initial.start;
  late DateTime _end = widget.initial.end;
  late DateTime _month =
      DateTime(widget.initialMonth.year, widget.initialMonth.month);
  bool _monthMode = true;

  void _apply() => Navigator.pop(
      context,
      _monthMode
          ? ReportPick.month(_month)
          : ReportPick.range(DateTimeRange(start: _start, end: _end)));

  /// (493) قايمة الشهور: بدون أي تلاشي، صف ٤٤، والمختار عليه شريط رمادي
  /// مدوّر radius ١٠ وعلى شماله عدد عمليات الشهر.
  Widget _monthList(AppScope a, String Function(String) t) {
    final p = a.pal;
    final now = DateTime.now();
    final rows = <DateTime>[
      for (var i = 0; i < 24; i++) DateTime(now.year, now.month - i),
    ];
    return Consumer(builder: (c, ref, _) {
      final d = ref.watch(appProvider);
      int countOf(DateTime m) => d.tx
          .where((x) =>
              x.date.startsWith('${m.year.toString().padLeft(4, '0')}-'
                  '${m.month.toString().padLeft(2, '0')}'))
          .length;
      return SizedBox(
        height: 44.0 * 6 + 8,
        child: ListView.builder(
          key: const ValueKey('report-month-list'),
          padding: EdgeInsets.zero,
          itemCount: rows.length,
          itemBuilder: (c, i) {
            final m = rows[i];
            final on = m.year == _month.year && m.month == _month.month;
            final n = countOf(m);
            return PressDim(
              key: ValueKey('report-month-${m.year}-${m.month}'),
              onTap: () => setState(() => _month = m),
              child: Container(
                height: 50,
                margin: const EdgeInsets.only(bottom: Sp.x4),
                padding: const EdgeInsets.symmetric(horizontal: Sp.x12),
                decoration: BoxDecoration(
                  color: on ? const Color(0x1F767680) : Colors.transparent,
                  borderRadius: BorderRadius.circular(Rd.s),
                ),
                child: Row(children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(monthYearIn(m.month, m.year, a.tr.lang),
                          style: TextStyle(
                              fontSize: Fs.body,
                              fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                              color: p.text)),
                    ),
                  ),
                  if (on && n > 0)
                    Text('${fmtNum(n)} ${t('ops')}',
                        style: TextStyle(fontSize: Fs.small, color: p.mut)),
                ]),
              ),
            );
          },
        ),
      );
    });
  }

  /// (493) الفترة المخصصة: تقويم شهر كامل، المدى شريط متصل بارتفاع ٣٤
  /// والطرفين دواير مليانة بالأكسنت.
  Widget _calendar(AppScope a, String Function(String) t) {
    final p = a.pal;
    final lang = a.tr.lang;
    final acc = a.acc[0];
    final first = DateTime(_month.year, _month.month, 1);
    final daysIn = DateTime(_month.year, _month.month + 1, 0).day;
    // أسبوع بيبدأ بالسبت: ترتيب wdNames بيبدأ بالاثنين.
    final wd = wdNames(lang, short: true);
    const order = [5, 6, 0, 1, 2, 3, 4];
    final lead = (first.weekday - 1 + 7 - 5) % 7;
    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox.expand(),
    ];
    DateTime d0(int d) => DateTime(_month.year, _month.month, d);
    for (var d = 1; d <= daysIn; d++) {
      final day = d0(d);
      final inRange = !day.isBefore(_start) && !day.isAfter(_end);
      final edge = _sameDay(day, _start) || _sameDay(day, _end);
      cells.add(GestureDetector(
        key: ValueKey('report-day-$d'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() {
          if (_start != _end || _sameDay(day, _start)) {
            _start = day;
            _end = day;
          } else if (day.isBefore(_start)) {
            _start = day;
          } else {
            _end = day;
          }
        }),
        child: LayoutBuilder(builder: (c, box) {
          final isStart = _sameDay(day, _start);
          final isEnd = _sameDay(day, _end);
          // (494) الشريط بيقف عند حرف الدايرة: نص الخانة من ناحية المدى بس،
          // فمفيش شريط بيعدّي برّه دايرة البداية أو النهاية.
          final l = isEnd ? box.maxWidth / 2 : 0.0;
          final r = isStart ? box.maxWidth / 2 : 0.0;
          return Stack(alignment: Alignment.center, children: [
          if (inRange && !(isStart && isEnd))
            Positioned(
              left: l,
              right: r,
              top: 3,
              bottom: 3,
              child: ColoredBox(color: acc.withValues(alpha: .14)),
            ),
          if (edge)
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: acc, shape: BoxShape.circle),
            ),
          Text('$d',
              style: TextStyle(
                  fontSize: Fs.body,
                  fontWeight: edge ? FontWeight.w600 : FontWeight.w400,
                  color: edge ? Colors.white : p.text)),
          ]);
        }),
      ));
    }
    final rows = ((cells.length + 6) ~/ 7);
    return Column(children: [
      Row(children: [
        GestureDetector(
          key: const ValueKey('report-cal-prev'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() =>
              _month = DateTime(_month.year, _month.month - 1)),
          child: Icon(chevIconOf(context, start: true), size: 20, color: acc),
        ),
        const Spacer(),
        Text(monthYearIn(_month.month, _month.year, lang),
            style: TextStyle(
                fontSize: Fs.title,
                fontWeight: FontWeight.w600,
                color: p.text)),
        const Spacer(),
        GestureDetector(
          key: const ValueKey('report-cal-next'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() =>
              _month = DateTime(_month.year, _month.month + 1)),
          child: Icon(chevIconOf(context, start: false), size: 20, color: acc),
        ),
      ]),
      const SizedBox(height: Sp.x8),
      Row(children: [
        for (final i in order)
          Expanded(
            child: Center(
              child: Text(wd[i],
                  style: TextStyle(fontSize: Fs.cap, color: p.mut)),
            ),
          ),
      ]),
      const SizedBox(height: Sp.x4),
      for (var r = 0; r < rows; r++)
        SizedBox(
          height: 40,
          child: Row(children: [
            for (var c = 0; c < 7; c++)
              Expanded(
                child: r * 7 + c < cells.length
                    ? cells[r * 7 + c]
                    : const SizedBox(),
              ),
          ]),
        ),
      const SizedBox(height: Sp.x6),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Text(
            '${t('from')} ${longDateIn(_start, lang)} ${t('to')} ${longDateIn(_end, lang)}',
            style: TextStyle(fontSize: Fs.small, color: p.mut)),
      ),
    ]);
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // (356) نفس ترويسة شيت فلتر السجل: «إلغاء» و«تمام» في الترويسة،
        // «تمام» بلون التمييز — مش أزرار Material بنفسجية تحت.
        SizedBox(
          height: 50,
          child: Stack(alignment: Alignment.center, children: [
            Text(t('log_date'),
                style: TextStyle(
                    color: p.text,
                    fontSize: Fs.title,
                    fontWeight: FontWeight.w800)),
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              child: GestureDetector(
                key: const ValueKey('report-range-cancel'),
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.pop(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
                  child: Center(
                    child: Text(t('cancel'),
                        style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                  ),
                ),
              ),
            ),
            PositionedDirectional(
              end: 0,
              top: 0,
              bottom: 0,
              child: GestureDetector(
                key: const ValueKey('report-range-apply'),
                behavior: HitTestBehavior.opaque,
                onTap: _apply,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
                  child: Center(
                    child: Text(t('ok'),
                        style: TextStyle(
                            fontSize: Fs.bodyL,
                            fontWeight: FontWeight.w700,
                            color: accentTextOn(p, a.acc[0]))),
                  ),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 6),
        if (widget.showAll)
          GestureDetector(
            key: const ValueKey('report-all-time'),
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.pop(context, const ReportPick.all()),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: Sp.x16, vertical: Sp.x12),
              child: Row(children: [
                Text(t('log_all_time'),
                    style: TextStyle(
                        fontSize: Fs.body,
                        fontWeight: FontWeight.w600,
                        color: p.text)),
                const Spacer(),
                Icon(chevIconOf(context, start: false), size: 16, color: p.mut),
              ]),
            ),
          ),
        // (493) السجمنت بشكل آبل: مسار رمادي ١٢٪، ارتفاع ٣٢، radius ٨،
        // والمختار كتلة بيضا بظل خفيف.
        IosSeg<bool>(
          keyPrefix: 'report-seg',
          value: _monthMode,
          onChanged: (v) => setState(() {
            _monthMode = v;
          }),
          items: [(true, t('log_p_month')), (false, t('rep_custom_title'))],
        ),
        const SizedBox(height: Sp.x8),
        if (_monthMode) _monthList(a, t) else _calendar(a, t),
      ],
    );
  }
}

Widget _proposalCard(BuildContext c, AppScope a, Pal p,
        {required IconData icon,
        required String title,
        required String sub,
        bool tap = true}) =>
    Container(
      margin: const EdgeInsets.only(bottom: Sp.x12),
      padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x12, Sp.x12, Sp.x12),
      decoration: BoxDecoration(
        color: p.panel,
        borderRadius: BorderRadius.circular(Rd.l),
        // (402) مربّع مستقل على الرئيسية، فبيرتفع بتوكن الظل الواحد.
        // (الكروت المجمّعة جوه القوايم لأ — الفاصل هو اللي بيفصلها.)
        boxShadow: cardShadowOf(p),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: a.acc[0].withValues(alpha: .14),
              borderRadius: BorderRadius.circular(Rd.s),
            ),
            child: Icon(icon, size: 17, color: a.acc[0]),
          ),
          const SizedBox(width: Sp.x10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: Fs.body,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: p.text)),
                const SizedBox(height: 2),
                Text(sub,
                    maxLines: 2,
                    style: TextStyle(
                        fontSize: Fs.sub, height: 1.3, color: p.mut)),
              ],
            ),
          ),
          if (tap) ...[
            const SizedBox(width: Sp.x6),
            chev(c, size: 14),
          ],
        ],
      ),
    );

/// (383) شرائح المحافظ بقت بيانات حقيقية بدل أرقام الموك: كل محفظة واسمها
/// ورصيدها من walletBalance. لو مفيش محافظ الشرايط مش بتترسم خالص.
