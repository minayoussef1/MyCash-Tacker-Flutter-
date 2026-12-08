import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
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

/// سجل المعاملات على طريقة iOS: عنوان كبير، بحث، شريط أسبوع بالنقط، فلتر متقدم،
/// ومجموعات باليوم. سحب = تعديل/حذف، ضغطة مطوّلة = قائمة أكشنز (166).
class LogScreen extends ConsumerStatefulWidget {
  const LogScreen({super.key});

  @override
  ConsumerState<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends ConsumerState<LogScreen> {
  String _q = '';
  String _f = 'all';

  // الفلتر المتقدم
  String _w = '';
  String _cat = '';
  String _period = 'all';
  String _min = '';
  String _max = '';

  // شريط الأسبوع
  String _day = '';
  int _wk = 0;


  int _filters() {
    var n = 0;
    if (_w.isNotEmpty) n++;
    if (_cat.isNotEmpty) n++;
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
    return x.cat.toLowerCase().contains(q) ||
        x.note.toLowerCase().contains(q) ||
        '${x.amt}'.contains(q);
  }

  Future<void> _openFilter(AppData d) async {
    final cats = <String>{for (final x in d.tx) if (x.cat.isNotEmpty) x.cat}.toList()..sort();
    sheetDepth.value++;
    final r = await showModalBottomSheet<(String, String, String, String, String)>(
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
              init: (_w, _cat, _period, _min, _max),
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
      net[x.date] = (net[x.date] ?? 0) + signOf(x.type) * x.amt;
    }

    // الأيام اللي فيها عمليات (للنقط في شريط الأسبوع)
    final has = <String>{for (final x in d.tx) x.date};

    final today = isoDay(now);
    final yest = isoDay(now.subtract(const Duration(days: 1)));
    String dayLabel(String iso) =>
        iso == today ? t('today') : (iso == yest ? t('yesterday') : d2a(iso));

    final total = list.fold<num>(0, (s, x) => s + signOf(x.type) * x.amt);
    final nf = _filters();

    return LargeTitlePage(
      title: t('nav_log'),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Column(
            children: [
              const SizedBox(height: 10),
              // شريط بحث iOS: رمادي مستدير بدون حدود
              Container(
                height: 38,
                decoration: BoxDecoration(
                  color: p.text.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v.trim()),
                  style: TextStyle(color: p.text, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: t('search'),
                    hintStyle: TextStyle(color: p.mut, fontSize: 16),
                    prefixIcon: Icon(CupertinoIcons.search, color: p.mut, size: 18),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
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
        _weekStrip(a, d, has, now),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 2),
          child: Row(
            children: [
              Text('${d2a(list.length)} ${t('nav_log')}',
                  style: TextStyle(fontSize: 13, color: p.mut)),
              const SizedBox(width: 10),
              Text('${t('net')}: ${fmtNum(total)} $cur',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: total >= 0 ? Sem.inc : Sem.exp)),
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
                  title: d.tx.isEmpty ? t('empty_log') : t('no_match'))
              : CustomScrollView(
                  physics:
                      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                  slivers: [
                    CupertinoSliverRefreshControl(onRefresh: _refresh),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(14, 0, 14, dockBottomPad(context)),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          for (final e in days.entries) ...[
                            _dayHeader(a, dayLabel(e.key), net[e.key] ?? 0, cur),
                            ..._dayUnits(a, e.key, e.value, cur),
                          ],
                        ]),
                      ),
                    ),
                  ],
                ),
        ),
      ],
      ),
    );
  }

  /// شريط الأسبوع: ٧ أيام، نقطة على كل يوم فيه عمليات، سحب بالأسهم بين الأسابيع،
  /// والضغط على يوم بيفلتر السجل عليه.
  Widget _weekStrip(AppScope a, AppData d, Set<String> has, DateTime now) {
    final p = a.pal;
    final t = a.tr.t;
    final ar = a.tr.isAr;
    final today = DateTime(now.year, now.month, now.day);
    final start = today
        .subtract(Duration(days: today.weekday % 7))
        .add(Duration(days: _wk * 7));
    final mid = start.add(const Duration(days: 3));
    final label = monthYearIn(mid.month, mid.year, a.tr.lang);
    final wd = wdNames(a.tr.lang, short: true);
    final prevIcon = ar ? CupertinoIcons.chevron_forward : CupertinoIcons.chevron_back;
    final nextIcon = ar ? CupertinoIcons.chevron_back : CupertinoIcons.chevron_forward;

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _wkBtn(prevIcon, () => setState(() => _wk -= 1), a),
              Expanded(
                child: Center(
                  child: GestureDetector(
                    onTap: _wk == 0 ? null : () => setState(() => _wk = 0),
                    child: Text(
                      _wk == 0 ? label : '$label · ${t('log_this_week')}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _wk == 0 ? p.mut : a.acc[0],
                      ),
                    ),
                  ),
                ),
              ),
              _wkBtn(nextIcon, () => setState(() => _wk += 1), a),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (int i = 0; i < 7; i++)
                Expanded(
                  child: _dayCell(
                    a,
                    start.add(Duration(days: i)),
                    wd[i],
                    has,
                    today,
                  ),
                ),
            ],
          ),
          if (_day.isNotEmpty) _daySum(a, d),
        ],
      ),
    );
  }

  Widget _wkBtn(IconData ico, VoidCallback onTap, AppScope a) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Icon(ico, size: 16, color: a.pal.mut),
        ),
      );

  Widget _dayCell(AppScope a, DateTime day, String wdl, Set<String> has, DateTime today) {
    final p = a.pal;
    final k = isoDay(day);
    final on = _day == k;
    final isToday = k == isoDay(today);
    final dot = has.contains(k);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _day = _day == k ? '' : k),
      child: Column(
        children: [
          Text(wdl,
              style: TextStyle(
                  fontSize: 10.5, fontWeight: FontWeight.w600, color: on ? a.acc[0] : p.mut)),
          const SizedBox(height: 4),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? a.acc[0] : Colors.transparent,
              border: isToday && !on ? Border.all(color: a.acc[0], width: 1.2) : null,
            ),
            child: Text(d2a(day.day),
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: on ? Colors.white : p.text)),
          ),
          const SizedBox(height: 3),
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dot ? (on ? a.acc[0] : p.mut.withValues(alpha: .55)) : Colors.transparent,
            ),
          ),
        ],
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
      if (x.type == 'expense') out += x.amt;
      if (x.type == 'income') inn += x.amt;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
      child: Row(
        children: [
          Text('${t('log_day_out')} ',
              style: TextStyle(fontSize: 12, color: p.mut)),
          Text(fmtNum(out),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Sem.exp)),
          const SizedBox(width: 10),
          Text('${t('log_day_in')} ', style: TextStyle(fontSize: 12, color: p.mut)),
          Text(fmtNum(inn),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Sem.inc)),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => _day = ''),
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
                  fontSize: 13, fontWeight: FontWeight.w600, color: n >= 0 ? Sem.inc : Sem.exp)),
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
      var sum = 0.0;
      for (final x in g) {
        sum += x.amt.toDouble();
      }
      units.add(_TxGroupRow(
        key: ValueKey('$day|$k'),
        icon: catIcon(f.cat),
        color: typeColor(f.type),
        title: f.note.trim(),
        sub: '${f.cat.isNotEmpty ? '${catLabel(f.cat)} - ' : ''}${t('log_grp_n').replaceFirst('{n}', d2a(g.length))}',
        badge: 'x${d2a(g.length)}',
        amount: '${sign > 0 ? '+' : '-'}${fmtNum(sum)} $cur',
        amountColor: sign > 0 ? Sem.inc : Sem.exp,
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
                  Text(title,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text)),
                  Text(x.note.isNotEmpty ? x.note : a.tr.t('type_${x.type}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: p.mut)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${sign > 0 ? '+' : '-'}${fmtNum(x.amt)} $cur',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: sign > 0 ? Sem.inc : Sem.exp),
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
      // حذف: يتكشّف شمال الصف بالسحب لليمين (نفس اتجاه 176)
      leftAction: _SwipeAction(
        icon: CupertinoIcons.trash,
        label: a.tr.t('delete'),
        color: Sem.exp,
        onTap: () async {
          if (await confirmTxDelete(context, x)) {
            ref.read(appProvider.notifier).deleteTx(x.id);
          }
        },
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
        if (top + totalH > mq.size.height - 16) {
          top = mq.size.height - 16 - totalH;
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
                _mi(p, t('delete'), CupertinoIcons.trash, () async {
                  Navigator.pop(ctx);
                  if (await confirmTxDelete(context, x)) {
                    ref.read(appProvider.notifier).deleteTx(x.id);
                  }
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
  final (String, String, String, String, String) init;

  const _FilterSheet({required this.wallets, required this.cats, required this.init});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _w = widget.init.$1;
  late String _cat = widget.init.$2;
  late String _period = widget.init.$3;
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
                      context, ('', '', 'all', '', '')),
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
                  onTap: () => Navigator.pop(context,
                      (_w, _cat, _period, _minC.text.trim(), _maxC.text.trim())),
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
  final _SwipeAction leftAction; // يتكشّف بالسحب لليمين
  final _SwipeAction rightAction; // يتكشّف بالسحب للشمال
  final double actionWidth;
  const _SwipeReveal({
    required this.child,
    required this.leftAction,
    required this.rightAction,
    this.actionWidth = 104,
  });

  @override
  State<_SwipeReveal> createState() => _SwipeRevealState();
}

class _SwipeRevealState extends State<_SwipeReveal>
    with SingleTickerProviderStateMixin {
  double _dx = 0; // إزاحة المحتوى بالبكسل: موجب = كشف زرار الشمال
  late final AnimationController _ac = AnimationController(
      vsync: this,
      duration: noAnim ? Duration.zero : const Duration(milliseconds: 180));

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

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
    _ac.stop();
    final w = widget.actionWidth;
    setState(
        () => _dx = (_dx + (d.primaryDelta ?? 0)).clamp(-w * 1.3, w * 1.3));
  }

  void _onEnd(DragEndDetails d) {
    final w = widget.actionWidth;
    final v = d.primaryVelocity ?? 0;
    var target = 0.0;
    if (v > 280) {
      target = w; // قذفة لليمين تفتح زرار الشمال
    } else if (v < -280) {
      target = -w; // قذفة للشمال تفتح زرار اليمين
    } else if (_dx > w * .5) {
      target = w;
    } else if (_dx < -w * .5) {
      target = -w;
    }
    _settle(target);
  }

  void _fire(_SwipeAction a) {
    _settle(0); // يقفل الأول، وبعدين ينفّذ — لو الحذف شال الصف مفيش مشكلة
    a.onTap();
  }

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

  @override
  Widget build(BuildContext context) {
    final w = widget.actionWidth;
    return ClipRect(
      child: LayoutBuilder(builder: (ctx, box) {
        // (209) الطبقة اللي فوق (opaque) كانت بتبلع ضغطة الزرار المكشوف لأن
        // مربعها هو الصف كله حتى بعد الإزاحة. فالضغطة بتتحلل هنا: لو وقعت على
        // منطقة الزرار المكشوف بننفّذ الأكشن، غير كده بنقفل الصف.
        void tapAt(Offset pos) {
          if (_dx == 0) return;
          if (_dx > 0 && pos.dx <= w) {
            _fire(widget.leftAction);
          } else if (_dx < 0 && pos.dx >= box.maxWidth - w) {
            _fire(widget.rightAction);
          } else {
            _settle(0);
          }
        }

        return Stack(
          children: [
            Positioned.fill(
              child: _dx >= 0
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(width: w, child: _btn(widget.leftAction)))
                  : Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(width: w, child: _btn(widget.rightAction))),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: _onUpdate,
              onHorizontalDragEnd: _onEnd,
              onTapUp: _dx != 0 ? (d) => tapAt(d.localPosition) : null,
              child: Transform.translate(
                  offset: Offset(_dx, 0), child: widget.child),
            ),
          ],
        );
      }),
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
