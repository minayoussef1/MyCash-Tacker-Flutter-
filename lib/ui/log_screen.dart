import 'dart:async';

import 'dart:ui' show ImageFilter;
import '../core/logic/finance.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/memo.dart';
import '../core/util/format.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'kit.dart';
import 'stack_group.dart';
import 'stack_menu.dart';
import 'widgets.dart';
import 'plan_screen.dart';
import '../core/i18n/names.dart';
import '../core/theme/display_prefs.dart';
import 'tx_actions.dart';

/// (252) نص الصف مع تظليل كلمة البحث لو فيه بحث شغال
Widget _hlText(String s, String q, TextStyle st, Color hl, {int? maxLines}) {
  if (q.isEmpty) {
    return Text(s,
        style: st,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis);
  }
  final ls = s.toLowerCase();
  final lq = q.toLowerCase();
  final spans = <TextSpan>[];
  var i = 0;
  while (true) {
    final k = ls.indexOf(lq, i);
    if (k < 0) {
      spans.add(TextSpan(text: s.substring(i)));
      break;
    }
    if (k > i) spans.add(TextSpan(text: s.substring(i, k)));
    spans.add(TextSpan(
        text: s.substring(k, k + q.length),
        style: TextStyle(backgroundColor: hl.withValues(alpha: .22))));
    i = k + q.length;
  }
  return Text.rich(TextSpan(style: st, children: spans),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis);
}

/// سجل المعاملات على طريقة iOS: عنوان كبير، بحث، شريط أسبوع بالنقط، فلتر متقدم،
/// ومجموعات باليوم. سحب = تعديل/حذف، ضغطة مطوّلة = قائمة أكشنز (166).
/// (289) نتيجة فلترة اليوميات: القايمة المرتّبة، التجميع باليوم، وصافي كل يوم.
class _LogView {
  final List<Tx> list;
  final Map<String, List<Tx>> days;
  final Map<String, num> net;
  const _LogView(this.list, this.days, this.net);
}

final _logView = Memo<_LogView>();

class LogScreen extends ConsumerStatefulWidget {
  const LogScreen({super.key});

  @override
  ConsumerState<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends ConsumerState<LogScreen> {
  String _q = '';

  /// (252) البحث بقى زرار صغير في الهيدر بيفرد الحقل — و«إلغاء» بيقفله.
  bool _searchOn = false;
  final TextEditingController _qc = TextEditingController();
  final FocusNode _qfn = FocusNode();

  /// (289) البحث بيستنى 200ms بعد آخر حرف بدل ما يعيد الفلترة والفرز
  /// والتجميع مع كل ضغطة.
  Timer? _qT;

  void _openSearch() {
    setState(() => _searchOn = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _qfn.requestFocus();
    });
  }

  void _closeSearch() {
    _qT?.cancel();
    _qfn.unfocus();
    _qc.clear();
    setState(() {
      _searchOn = false;
      _q = '';
    });
  }

  @override
  void dispose() {
    _qT?.cancel();
    _qc.dispose();
    _qfn.dispose();
    _calCtl.dispose();
    super.dispose();
  }
  String _f = 'all';

  // الفلتر المتقدم
  String _w = '';
  String _cat = '';
  // (269) فلتر التاجر والوسم
  String _payee = '';
  String _tag = '';
  String _period = 'all';
  String _min = '';
  String _max = '';

  // (255) فلتر اليوم + حبة الشهر (شريط الأسبوع اتشال)
  String _day = '';
  int _mk = 0; // فرق الشهور المعروض في الشبكة عن الشهر الحالي
  bool _calOpen = false;
  final PageController _calCtl = PageController(initialPage: _kCalPage0);


  int _filters() {
    var n = 0;
    if (_w.isNotEmpty) n++;
    if (_cat.isNotEmpty) n++;
    if (_payee.isNotEmpty) n++;
    if (_tag.isNotEmpty) n++;
    if (_period != 'all') n++;
    if (_min.isNotEmpty) n++;
    if (_max.isNotEmpty) n++;
    return n;
  }

  /// حدود الفترة المختارة، فاضية = من غير حد
  (String, String) _bounds(DateTime now) {
    switch (_period) {
      case 'month':
        return (
          isoDay(DateTime(now.year, now.month, 1)),
          isoDay(DateTime(now.year, now.month + 1, 0)),
        );
      case 'last':
        return (
          isoDay(DateTime(now.year, now.month - 1, 1)),
          isoDay(DateTime(now.year, now.month, 0)),
        );
      case 'week':
        final e = DateTime(now.year, now.month, now.day);
        return (isoDay(e.subtract(const Duration(days: 6))), isoDay(e));
      default:
        return ('', '');
    }
  }

  bool _match(Tx x, DateTime now) {
    if (_f == 'expense' && x.type != 'expense') return false;
    if (_f == 'income' && x.type != 'income') return false;
    if (_f == 'other' && (x.type == 'expense' || x.type == 'income')) return false;
    if (_w.isNotEmpty && x.w != _w && x.w2 != _w) return false;
    if (_cat.isNotEmpty && x.cat != _cat) return false;
    // (269) التاجر والوسم بقوا جزء من الفلتر
    if (_payee.isNotEmpty && x.payee != _payee) return false;
    if (_tag.isNotEmpty && !x.tags.contains(_tag)) return false;
    if (_day.isNotEmpty && x.date != _day) return false;
    final b = _bounds(now);
    if (b.$1.isNotEmpty && x.date.compareTo(b.$1) < 0) return false;
    if (b.$2.isNotEmpty && x.date.compareTo(b.$2) > 0) return false;
    final mn = double.tryParse(_min);
    if (mn != null && x.amt < mn) return false;
    final mx = double.tryParse(_max);
    if (mx != null && x.amt > mx) return false;
    if (_q.isEmpty) return true;
    final q = _q.toLowerCase();
    // (269) البحث بقى بيلاقي التاجر والوسوم كمان
    return x.cat.toLowerCase().contains(q) ||
        x.note.toLowerCase().contains(q) ||
        x.payee.toLowerCase().contains(q) ||
        x.tags.any((g) => g.toLowerCase().contains(q)) ||
        '${x.amt}'.contains(q);
  }

  Future<void> _openFilter(AppData d) async {
    final cats = <String>{for (final x in d.tx) if (x.cat.isNotEmpty) x.cat}.toList()..sort();
    // (269) التجار والوسوم اللي اتكتبت فعلًا، عشان الفلتر ما يعرضش حاجة فاضية
    final payees = <String>{for (final x in d.tx) if (x.payee.isNotEmpty) x.payee}.toList()
      ..sort();
    final tags = <String>{for (final x in d.tx) ...x.tags}.toList()..sort();
    sheetDepth.value++;
    final r = await showModalBottomSheet<(String, String, String, String, String, String, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          // (226) شيت الفلتر كان لسه Container مصمت — بقى نفس سطح الشيت الزجاجي.
          child: GlassSheetSurface(
            child: _FilterSheet(
              wallets: d.wallets,
              cats: cats,
              payees: payees,
              tags: tags,
              init: (_w, _cat, _period, _min, _max, _payee, _tag),
            ),
          ),
        );
      },
    ).whenComplete(() => sheetDepth.value--);
    if (r == null) return;
    setState(() {
      _w = r.$1;
      _cat = r.$2;
      _period = r.$3;
      _min = r.$4;
      _max = r.$5;
      _payee = r.$6;
      _tag = r.$7;
    });
  }

  /// سحب لتحت للتحديث (178): البيانات محلية ومباشرة، فالتحديث بيعيد رسم الصفحة.
  Future<void> _refresh() async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (mounted) setState(() {});
  }

  void _clearFilters() {
    setState(() {
      _w = '';
      _cat = '';
      _payee = '';
      _tag = '';
      _period = 'all';
      _min = '';
      _max = '';
    });
  }


  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final now = DateTime.now();

    // (289) الفلترة والفرز والتجميع بيتحسبوا مرة واحدة لكل (هوية الحركات +
    // كل فلتر + اليوم). البحث بقى بعد 200ms، فمش بيتحسب مع كل حرف.
    final view = _logView.of(
        (d.tx, _q, _w, _cat, _payee, _tag, _period, _min, _max, isoDay(now)),
        () {
      final list = d.tx.where((x) => _match(x, now)).toList()
        ..sort((x, y) {
          final c = y.date.compareTo(x.date);
          return c != 0 ? c : y.t.compareTo(x.t);
        });
      // تجميع باليوم: كل يوم وصافيه ومعاملاته
      final days = <String, List<Tx>>{};
      final net = <String, num>{};
      for (final x in list) {
        (days[x.date] ??= []).add(x);
        // (283) الصافي بالعملة الأساسية، والأجنبية اللي مالهاش سعر بتتساب برة.
        if (x.cur.isNotEmpty && x.amtBase == null) continue;
        net[x.date] = (net[x.date] ?? 0) + signOf(x.type) * x.base;
      }
      return _LogView(list, days, net);
    });
    final list = view.list;
    final days = view.days;
    final net = view.net;

    // الأيام اللي فيها عمليات (للنقط في شريط الأسبوع)
    final has = <String>{for (final x in d.tx) x.date};

    final today = isoDay(now);
    final yest = isoDay(now.subtract(const Duration(days: 1)));
    String dayLabel(String iso) =>
        iso == today ? t('today') : (iso == yest ? t('yesterday') : d2a(iso));

    final total = netOf(list);
    final nf = _filters();
    // (276) مفاتيح الأيام بالترتيب — القايمة الكسولة بتتبني من دي
    final dayKeys = days.keys.toList();

    return LargeTitlePage(
      title: t('nav_log'),
      underTitle: _monthPill(a, now),
      collapsedLeading: _monthPill(a, now, compact: true),
      trailing: [
        GestureDetector(
          onTap: () => openPlan(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: [
                Text('🧾', style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 4),
                Text(t('log_plan'),
                    style: TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w600, color: a.acc[0])),
              ],
            ),
          ),
        ),
      ],
      body: Column(
        children: [
          _calPanel(a, has, now),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _calOpen ? () => _closeCal(now) : null,
              child: Column(
                children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    // (252) البحث: زرار صغير في الهيدر، والضغط عليه بيفرد الحقل على
                    // عرض الهيدر في ٢٥٠ مللي و«إلغاء» بيظهر جنبه.
                    AnimatedSwitcher(
                      duration: Duration(milliseconds: noAnim ? 0 : 250),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SizeTransition(
                            sizeFactor: anim, axisAlignment: -1, child: child),
                      ),
                      child: _searchOn
                          ? Row(
                              key: const ValueKey('search-open'),
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: p.text.withValues(alpha: .07),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: TextField(
                                      controller: _qc,
                                      focusNode: _qfn,
                                      onChanged: (v) {
                                        _qT?.cancel();
                                        _qT = Timer(const Duration(milliseconds: 200), () {
                                          if (mounted) setState(() => _q = v.trim());
                                        });
                                      },
                                      style: TextStyle(color: p.text, fontSize: 16),
                                      decoration: InputDecoration(
                                        hintText: t('search'),
                                        hintStyle:
                                            TextStyle(color: p.mut, fontSize: 16),
                                        prefixIcon: Icon(CupertinoIcons.search,
                                            color: p.mut, size: 18),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(vertical: 10),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: _closeSearch,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 9),
                                    child: Text(t('cancel'),
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: a.acc[0])),
                                  ),
                                ),
                              ],
                            )
                          : Align(
                              key: const ValueKey('search-closed'),
                              alignment: AlignmentDirectional.centerEnd,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _openSearch,
                                child: Container(
                                  width: 44,
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: p.text.withValues(alpha: .07),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child:
                                      Icon(CupertinoIcons.search, color: p.mut, size: 19),
                                ),
                              ),
                            ),
                    ),
                    const SizedBox(height: 10),
                    Seg2<String>(
                      value: _f,
                      onChanged: (v) => setState(() => _f = v),
                      items: [
                        ('all', t('all')),
                        ('expense', t('type_expense')),
                        ('income', t('type_income')),
                        ('other', t('others')),
                      ],
                    ),
                  ],
                ),
              ),
              if (_day.isNotEmpty) _daySum(a, d),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 2),
                child: Row(
                  children: [
                    Text(
                        a.tr.isAr
                            ? arCount(list.length, 'عملية', 'عمليتين',
                                'عمليات', 'عملية')
                            : '${d2a(list.length)} ${list.length == 1 ? 'entry' : 'entries'}',
                        style: TextStyle(fontSize: 13, color: p.mut)),
                    const SizedBox(width: 10),
                    Text('${t('net')}: ${fmtNum(total)} $cur',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: total >= 0 ? incText(p) : expText(p))),
                    const Spacer(),
                    _filterChip(a, nf),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? EmptyState(
                        a: a,
                        icon: d.tx.isEmpty ? CupertinoIcons.tray : CupertinoIcons.search,
                        title: d.tx.isEmpty ? t('empty_log') : t('no_match'),
                        settle: d.tx.isEmpty)
                    : NotificationListener<ScrollNotification>(
                        onNotification: _onListScroll,
                        child: CustomScrollView(
                        physics:
                            const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                        slivers: [
                          CupertinoSliverRefreshControl(onRefresh: _refresh),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(14, 0, 14, dockBottomPad(context)),
                            // (276) قايمة كسولة: كل يوم بيتبني لما يظهر على الشاشة،
                            // مش كل أيام الشهر مرة واحدة قبل أول فريم.
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (c, i) {
                                  final k = dayKeys[i];
                                  final block = <Widget>[
                                    _dayHeader(a, dayLabel(k), net[k] ?? 0, cur),
                                    ..._dayUnits(a, k, days[k]!, cur),
                                  ];
                                  // (251) تدرّج الدخول للأول بس (زي الأول) — الباقي
                                  // من غير أنيميشن عشان ما نعملش controller لكل يوم.
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (var j = 0; j < block.length; j++)
                                        (i * 4 + j < 8)
                                            ? FadeSlideIn(
                                                index: i * 4 + j, child: block[j])
                                            : block[j],
                                    ],
                                  );
                                },
                                childCount: dayKeys.length,
                              ),
                            ),
                          ),
                        ],
                      ),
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

  // (246) مقبض كل صف عشان «حذف» في قايمة الضغط المطوّل تشغّل نفس الأنيميشن
  final Map<int, GlobalKey<_SwipeRevealState>> _swipeKeys = {};

  GlobalKey<_SwipeRevealState> _swipeKey(Tx x) => _swipeKeys.putIfAbsent(
      identityHashCode(x), () => GlobalKey<_SwipeRevealState>());

  /// حذف من غير سؤال تأكيد (246): الأنيميشن بيلع الصف.
  /// (275) مفيش snackbar خلاص: الحذف بيدخل ستاك التراجع، وشريط التراجع اللي
  /// فوق الدوك بيفضل ظاهر لحد أول إجراء تاني — مش ٤ ثواني وتختفي.
  void _deleteTx(Tx x) {
    _swipeKeys.remove(identityHashCode(x));
    ref.read(appProvider.notifier).deleteTx(x.id);
  }

  /// نفس الحذف من قايمة الضغط المطوّل — بنشغّل أنيميشن الصف لو لسه مبني.
  void _swipeDelete(Tx x) {
    final st = _swipeKeys[identityHashCode(x)]?.currentState;
    if (st == null) {
      _deleteTx(x);
      return;
    }
    st.playDelete();
  }


  // ================= (255) حبة الشهر + شبكة الشهر =================
  // شريط الأسبوع اتشال. مكانه حبة «ديسمبر ٢٠٢٦» تحت العنوان الكبير في نفس بلوك
  // الهيدر، وبتطلع مع العنوان وهي بتطوي لحد الناف بار. الضغط عليها بينزّل شبكة
  // الشهر ٣٠٠ مللي، واختيار يوم بيقفلها ٢٥٠ مللي والسجل بيفلتر على اليوم ده.
  // الضغط بره الشبكة أو على الحبة تاني بيقفلها من غير ما يغيّر اليوم. سحب أفقي
  // جوه الشبكة بينقل بين الشهور. noAnim: تظهر وتختفي من غير أي حركة ارتفاع.

  static const int _kCalPage0 = 100; // نص عدد صفحات الشبكة = الشهر الحالي

  int _mkOf(DateTime d, DateTime now) =>
      (d.year - now.year) * 12 + (d.month - now.month);

  DateTime _monthAt(int mk, DateTime now) =>
      DateTime(now.year, now.month + mk, 1);

  void _toggleCal(DateTime now) => setState(() => _calOpen = !_calOpen);

  /// قفل الشبكة من غير تغيير اليوم: الحبة بترجع لشهر اليوم المختار (أو الشهر
  /// الحالي لو مفيش يوم مختار) عشان الحبة تعبّر عن اللي القايمة بتعرضه.
  void _closeCal(DateTime now) {
    if (!_calOpen) return;
    final target = _day.isEmpty ? 0 : _mkOf(DateTime.parse(_day), now);
    setState(() {
      _calOpen = false;
      _mk = target;
    });
    final i = _kCalPage0 + target;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _calCtl.hasClients && (_calCtl.page ?? 0).round() != i) {
        _calCtl.jumpToPage(i);
      }
    });
  }

  void _pickDay(String k) {
    setState(() {
      _day = k;
      _calOpen = false;
    });
  }

  /// سكرول القايمة وهي مفتوحة بيقفل الشبكة (بس السحب العمودي بتاع القايمة نفسه).
  bool _onListScroll(ScrollNotification n) {
    if (_calOpen &&
        n.metrics.axis == Axis.vertical &&
        n is ScrollStartNotification &&
        n.dragDetails != null) {
      _closeCal(DateTime.now());
    }
    return false;
  }

  Widget _monthPill(AppScope a, DateTime now, {bool compact = false}) {
    final p = a.pal;
    final m = _monthAt(_mk, now);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _toggleCal(now),
      child: Container(
        height: compact ? 26 : 32,
        padding: EdgeInsetsDirectional.only(
            start: compact ? 10 : 13, end: compact ? 7 : 9),
        decoration: BoxDecoration(
          color: p.text.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(compact ? 13 : 16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(monthYearIn(m.month, m.year, a.tr.lang),
                style: TextStyle(
                    fontSize: compact ? 12.5 : 14,
                    fontWeight: FontWeight.w600,
                    color: p.text)),
            SizedBox(width: compact ? 3 : 5),
            AnimatedRotation(
              turns: _calOpen ? .5 : 0,
              duration: Duration(milliseconds: noAnim ? 0 : 200),
              curve: Curves.easeOut,
              child: Icon(CupertinoIcons.chevron_down,
                  size: compact ? 12 : 13, color: p.mut),
            ),
          ],
        ),
      ),
    );
  }

  Widget _calPanel(AppScope a, Set<String> has, DateTime now) {
    final p = a.pal;
    final wd = wdNames(a.tr.lang, short: true);
    // (286) ترتيب الأسبوع من إعداد «أول يوم الأسبوع». الافتراضي السبت في
    // العربي (تقويم آبل في مصر) والاثنين في الإنجليزي. wdNames بتبدأ بالاثنين.
    final ws = ref.watch(appProvider).settings.weekStart;
    final order = [for (var i = 0; i < 7; i++) (ws - 1 + i) % 7];
    return ClipRect(
      child: AnimatedAlign(
        alignment: Alignment.topCenter,
        heightFactor: _calOpen ? 1 : 0,
        duration: Duration(milliseconds: noAnim ? 0 : (_calOpen ? 300 : 250)),
        curve: Curves.easeOutCubic,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  for (final i in order)
                    Expanded(
                      child: Center(
                        child: Text(wd[i],
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: p.mut)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 208,
                child: PageView.builder(
                  controller: _calCtl,
                  itemCount: _kCalPage0 * 2 + 1,
                  onPageChanged: (i) => setState(() => _mk = i - _kCalPage0),
                  itemBuilder: (_, i) => _monthPage(a, i - _kCalPage0, has, now),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _monthPage(AppScope a, int mk, Set<String> has, DateTime now) {
    final m = _monthAt(mk, now);
    final first = DateTime(m.year, m.month, 1);
    final ws = ref.watch(appProvider).settings.weekStart;
    final lead = (first.weekday - ws + 7) % 7;
    final dim = DateTime(m.year, m.month + 1, 0).day;
    final cells = <DateTime?>[];
    for (int i = 0; i < lead; i++) {
      cells.add(null);
    }
    for (int i = 1; i <= dim; i++) {
      cells.add(DateTime(m.year, m.month, i));
    }
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final rows = cells.length ~/ 7;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int r = 0; r < rows; r++)
          SizedBox(
            height: 34,
            child: Row(
              children: [
                for (int c = 0; c < 7; c++)
                  Expanded(
                    child: cells[r * 7 + c] == null
                        ? const SizedBox()
                        : _calCell(a, cells[r * 7 + c]!, has, now),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _calCell(AppScope a, DateTime day, Set<String> has, DateTime now) {
    final p = a.pal;
    final k = isoDay(day);
    final on = _day == k;
    final isToday = k == isoDay(now);
    final dot = has.contains(k);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _pickDay(k),
      child: Center(
        child: SizedBox(
          width: 34,
          height: 34,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (on || isToday)
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? a.acc[0] : Colors.transparent,
                    border: on ? null : Border.all(color: a.acc[0], width: 1.2),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(d2a(day.day),
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                        color: on ? Colors.white : p.text)),
              ),
              if (dot)
                Positioned(
                  bottom: 3,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? Colors.white : p.mut.withValues(alpha: .55),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// ملخص اليوم المختار: مصروف ودخل وزرار الرجوع لكل العمليات
  Widget _daySum(AppScope a, AppData d) {
    final p = a.pal;
    final t = a.tr.t;
    num out = 0;
    num inn = 0;
    for (final x in d.tx) {
      if (x.date != _day) continue;
      final v = baseOrNull(x);
      if (v == null) continue;
      if (x.type == 'expense') out += v;
      if (x.type == 'income') inn += v;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
      child: Row(
        children: [
          Text('${t('log_day_out')} ',
              style: TextStyle(fontSize: 12, color: p.mut)),
          Text(fmtNum(out),
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: expText(p))),
          const SizedBox(width: 10),
          Text('${t('log_day_in')} ', style: TextStyle(fontSize: 12, color: p.mut)),
          Text(fmtNum(inn),
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: incText(p))),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() {
              _day = '';
              _mk = 0;
            }),
            child: Text(t('log_day_all'),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: a.acc[0])),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(AppScope a, int n) {
    final p = a.pal;
    final t = a.tr.t;
    final on = n > 0;
    return GestureDetector(
      onTap: () => _openFilter(ref.read(appProvider)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: on ? a.acc[0].withValues(alpha: .16) : p.text.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🎛', style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 5),
            Text('${t('log_filter')}${on ? ' (${d2a(n)})' : ''}',
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: on ? a.acc[0] : p.mut)),
            if (on) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: _clearFilters,
                child: Icon(CupertinoIcons.xmark_circle_fill, size: 14, color: a.acc[0]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// عنوان اليوم على طريقة iOS: اسم اليوم على الشمال، وصافيه على اليمين
  Widget _dayHeader(AppScope a, String label, num n, String cur) {
    final p = a.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 16, 6, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.mut)),
          ),
          Text(fmtNum(n),
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: n >= 0 ? incText(p) : expText(p))),
        ],
      ),
    );
  }

  /// صف معاملة: أيقونة مربعة ملونة + اسم + ملاحظة + مبلغ.
  /// سحب ناحية البداية = تعديل، ناحية النهاية = حذف (بتأكيد)، ضغطة مطوّلة = قائمة
  /// سياق iOS (176): الصف بيطلع من مكانه والخلفية بتتغبّش، بنفس الأفعال الثلاثة.
  /// لو noAnim شغال (164) السحب بيتقفل والقايمة بتفضل.
  /// (204) تجميع نفس اليوم: نفس الوصف + الفئة + النوع (مصروف/دخل) = صف واحد
  /// "x3" بالإجمالي، بيفتح على العمليات. الباقي زي ما هو (كومة أو صف واحد).
  List<Widget> _dayUnits(AppScope a, String day, List<Tx> txs, String cur) {
    final t = a.tr.t;
    final p = a.pal;
    final order = <String>[];
    final groups = <String, List<Tx>>{};
    var i = 0;
    for (final x in txs) {
      final nt = x.note.trim();
      final ok = nt.isNotEmpty && (x.type == 'expense' || x.type == 'income');
      final k = ok ? '${x.type}|${x.cat}|$nt' : 'single#${i++}';
      if (!groups.containsKey(k)) order.add(k);
      (groups[k] ??= []).add(x);
    }
    final units = <Widget>[];
    for (final k in order) {
      final g = groups[k]!;
      if (g.length < 2) {
        units.add(_row(a, g.first, cur));
        continue;
      }
      final f = g.first;
      final sign = signOf(f.type);
      final sum = netOf(g);
      units.add(_TxGroupRow(
        key: ValueKey('$day|$k'),
        icon: catIcon(f.cat),
        color: typeColor(f.type),
        title: f.note.trim(),
        sub: '${f.cat.isNotEmpty ? '${catLabel(f.cat)} - ' : ''}${a.tr.isAr ? arCount(g.length, 'عملية', 'عمليتين', 'عمليات', 'عملية') : t('log_grp_n').replaceFirst('{n}', d2a(g.length))}',
        badge: 'x${d2a(g.length)}',
        amount: '${sign > 0 ? '+' : '-'}${fmtNum(sum)} $cur',
        amountColor: sign > 0 ? incText(p) : expText(p),
        children: [for (final x in g) _row(a, x, cur)],
      ));
    }
    if (units.length < 2) return [IosGroup(rows: units)];
    return [
      StackGroup(
        rows: units,
        moreLabel: t('n_more').replaceFirst('{n}', d2a(units.length - 1)),
      ),
    ];
  }

  /// (283) السطر التاني في صف السجل: الملاحظة أو النوع، ومعاها القيمة
  /// بالعملة الأساسية لو العملية بعملة تانية، أو «بدون سعر» لو مفيش سعر.
  String _subOf(AppScope a, Tx x, String cur) {
    final base = x.note.isNotEmpty ? x.note : a.tr.t('type_${x.type}');
    final b = baseLabel(x, cur);
    if (b != null) return '$base · $b';
    if (x.cur.isNotEmpty && x.amtBase == null) return '$base · ${a.tr.t('no_rate')}';
    return base;
  }

  Widget _row(AppScope a, Tx x, String cur) {
    final p = a.pal;
    final sign = signOf(x.type);
    final col = typeColor(x.type);
    final title = x.cat.isNotEmpty ? catLabel(x.cat) : a.tr.t('type_${x.type}');
    // (186) المحتوى بيتبنى من نفس الدالة للصف وللبريفيو: البريفيو بيتبنى
    // طازة وقت الفتح، فالأرقام بتتبع اختيار شكل الأرقام الحالي دايمًا.
    // خلفية معتمة بنفس لون القروب: البريفيو بياخد الصف لوحده من غير القروب.
    // (224) الزجاج شغال = مفيش خلفية للبريفيو: اللوح نفسه هو الخلفية، ولون
    // p.panel المصمت كان هيقفل العدسة ويخلي نص الكارت ورق ونصه زجاج.
    // (233) قائمة صف المعاملة قايمة ضغط مطوّل، فباقية زجاج مع kGlassMenus.
    final glassOn = kGlassMenus && glassUiOn(context);
    Widget content({bool bg = true}) => Container(
        color: bg ? p.panel : Colors.transparent,
        child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: col.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(catIcon(x.cat), style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _hlText(title, _q, TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text), a.acc[0]),
                  _hlText(_subOf(a, x, cur), _q,
                      TextStyle(fontSize: 13, color: p.mut), a.acc[0],
                      maxLines: 1),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${sign > 0 ? '+' : '-'}${moneyLabel(x, cur)}',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: sign > 0 ? incText(p) : expText(p)),
            ),
          ],
        ),
        ),
      );
    // (186) قائمة سياق مخصصة بدل CupertinoContextMenu: كارت واحد متصل
    // (بريفيو + أفعال من غير فاصل ولا فراغ)، جنب الصف نفسه.
    final child = Builder(
      builder: (rowCtx) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: () {
          final rb = rowCtx.findRenderObject();
          final rect = rb is RenderBox
              ? rb.localToGlobal(Offset.zero) & rb.size
              : null;
          _txMenu(a, x, cur, content(bg: !glassOn), rect, glassOn);
        },
        child: content(),
      ),
    );
    if (noAnim) return child; // وقف الحركة (164): من غير سحب، القايمة كفاية
    // (184) سحب-للكشف بدل Dismissible: السحب بيكشّف الزرار بس وبيستقر مفتوح
    // عليه — مفيش تنفيذ تلقائي مهما السحب طوّل، التنفيذ بضغطة الزرار نفسه.
    return _SwipeReveal(
      key: _swipeKey(x),
      // حذف: يتكشّف شمال الصف بالسحب لليمين (نفس اتجاه 176)
      leftAction: _SwipeAction(
        icon: CupertinoIcons.trash,
        label: a.tr.t('delete'),
        color: Sem.exp,
        onTap: () => _deleteTx(x),
      ),
      // تعديل: يتكشّف يمين الصف بالسحب للشمال
      rightAction: _SwipeAction(
        icon: CupertinoIcons.pencil,
        label: a.tr.t('edit'),
        color: a.acc[0],
        onTap: () => showTxEdit(context, x, cur: cur),
      ),
      child: child,
    );
  }

  /// قائمة سياق الصف (186): كارت واحد متصل — بريفيو الصف فوق وأفعاله متصلة
  /// تحته من غير فراغ، بزوايا خارجية واحدة. بلور/تعتيم زي الشيتات بالظبط،
  /// والكارت بيرث خط التطبيق صراحة (DefaultTextStyle من شاشة السجل) فمفيش
  /// أي ستايل ناقص (التحديد الأصفر اللي كان بيطلع في بريفيو النظام).
  Future<void> _txMenu(
      AppScope a, Tx x, String cur, Widget preview, Rect? rect,
      bool glassOn) {
    final t = a.tr.t;
    final p = a.pal;
    // خط التطبيق من سياق الشاشة (فيه العائلة الصح)، مع التأكيد إن مفيش decoration.
    final baseText = DefaultTextStyle.of(context)
        .style
        .copyWith(decoration: TextDecoration.none);
    final amt = blurScale;
    final blurOk = a.perf != Perf.low && amt > 0;
    final dur = noAnim ? Duration.zero : const Duration(milliseconds: 220);
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel:
          MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: blurOk
          ? Colors.black.withValues(alpha: .10)
          : Colors.black.withValues(alpha: .30),
      transitionDuration: dur,
      pageBuilder: (ctx, _, __) {
        final mq = MediaQuery.of(ctx);
        const actsH = 3 * 52.0; // ٣ أفعال
        final totalH =
            (rect?.height ?? 60) + 2 + actsH; // بريفيو + فواصل + أفعال
        var top = rect?.top ?? (mq.size.height - totalH) / 2;
        // (244) القايمة ما تنزلش تحت الدوك: «حذف» كان بيقع فوق الدوك في
        // آخر صف في السجل، فبيبان كأنه مستخبي وراه
        final bottomLimit = mq.size.height - dockBottomPad(context) - 8;
        if (top + totalH > bottomLimit) {
          top = bottomLimit - totalH;
        }
        if (top < mq.padding.top + 8) top = mq.padding.top + 8;
        // (224) نفس لوح القوايم الزجاجي اللي قوايم الكروت بتستخدمه (ios_list)
        // بدل الكارت المصمت — القايمة دي كانت آخر "ورق" في التطبيق.
        final card = GlassMenuPanel(
          glass: glassOn,
          radius: 18,
          solidBorder: true,
          child: DefaultTextStyle(
            style: baseText,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                preview,
                Divider(height: 1, thickness: 1, color: glassDivider(p, glassOn)),
                _mi(p, t('edit'), CupertinoIcons.pencil, () {
                  Navigator.pop(ctx);
                  showTxEdit(context, x, cur: cur);
                }),
                Divider(height: 1, thickness: 1, color: glassDivider(p, glassOn)),
                _mi(p, t('duplicate'), CupertinoIcons.plus_square_on_square,
                    () {
                  Navigator.pop(ctx);
                  duplicateTx(ref, x);
                }),
                Divider(height: 1, thickness: 1, color: glassDivider(p, glassOn)),
                _mi(p, t('delete'), CupertinoIcons.trash, () {
                  Navigator.pop(ctx);
                  _swipeDelete(x);
                }, red: true),
              ],
            ),
          ),
        );
        if (rect == null) {
          return Center(child: SizedBox(width: 340, child: card));
        }
        return Stack(children: [
          Positioned(
              left: rect.left, top: top, width: rect.width, child: card),
        ]);
      },
      transitionBuilder: (ctx, anim, _, page) {
        final t =
            CurvedAnimation(parent: anim, curve: Curves.easeOutCubic).value;
        return Stack(
          children: [
            if (blurOk)
              Positioned.fill(
                top: MediaQuery.of(ctx).padding.top,
                child: IgnorePointer(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                        sigmaX: 8 * amt * t, sigmaY: 8 * amt * t),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            Opacity(
              opacity: t,
              child: Transform.scale(scale: .94 + .06 * t, child: page),
            ),
          ],
        );
      },
    );
  }

  /// سطر فعل في قائمة السياق: الكلمة يمين والأيقونة طرف الشمال زي iOS.
  Widget _mi(Pal p, String label, IconData icon, VoidCallback onTap,
          {bool red = false}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: red ? Sem.exp : p.text)),
              ),
              Icon(icon, size: 19, color: red ? Sem.exp : p.mut),
            ],
          ),
        ),
      );

}

/// ورقة الفلتر المتقدم: محفظة، بند، فترة، وأقل/أكبر مبلغ.
class _FilterSheet extends StatefulWidget {
  final List<Wallet> wallets;
  final List<String> cats;
  final List<String> payees;
  final List<String> tags;
  final (String, String, String, String, String, String, String) init;

  const _FilterSheet({
    required this.wallets,
    required this.cats,
    required this.payees,
    required this.tags,
    required this.init,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _w = widget.init.$1;
  late String _cat = widget.init.$2;
  late String _period = widget.init.$3;
  late String _payee = widget.init.$6;
  late String _tag = widget.init.$7;
  late final TextEditingController _minC = TextEditingController(text: widget.init.$4);
  late final TextEditingController _maxC = TextEditingController(text: widget.init.$5);

  @override
  void dispose() {
    _minC.dispose();
    _maxC.dispose();
    super.dispose();
  }

  Widget _lab(AppScope a, String s) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(s,
            style: TextStyle(
                fontSize: 12.5, fontWeight: FontWeight.w600, color: a.pal.mut)),
      );

  Widget _amt(AppScope a, TextEditingController c, String hint) {
    final p = a.pal;
    return Expanded(
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: p.text.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(10),
        ),
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: p.mut, fontSize: 14),
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 11),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 5,
              decoration: BoxDecoration(
                  color: p.mut.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(3)),
            ),
          ),
          const SizedBox(height: 14),
          Text(t('log_filter'),
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
          _lab(a, t('wallet')),
          DropdownButton<String>(
            value: widget.wallets.any((w) => w.id == _w) ? _w : '',
            isExpanded: true,
            dropdownColor: p.panel,
            underline: const SizedBox.shrink(),
            style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w600),
            items: [
              DropdownMenuItem(value: '', child: Text(t('all'))),
              for (final w in widget.wallets)
                DropdownMenuItem(value: w.id, child: Text('${w.ico} ${walletLabel(w.name)}')),
            ],
            onChanged: (v) => setState(() => _w = v ?? ''),
          ),
          _lab(a, t('category')),
          DropdownButton<String>(
            value: widget.cats.contains(_cat) ? _cat : '',
            isExpanded: true,
            dropdownColor: p.panel,
            underline: const SizedBox.shrink(),
            style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w600),
            items: [
              DropdownMenuItem(value: '', child: Text(t('all'))),
              for (final c in widget.cats)
                DropdownMenuItem(value: c, child: Text('${catIcon(c)} ${catLabel(c)}')),
            ],
            onChanged: (v) => setState(() => _cat = v ?? ''),
          ),
          if (widget.payees.isNotEmpty) ...[
            _lab(a, t('payee')),
            DropdownButton<String>(
              value: widget.payees.contains(_payee) ? _payee : '',
              isExpanded: true,
              dropdownColor: p.panel,
              underline: const SizedBox.shrink(),
              style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w600),
              items: [
                DropdownMenuItem(value: '', child: Text(t('all'))),
                for (final v in widget.payees)
                  DropdownMenuItem(value: v, child: Text(v)),
              ],
              onChanged: (v) => setState(() => _payee = v ?? ''),
            ),
          ],
          if (widget.tags.isNotEmpty) ...[
            _lab(a, t('tags')),
            DropdownButton<String>(
              value: widget.tags.contains(_tag) ? _tag : '',
              isExpanded: true,
              dropdownColor: p.panel,
              underline: const SizedBox.shrink(),
              style: TextStyle(color: p.text, fontSize: 15, fontWeight: FontWeight.w600),
              items: [
                DropdownMenuItem(value: '', child: Text(t('all'))),
                for (final v in widget.tags)
                  DropdownMenuItem(value: v, child: Text(v)),
              ],
              onChanged: (v) => setState(() => _tag = v ?? ''),
            ),
          ],
          _lab(a, t('log_period')),
          Seg<String>(
            value: _period,
            onChanged: (v) => setState(() => _period = v),
            items: [
              ('all', t('log_p_all')),
              ('month', t('log_p_month')),
              ('last', t('log_p_last')),
              ('week', t('log_p_week')),
            ],
          ),
          _lab(a, t('log_min')),
          Row(
            children: [
              _amt(a, _minC, t('log_min')),
              const SizedBox(width: 10),
              _amt(a, _maxC, t('log_max')),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(
                      context, ('', '', 'all', '', '', '', '')),
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.text.withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(t('clear'),
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700, color: p.mut)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context, (_w, _cat, _period,
                      _minC.text.trim(), _maxC.text.trim(), _payee, _tag)),
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: a.acc[0],
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(t('log_apply'),
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// أكشن سحب-للكشف (184): أيقونة + كلمة + لون + اللي بيحصل لما يتضغط.
class _SwipeAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _SwipeAction(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});
}

/// سحب-للكشف على طريقة iOS (184) بديل Dismissible: السحب بيحرك الصف ويكشّف
/// زرار الأكشن بس، ومابينفّذش أي حاجة لوحده مهما السحب طوّل. لو عدّيت نص عرض
/// الزرار (أو عملت قذفة سريعة) الصف بيستقر مفتوح عليه؛ أقل من كده بيرجع.
/// التنفيذ بضغطة على الزرار نفسه، وضغطة على الصف وهو مفتوح بترجعه مكانه.
class _SwipeReveal extends StatefulWidget {
  final Widget child;
  final _SwipeAction leftAction; // حذف — يتكشّف بالسحب لليمين
  final _SwipeAction rightAction; // تعديل — يتكشّف بالسحب للشمال
  final double actionWidth;
  const _SwipeReveal({
    super.key,
    required this.child,
    required this.leftAction,
    required this.rightAction,
    this.actionWidth = 104,
  });

  @override
  State<_SwipeReveal> createState() => _SwipeRevealState();
}

/// (246) الحذف بقى أنيميشن بدل الصفيحة الحمرا: السحب بيكشّف دايرة سلة بس،
/// ومفيش أي حاجة متلوّنة تحت الصف — فمفيش لون بيبان من ورا الزجاج. الضغط على
/// السلة بيفتح غطاها، الصف بيصغر ويدخل جواها، الغطا بيقفل، وبعدها الصف بيتشال
/// خالص واللي تحته بيطلع مكانه. مفيش سؤال تأكيد — فيه «إعادة» ٤ ثواني مكانه.
class _SwipeRevealState extends State<_SwipeReveal>
    with TickerProviderStateMixin {
  static const double _binW = 72; // عرض الكشف على ناحية الحذف
  static const double _binD = 48; // قطر دايرة السلة
  double _dx = 0; // إزاحة المحتوى بالبكسل: موجب = كشف السلة
  bool _deleting = false;
  bool _gone = false;
  late final AnimationController _ac = AnimationController(
      vsync: this,
      duration: noAnim ? Duration.zero : const Duration(milliseconds: 180));
  // 350 مللي: الغطا يفتح ← الصف يدخل ← الغطا يقفل
  late final AnimationController _dc =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void dispose() {
    _ac.dispose();
    _dc.dispose();
    super.dispose();
  }

  double get _wL => _binW;
  double get _wR => widget.actionWidth;

  void _settle(double target) {
    _ac.stop();
    final anim = Tween<double>(begin: _dx, end: target)
        .animate(CurvedAnimation(parent: _ac, curve: Curves.easeOut));
    anim.addListener(() {
      if (mounted) setState(() => _dx = anim.value);
    });
    _ac.forward(from: 0);
  }

  void _onUpdate(DragUpdateDetails d) {
    if (_deleting) return;
    _ac.stop();
    setState(
        () => _dx = (_dx + (d.primaryDelta ?? 0)).clamp(-_wR * 1.3, _wL * 1.3));
  }

  void _onEnd(DragEndDetails d) {
    if (_deleting) return;
    final v = d.primaryVelocity ?? 0;
    var target = 0.0;
    if (v > 280) {
      target = _wL; // قذفة لليمين تفتح السلة
    } else if (v < -280) {
      target = -_wR; // قذفة للشمال تفتح التعديل
    } else if (_dx > _wL * .5) {
      target = _wL;
    } else if (_dx < -_wR * .5) {
      target = -_wR;
    }
    _settle(target);
  }

  /// (246) الحذف بالأنيميشن — بيتنادى من السلة أو من قايمة الضغط المطوّل.
  Future<void> playDelete() async {
    if (_deleting) return;
    if (noAnim) {
      // مفتاح إيقاف الحركة: الصف بيتشال على طول من غير غطا ولا تصغير
      widget.leftAction.onTap();
      return;
    }
    _ac.stop();
    setState(() {
      _deleting = true;
      _dx = _binW; // السلة ظاهرة والصف مفتوح عليها
    });
    await _dc.forward();
    if (!mounted) return;
    setState(() => _gone = true);
    widget.leftAction.onTap(); // الحذف والإشعار بعد ما الصف خلص خلاص
  }

  void _fire(_SwipeAction a) {
    if (identical(a, widget.leftAction)) {
      playDelete();
      return;
    }
    _settle(0);
    a.onTap();
  }

  /// زرار التعديل زي ما هو (مستطيل أيقونة + كلمة).
  Widget _btn(_SwipeAction a) => Center(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _fire(a),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: a.color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(a.icon, color: Colors.white, size: 20),
                const SizedBox(height: 3),
                Text(a.label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5)),
              ],
            ),
          ),
        ),
      );

  /// دايرة السلة — بتكبر شوية وقت البلع وبتتوهّج مع فتح الغطا.
  Widget _binLayer() {
    final t = _deleting ? _dc.value : 0.0;
    final lid = t < .34
        ? (t / .34)
        : (t > .86 ? (1 - (t - .86) / .14) : 1.0);
    final pop = _deleting
        ? (t < .45 ? 1 + .14 * (t / .45) : 1 + .14 * (1 - (t - .45) / .55))
        : 1.0;
    final c = widget.leftAction.color;
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: _binW,
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: Transform.scale(
              scale: pop,
              child: Container(
                width: _binD,
                height: _binD,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: c.withValues(alpha: .38 * lid),
                        blurRadius: 14 * lid,
                        spreadRadius: 2 * lid),
                  ],
                ),
                child: _BinGlyph(lid: lid.clamp(0.0, 1.0)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// طبقة الأكشن مقصوصة على المساحة اللي الصف سابها بس — مفيش لون تحت الصف.
  Widget _revealLayer(double dx) {
    final left = dx >= 0;
    final w = left ? _wL : _wR;
    final strip = dx.abs().clamp(0.0, w);
    return Positioned.fill(
      child: ClipRect(
        clipper: _RevealClip(strip, left),
        child: Align(
          alignment: left ? Alignment.centerLeft : Alignment.centerRight,
          child: SizedBox(
              width: w, child: left ? _binLayer() : _btn(widget.rightAction)),
        ),
      ),
    );
  }

  /// الصف نفسه: وقت البلع بيصغر وبيخف وبيتحرك ناحية السلة.
  Widget _rowLayer() {
    final t = _deleting ? _dc.value : 0.0;
    // (258) مفيش تلاشي: الصف بيتسحب ناحية السلة وبيصغر جوّاها وهو بكامل لونه
    final sw = _deleting ? (t / .75).clamp(0.0, 1.0) : 0.0;
    final e = Curves.easeIn.transform(sw);
    return Transform.translate(
      offset: Offset(_dx * (1 - sw), 0),
      child: Transform.scale(
        scale: 1 - .70 * e,
        alignment: Alignment.centerLeft,
        child: widget.child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final row = ClipRect(
      child: LayoutBuilder(builder: (ctx, box) {
        // (209) الطبقة اللي فوق (opaque) كانت بتبلع ضغطة الزرار المكشوف لأن
        // مربعها هو الصف كله حتى بعد الإزاحة. فالضغطة بتتحلل هنا: لو وقعت على
        // منطقة الزرار المكشوف بننفّذ الأكشن، غير كده بنقفل الصف.
        void tapAt(Offset pos) {
          if (_deleting || _dx == 0) return;
          if (_dx > 0 && pos.dx <= _wL) {
            _fire(widget.leftAction);
          } else if (_dx < 0 && pos.dx >= box.maxWidth - _wR) {
            _fire(widget.rightAction);
          } else {
            _settle(0);
          }
        }

        return Stack(
          children: [
            // السلة بتبقى فوق الصف وقت البلع عشان تبان وهي بتاخده
            if (!_deleting) _revealLayer(_dx),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: _onUpdate,
              onHorizontalDragEnd: _onEnd,
              onTapUp: _dx != 0 ? (d) => tapAt(d.localPosition) : null,
              child: _rowLayer(),
            ),
            if (_deleting) _revealLayer(_binW),
          ],
        );
      }),
    );
    // بعد ما الصف يدخل السلة، طوله بيتقفل فالصفوف اللي تحته بتطلع مكانه
    // (258) الطول بيتقفل في نفس الكلام اللي الصف بيتسحب فيه، فاللي تحته بيطلع
    // مكانه في نفس اللحظة — مش حركة ورا حركة.
    return AnimatedBuilder(
      animation: _dc,
      builder: (ctx, child) {
        if (_gone) return const SizedBox(width: double.infinity);
        final t = _deleting ? _dc.value : 0.0;
        final hc = t < .55 ? 1.0 : (1 - (t - .55) / .45).clamp(0.0, 1.0);
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: hc,
            child: child,
          ),
        );
      },
      child: row,
    );
  }
}

/// قصّ طبقة الأكشن على المساحة المكشوفة بس.
class _RevealClip extends CustomClipper<Rect> {
  final double strip;
  final bool left;
  const _RevealClip(this.strip, this.left);

  @override
  Rect getClip(Size size) => left
      ? Rect.fromLTWH(0, 0, strip, size.height)
      : Rect.fromLTWH(size.width - strip, 0, strip, size.height);

  @override
  bool shouldReclip(_RevealClip old) =>
      old.strip != strip || old.left != left;
}

/// سلة مرسومة (مش أيقونة) عشان الغطا يفتح فعلًا وقت الحذف.
class _BinGlyph extends StatelessWidget {
  final double lid; // 0 مقفول … 1 مفتوح
  const _BinGlyph({required this.lid});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: Stack(
        children: [
          // المقبض
          Positioned(
            left: 8,
            top: 1,
            child: Container(
              width: 6,
              height: 2,
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(1)),
            ),
          ),
          // الغطا — بيلف حول طرفه الشمال
          Positioned(
            left: 3,
            top: 4.5,
            child: Transform.rotate(
              angle: -.85 * lid,
              alignment: Alignment.centerLeft,
              child: Container(
                width: 16,
                height: 2.6,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(1.3)),
              ),
            ),
          ),
          // الجسم
          Positioned(
            left: 5,
            top: 8,
            child: Container(
              width: 12,
              height: 13,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(1.5),
                    topRight: Radius.circular(1.5),
                    bottomLeft: Radius.circular(4),
                    bottomRight: Radius.circular(4)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// (204) صف مجمّع في السجل: بيفتح على العمليات الفردية بالضغط.
class _TxGroupRow extends StatefulWidget {
  final String icon, title, sub, badge, amount;
  final Color color, amountColor;
  final List<Widget> children;
  const _TxGroupRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.sub,
    required this.badge,
    required this.amount,
    required this.amountColor,
    required this.children,
  });

  @override
  State<_TxGroupRow> createState() => _TxGroupRowState();
}

class _TxGroupRowState extends State<_TxGroupRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final head = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _open = !_open),
      child: Container(
        color: p.panel,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(widget.icon, style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(
                      child: Text(widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600, color: p.text)),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                      decoration: BoxDecoration(
                        color: a.acc[0].withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(widget.badge,
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800, color: a.acc[0])),
                    ),
                  ]),
                  Text(widget.sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: p.mut)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(widget.amount,
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: widget.amountColor)),
            const SizedBox(width: 6),
            Icon(_open ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down,
                size: 14, color: p.mut),
          ],
        ),
      ),
    );
    final kids = <Widget>[];
    for (final c in widget.children) {
      kids.add(Container(height: 0.5, color: p.line));
      kids.add(c);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        head,
        AnimatedSize(
          duration: noAnim ? Duration.zero : const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: _open ? Column(children: kids) : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
