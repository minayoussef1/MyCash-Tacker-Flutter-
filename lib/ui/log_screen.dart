import 'dart:async';

import 'dart:ui' show ImageFilter;
import '../core/logic/finance.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'dart:math' as math;
import '../core/logic/report_logic.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/state/log_focus.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/palette.dart';
import '../core/util/memo.dart';
import '../core/util/format.dart';
import 'ios_feedback.dart';
import 'ios_list.dart';
import 'ios_select.dart';
import 'kit.dart';
import 'reports_screen.dart';
import 'stack_menu.dart';
import '../core/i18n/names.dart';
import '../core/theme/display_prefs.dart';
import 'tx_actions.dart';
import 'tx_detail.dart';
import 'row_drop.dart';
import 'motion.dart';
import '../core/theme/tokens.dart';

Color _logExpenseInk(Pal p) => p.brightness == Brightness.dark
    ? const Color(0xFFF08E8D)
    : const Color(0xFF953F42);

/// (402) سطح السجل زيه زي أي كارت محتوى: بيفصل بالسطح، من غير ظل.
List<BoxShadow>? _logSurfaceShadow(Pal p) => null;

// Small layered glyph rather than relying on a particular OS emoji font.
const _logBurgerArt =
    r'<path fill="#E8AC59" d="M2 9a10 7 0 0 1 20 0v1H2zM3 17h18v2a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>'
    r'<path fill="#59954E" d="M2 11h20v2l-4 1-3-1-4 1-4-1-5 1z"/>'
    r'<rect fill="#713D24" x="2" y="14" width="20" height="4" rx="2"/>'
    r'<path fill="#F9CE71" d="M5 13h13l-5 3z"/>'
    r'<path fill="#FFF2C9" d="M6 6h2v1H6zm5-2h2v1h-2zm5 2h2v1h-2z"/>';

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
  final DateTime Function()? clock;
  const LogScreen({super.key, this.clock});

  @override
  ConsumerState<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends ConsumerState<LogScreen> {
  DateTime get _now => widget.clock?.call() ?? DateTime.now();

  String _q = '';

  final TextEditingController _qc = TextEditingController();
  final FocusNode _qfn = FocusNode();

  /// (289) البحث بيستنى 200ms بعد آخر حرف بدل ما يعيد الفلترة والفرز
  /// والتجميع مع كل ضغطة.
  Timer? _qT;

  // ---------- (329) البحث بالصوت ----------
  // نفس المكتبة اللي شاشة الإضافة بتستخدمها (speech_to_text) — مفيش باكدج
  // جديد. المايك مش بيظهر خالص لو المتعرف مش متاح أو الإذن مرفوض.
  final SpeechToText _stt = SpeechToText();
  bool _micOk = false;
  bool _listening = false;

  Future<void> _probeMic() async {
    try {
      final ok = await _stt.initialize(
          onError: (_) {},
          onStatus: (st) {
            if (!mounted) return;
            if (st == 'done' || st == 'notListening') {
              setState(() => _listening = false);
            }
          });
      if (mounted && ok) setState(() => _micOk = true);
    } catch (_) {
      // مفيش متعرف على الجهاز: المايك مايتعرضش
    }
  }

  Future<void> _voice() async {
    if (_listening) {
      await _stt.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    if (!_micOk) return;
    final a = AppScope.of(context);
    setState(() => _listening = true);
    _qfn.requestFocus();
    await _stt.listen(
      localeId: a.tr.isAr ? 'ar_EG' : 'en_US',
      listenOptions: SpeechListenOptions(partialResults: true),
      onResult: (r) {
        final words = r.recognizedWords.trim();
        if (!mounted) return;
        _qT?.cancel();
        _qc.text = words;
        _qc.selection = TextSelection.collapsed(offset: words.length);
        setState(() => _q = words);
        if (r.finalResult) setState(() => _listening = false);
      },
    );
  }

  void _focusSearch() {
    _qfn.requestFocus();
  }

  /// (335) تطبيق فلتر جاي من التقارير: البند + الفترة، وبنشيل أي فلتر
  /// تاني كان شغال عشان النتيجة تبقى هي اللي التقرير بيقولها بالظبط.
  void _applyFocus(LogFocus f) {
    _cat = f.cat;
    _rangeFrom = f.from;
    _rangeTo = f.to;
    _rangeLabel = f.label;
    _period = 'all';
    _monthOnly = null;
    _dayOnly = null;
    _weekSel = '';
  }

  @override
  void initState() {
    super.initState();
    // (329) بنسأل مرة واحدة: لو المتعرف مش موجود المايك مايتعرضش
    WidgetsBinding.instance.addPostFrameCallback((_) => _probeMic());
    // (335) لو السجل اتبني بعد ما التقارير طلبت فلتر، نطبقه من الأول
    final f = ref.read(logFocusProvider);
    if (f != null) _applyFocus(f);
  }

  @override
  void dispose() {
    _qT?.cancel();
    _qc.dispose();
    _qfn.dispose();
    _sc.dispose();
    _stt.cancel();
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

  // (335) فترة جاية من التقارير: ضغطة على بند في التقارير بتفتح السجل
  // مفلتر على البند والفترة اللي التقرير واقف عليها (بما فيها المخصص).
  String _rangeFrom = '';
  String _rangeTo = '';
  String _rangeLabel = '';

  // (255) فلتر اليوم + حبة الشهر (شريط الأسبوع اتشال)
  String? _monthOnly;

  // (330) كارت الأسبوع المدمج: اليوم المختار (فاضي = النهارده)، ومفتاح لكل
  // كارت يوم عشان اختيار يوم يسكرول لعنوانه، وسكرولر القايمة نفسه.
  String _weekSel = '';
  String? _dayOnly;
  int _weekDirection = 1;
  bool _scrollShade = false;
  final ScrollController _sc = ScrollController();
  final Map<String, GlobalKey> _dayKeys = {};

  int _filters() {
    var n = 0;
    if (_w.isNotEmpty) n++;
    if (_cat.isNotEmpty) n++;
    if (_payee.isNotEmpty) n++;
    if (_tag.isNotEmpty) n++;
    if (_period != 'all') n++;
    if (_min.isNotEmpty) n++;
    if (_max.isNotEmpty) n++;
    if (_rangeFrom.isNotEmpty || _rangeTo.isNotEmpty) n++;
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
    if (_monthOnly != null && !x.date.startsWith('$_monthOnly-')) return false;
    if (_dayOnly != null && _dayOnly != x.date) return false;
    final circle = x.extra['gam'] != null;
    if (_f == 'circle' && !circle) return false;
    if (_f == 'expense' && x.type != 'expense') return false;
    if (_f == 'income' && x.type != 'income') return false;
    if (_f == 'other' && (circle || x.type == 'expense' || x.type == 'income'))
      return false;
    if (_w.isNotEmpty && x.w != _w && x.w2 != _w) return false;
    if (_cat.isNotEmpty && x.cat != _cat) return false;
    // (269) التاجر والوسم بقوا جزء من الفلتر
    if (_payee.isNotEmpty && x.payee != _payee) return false;
    if (_tag.isNotEmpty && !x.tags.contains(_tag)) return false;
    final b = _bounds(now);
    if (b.$1.isNotEmpty && x.date.compareTo(b.$1) < 0) return false;
    if (b.$2.isNotEmpty && x.date.compareTo(b.$2) > 0) return false;
    final mn = double.tryParse(_min);
    if (mn != null && x.amt < mn) return false;
    final mx = double.tryParse(_max);
    if (mx != null && x.amt > mx) return false;
    // (335) حدود الفترة: يوم كامل افتراضيًا، أو بالوقت لو المستخدم فعّله
    // (التاريخ بيبقى فيه جزء «Tساعة:دقيقة» ساعتها).
    if (_rangeFrom.isNotEmpty) {
      if (_rangeFrom.contains('T') && x.t > 0) {
        final at = DateTime.fromMillisecondsSinceEpoch(x.t);
        if (at.isBefore(DateTime.parse(_rangeFrom))) return false;
      } else if (x.date.compareTo(_rangeFrom) < 0) {
        return false;
      }
    }
    if (_rangeTo.isNotEmpty) {
      if (_rangeTo.contains('T') && x.t > 0) {
        final at = DateTime.fromMillisecondsSinceEpoch(x.t);
        if (at.isAfter(DateTime.parse(_rangeTo))) return false;
      } else if (x.date.compareTo(_rangeTo) > 0) {
        return false;
      }
    }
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
    final cats = <String>{
      for (final x in d.tx)
        if (x.cat.isNotEmpty) x.cat
    }.toList()
      ..sort();
    // (269) التجار والوسوم اللي اتكتبت فعلًا، عشان الفلتر ما يعرضش حاجة فاضية
    final payees = <String>{
      for (final x in d.tx)
        if (x.payee.isNotEmpty) x.payee
    }.toList()
      ..sort();
    final tags = <String>{for (final x in d.tx) ...x.tags}.toList()..sort();
    // (322) راوت التطبيق بدل showModalBottomSheet: نفس حركة الشيت وبلوره،
    // والنتيجة بترجع زي ما هي (tuple من ٧) عشان الفلتر ما يتغيّرش.
    final r = await showAppSheet<
        (
          String,
          String,
          String,
          String,
          String,
          String,
          String,
          String,
          String
        )>(
      context,
      // (226) شيت الفلتر كان لسه Container مصمت — بقى نفس سطح الشيت الزجاجي.
      GlassSheetSurface(
        child: _FilterSheet(
          wallets: d.wallets,
          cats: cats,
          payees: payees,
          tags: tags,
          init: (
            _w,
            _cat,
            _period,
            _min,
            _max,
            _payee,
            _tag,
            _rangeFrom,
            _rangeTo
          ),
        ),
      ),
    );
    if (!mounted || r == null) return;
    setState(() {
      _w = r.$1;
      _cat = r.$2;
      _period = r.$3;
      _min = r.$4;
      _max = r.$5;
      _payee = r.$6;
      _tag = r.$7;
      _rangeFrom = r.$8;
      _rangeTo = r.$9;
      _rangeLabel = '';
    });
  }

  /// سحب لتحت للتحديث (178): البيانات محلية ومباشرة، فالتحديث بيعيد رسم الصفحة.
  /// (402) نفس سحب الرئيسية: مفيش سيرفر. فلاش للكتابة، مسح الكاشات، والحالة
  /// بتتبعت من تاني فالفلتر والأرقام بيتعاد حسابهم. السبينر بيقعد أقل مدة
  /// آيفون بس، والبيانات مش مستنية.
  Future<void> _refresh() async {
    final work = ref.read(appProvider.notifier).pullRefresh();
    await Future.wait<void>([
      work,
      Future<void>.delayed(Mot.refreshMin),
    ]);
    if (mounted) setState(() {});
  }

  /// (335) نص الحد: يوم، أو يوم ووقت لو الفلتر بالوقت.
  String _whenText(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    final date = longDateIn(d, ref.read(appProvider).settings.lang);
    if (!iso.contains('T')) return date;
    return '$date '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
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
      _rangeFrom = '';
      _rangeTo = '';
      _rangeLabel = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final now = _now;

    // (335) التقارير بتحط طلب هنا وبتودّي على التبويب؛ السجل بيطبقه مرة
    // واحدة لكل طلب ويفضل فلتر عادي يقدر المستخدم يشيله من الشيب.
    ref.listen(logFocusProvider, (prev, next) {
      if (next == null || identical(prev, next)) return;
      setState(() => _applyFocus(next));
    });

    // (289) الفلترة والفرز والتجميع بيتحسبوا مرة واحدة لكل (هوية الحركات +
    // كل فلتر + اليوم). البحث بقى بعد 200ms، فمش بيتحسب مع كل حرف.
    final view = _logView.of((
      d.tx,
      _q,
      _f,
      _dayOnly,
      _monthOnly,
      _w,
      _cat,
      _payee,
      _tag,
      _period,
      _min,
      _max,
      _rangeFrom,
      _rangeTo,
      isoDay(now)
    ), () {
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

    final nf = _filters();
    // (276) مفاتيح الأيام بالترتيب — القايمة الكسولة بتتبني من دي
    final dayKeys = days.keys.toList();

    return ColoredBox(
      color:
          p.brightness == Brightness.light ? const Color(0xFFF2F2F7) : p.page,
      child: Stack(children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onListScroll,
          child: CustomScrollView(
            controller: _sc,
            // (375) الفيزياء من IosScrollBehavior في main.dart.
            slivers: [
              CupertinoSliverRefreshControl(onRefresh: _refresh),
              SliverToBoxAdapter(
                  child: Column(children: [
                Padding(
                  padding:
                      const EdgeInsets.fromLTRB(Sp.x16, Sp.x4, Sp.x16, Sp.x8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // (393) عنوان التاب عقدة عنوان: نفس تسمية التاب، فما
                      // يقدروش يفترقوا.
                      Semantics(
                        header: true,
                        child: Text(t('nav_log'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: Fs.big,
                                height: 1,
                                color: p.text,
                                fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(height: Sp.x8),
                      SizedBox(
                          height: 16,
                          child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: _monthPill(a, now))),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x4, Sp.x16, 0),
                  child: Column(
                    children: [
                      // (329) خانة البحث بقت ظاهرة دايمًا بعرض الشاشة: مايك
                      // (بحث بالصوت) في الأول، وأيقونة الفلتر في الآخر.
                      Container(
                        // (377) ٤٤: العدسة والفلتر والمايك جواه مساحتهم ٤٤.
                        height: 44,
                        decoration: BoxDecoration(
                          color: iosSurfaceOf(p),
                          borderRadius: BorderRadius.circular(Rd.pill),
                          boxShadow: _logSurfaceShadow(p),
                        ),
                        child: Row(
                          children: [
                            // (356) العدسة جوه الشريط في أول الصف (يمين RTL).
                            GestureDetector(
                              key: const ValueKey('log-search-lens'),
                              behavior: HitTestBehavior.opaque,
                              onTap: _focusSearch,
                              child: Padding(
                                // (377) ١٢.٥ فوق وتحت = ٤٤ مع أيقونة ١٩.
                                padding: const EdgeInsets.symmetric(
                                    horizontal: Sp.x12, vertical: 12.5),
                                child: Icon(CupertinoIcons.search,
                                    size: 19,
                                    color: p.mut,
                                    semanticLabel: t('search')),
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _qc,
                                focusNode: _qfn,
                                textInputAction: TextInputAction.search,
                                onChanged: (v) {
                                  setState(() {});
                                  _qT?.cancel();
                                  _qT = Timer(const Duration(milliseconds: 200),
                                      () {
                                    if (mounted) setState(() => _q = v.trim());
                                  });
                                },
                                style: TextStyle(
                                    color: p.text,
                                    fontSize: Fs.bodyS,
                                    height: 1),
                                decoration: InputDecoration(
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                  hintMaxLines: 1,
                                  hintText: t('log_search_hint'),
                                  hintStyle: TextStyle(
                                      color: p.mut,
                                      fontSize: Fs.bodyS,
                                      height: 1),
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            if (_qc.text.isNotEmpty)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  _qT?.cancel();
                                  _qc.clear();
                                  setState(() => _q = '');
                                },
                                child: Padding(
                                    padding: const EdgeInsets.all(Sp.x6),
                                    child: Icon(
                                        CupertinoIcons.clear_circled_solid,
                                        size: 16,
                                        color: p.mut,
                                        semanticLabel: t('clear'))),
                              ),
                            // (356) الفلتر جنب المايك، والمايك أقصى الشمال.
                            GestureDetector(
                              key: const ValueKey('log-filter'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _openFilter(ref.read(appProvider)),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: Sp.x10, vertical: 12.5),
                                child: Icon(CupertinoIcons.slider_horizontal_3,
                                    size: 19,
                                    color: nf > 0 ? a.acc[0] : p.mut,
                                    // (377) اسم الزرار «تصفية»، وعنوان
                                    // الشيت فضل «فلتر متقدم».
                                    semanticLabel: t('a11y_filter')),
                              ),
                            ),
                            if (_micOk)
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _voice,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: Sp.x12, vertical: Sp.x8),
                                  child: Icon(
                                      _listening
                                          ? CupertinoIcons.mic_fill
                                          : CupertinoIcons.mic,
                                      size: 19,
                                      color: _listening ? a.acc[0] : p.mut,
                                      semanticLabel: t('search')),
                                ),
                              )
                            else
                              const SizedBox(width: Sp.x12),
                          ],
                        ),
                      ),
                      if (_activeChips(a, d).isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _activeChips(a, d),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // (331) ترتيب الماكيت: البحث فوق، وبعده كارت الشهر، وبعده
                // كارت الأسبوع، وبعده صف الفلتر السريع.
                _monthSummary(a, d, now),
                Padding(
                  padding:
                      const EdgeInsets.fromLTRB(Sp.x16, Sp.x12, Sp.x16, Sp.x12),
                  child: Column(
                    children: [
                      _weekCard(a, now),
                      const SizedBox(height: Sp.x12),
                      _quickFilter(a),
                    ],
                  ),
                ),
              ])),
              if (list.isEmpty)
                SliverToBoxAdapter(
                    child: Padding(
                  padding: EdgeInsets.only(bottom: dockBottomPad(context)),
                  child: EmptyState(
                      a: a,
                      icon: d.tx.isEmpty
                          ? CupertinoIcons.tray
                          : CupertinoIcons.search,
                      title: d.tx.isEmpty ? t('empty_log') : t('no_match'),
                      settle: d.tx.isEmpty),
                ))
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                      Sp.x16, 0, Sp.x16, dockBottomPad(context)),
                  // (276) قايمة كسولة: كل يوم بيتبني لما يظهر على الشاشة،
                  // مش كل أيام الشهر مرة واحدة قبل أول فريم.
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (c, i) {
                        final k = dayKeys[i];
                        // (330) كارت واحد لكل يوم: الباند والصفوف
                        // و«عرض N كمان» في نفس الكارت.
                        final units = _dayUnits(a, k, days[k]!, cur);
                        final card = _DayCard(
                          key: _dayKeys.putIfAbsent(k, () => GlobalKey()),
                          label: _dayLabel(a, k, now),
                          net: net[k] ?? 0,
                          cur: cur,
                          units: units,
                          previewCount: k == isoDay(now) ? 2 : 1,
                          moreLabel: units.length > (k == isoDay(now) ? 2 : 1)
                              ? _moreRowsLabel(
                                  a, units.length - (k == isoDay(now) ? 2 : 1))
                              : null,
                        );
                        // (251) تدرّج الدخول لأول كام كارت بس — الباقي
                        // من غير أنيميشن عشان ما نعملش controller لكل يوم.
                        return i < 2
                            ? FadeSlideIn(index: i, child: card)
                            : card;
                      },
                      childCount: dayKeys.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 18,
          child: IgnorePointer(
              child: AnimatedOpacity(
            duration:
                noAnim ? Duration.zero : const Duration(milliseconds: 250),
            opacity: _scrollShade ? 1 : 0,
            child: ClipRect(
                child: BackdropFilter(
              filter: ImageFilter.blur(
                  sigmaX: blurScale > 0 ? 12 : 0,
                  sigmaY: blurScale > 0 ? 12 : 0),
              child: ColoredBox(color: p.page.withValues(alpha: .83)),
            )),
          )),
        ),
      ]),
    );
  }

  // (402) صيغ الجمع بقت مفاتيح زي أي نص تاني.
  String _moreRowsLabel(AppScope a, int count) {
    final n = d2a(count);
    final key = count == 1
        ? 'log_more_1'
        : count == 2
            ? 'log_more_2'
            : (count >= 3 && count <= 10)
                ? 'log_more_few'
                : 'log_more_many';
    return a.tr.t(key).replaceFirst('{n}', n);
  }

  Widget _quickFilter(AppScope a) {
    final p = a.pal;
    final entries = [
      ('all', a.tr.t('all'), null),
      ('expense', a.tr.t('log_expenses'), const Color(0xFFE95C55)),
      ('income', a.tr.t('type_income'), const Color(0xFF39BB7D)),
      ('circle', a.tr.t('log_circles'), a.acc[0]),
      ('other', a.tr.t('others'), null),
    ];
    return Container(
      // (377) ٤٤ للشريحة نفسها: المسار ٤٦ والكبسولة جواه بـ١ نقطة حافة.
      height: 46,
      padding: const EdgeInsets.all(1),
      decoration: BoxDecoration(
          color: p.brightness == Brightness.light
              ? const Color(0xFFE8E8ED)
              : p.inp,
          borderRadius: BorderRadius.circular(Rd.pill)),
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth / entries.length;
        return Stack(children: [
          AnimatedPositionedDirectional(
            duration:
                noAnim ? Duration.zero : const Duration(milliseconds: 360),
            curve: const Cubic(.32, .72, 0, 1),
            top: 0,
            bottom: 0,
            width: w,
            start: w * entries.indexWhere((entry) => entry.$1 == _f),
            child: DecoratedBox(
                decoration: BoxDecoration(
                    color: p.panel,
                    borderRadius: BorderRadius.circular(Rd.pill),
                    boxShadow: _logSurfaceShadow(p))),
          ),
          Row(children: [
            for (final (id, label, dot) in entries)
              Expanded(
                  child: Semantics(
                button: true,
                selected: _f == id,
                child: GestureDetector(
                  key: ValueKey('ledger-filter-$id'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _f = id),
                  child: Container(
                    alignment: Alignment.center,
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (dot != null) ...[
                            SizedBox.square(
                                dimension: 9,
                                child: DecoratedBox(
                                    decoration: BoxDecoration(
                                        shape: BoxShape.circle, color: dot))),
                            const SizedBox(width: Sp.x4),
                          ] else if (id == 'other') ...[
                            Icon(CupertinoIcons.gear_alt_fill,
                                size: 12, color: p.mut),
                            const SizedBox(width: Sp.x4),
                          ],
                          Text(label,
                              style: TextStyle(
                                  color: p.text,
                                  fontSize: Fs.small,
                                  height: 1,
                                  fontWeight: _f == id
                                      ? FontWeight.w700
                                      : FontWeight.w500)),
                        ])),
                  ),
                ),
              )),
          ]),
        ]);
      }),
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

  DateTime _weekAnchorDay(DateTime now) => _weekSel.isEmpty
      ? DateTime(now.year, now.month, now.day)
      : DateTime.parse(_weekSel);

  void _shiftWeek(int weeks) {
    final now = _now;
    final d = _weekAnchorDay(now).add(Duration(days: 7 * weeks));
    setState(() {
      _weekSel = isoDay(d);
      _weekDirection = weeks;
      _dayOnly = null;
    });
  }

  void _selectDay(String iso) {
    setState(() {
      _weekSel = iso;
      _dayOnly = _dayOnly == iso ? null : iso;
    });
  }

  Widget _weekCard(AppScope a, DateTime now) {
    final p = a.pal;
    final t = a.tr.t;
    final lang = a.tr.lang;
    final ws = ref.watch(appProvider).settings.weekStart;
    final anchor = _weekAnchorDay(now);
    final start =
        anchor.subtract(Duration(days: (anchor.weekday - ws + 7) % 7));
    final days = [for (var i = 0; i < 7; i++) start.add(Duration(days: i))];
    final sel = isoDay(anchor);

    Widget chev(bool earlier, VoidCallback tap) => TapArea(
          // (377) الاسم اتضاف. المساحة نفسها لسه ٢٩×٢٩: الصف اللي فوق
          // شرايط الأيام ارتفاعه ٢٩، ولو كبّرناه ٤٤ الكارت بيطول ١٥ نقطة
          // وشرايط الأيام تنزل معاه — ده تغيير بصري، فمستني قرار.
          onTap: tap,
          minWidth: 29,
          minHeight: 29,
          label: earlier ? t('a11y_week_prev') : t('a11y_week_next'),
          child: Padding(
            padding: const EdgeInsets.all(Sp.x6),
            // (379) أسهم الأسبوع من نفس قاعدة kit.dart بدل تيرناري محلي.
            child: Icon(
              chevIconOf(context, start: earlier),
              size: 17,
              color: p.mut,
            ),
          ),
        );

    Widget pill(DateTime d) {
      final iso = isoDay(d);
      final on = iso == sel;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          key: ValueKey('ledger-day-$iso'),
          onTap: () => _selectDay(iso),
          child: Container(
            height: on ? 48 : 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? const Color(0xFF267BE9) : p.inp,
              boxShadow: on && p.brightness == Brightness.light
                  ? const [
                      BoxShadow(
                          color: Color(0x55267BE9),
                          blurRadius: 8,
                          offset: Offset(0, 3)),
                    ]
                  : null,
              borderRadius: BorderRadius.circular(Rd.s),
            ),
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(wdNames(lang, short: true)[d.weekday - 1],
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                                fontSize: Fs.cap,
                                height: 1,
                                fontWeight: FontWeight.w600,
                                color: on ? Colors.white : p.mut))),
                    const SizedBox(height: Sp.x2),
                    Text(d2a(d.day),
                        style: TextStyle(
                            fontSize: Fs.body,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: on ? Colors.white : p.text)),
                    const SizedBox(height: Sp.x3),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: on ? Colors.white : Colors.transparent,
                      ),
                    ),
                  ],
                )),
          ),
        ),
      );
    }

    return Container(
      padding:
          const EdgeInsetsDirectional.fromSTEB(Sp.x12, Sp.x6, Sp.x12, Sp.x8),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(Rd.xl),
        boxShadow: _logSurfaceShadow(p),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              chev(true, () => _shiftWeek(-1)),
              Expanded(
                child: Center(
                  child: Text(monthYearIn(anchor.month, anchor.year, lang),
                      maxLines: 1,
                      style: TextStyle(
                          fontSize: Fs.body,
                          height: 1,
                          fontWeight: FontWeight.w700,
                          color: p.text)),
                ),
              ),
              chev(false, () => _shiftWeek(1)),
            ],
          ),
          const SizedBox(height: Sp.x2),
          AnimatedSwitcher(
            duration:
                noAnim ? Duration.zero : const Duration(milliseconds: 200),
            transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                    position: Tween(
                            begin: Offset(_weekDirection * .035, 0),
                            end: Offset.zero)
                        .animate(anim),
                    child: child)),
            child: Row(key: ValueKey(isoDay(start)), children: [
              for (var i = 0; i < days.length; i++) ...[
                if (i > 0) const SizedBox(width: Sp.x14),
                pill(days[i]),
              ],
            ]),
          ),
          if (_dayOnly != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _dayOnly = null),
              child: Padding(
                  padding: const EdgeInsets.only(top: Sp.x8),
                  child: Text(a.tr.t('log_show_all_days'),
                      style: TextStyle(
                          color: a.acc[0],
                          fontSize: Fs.cap,
                          height: 1,
                          fontWeight: FontWeight.w700))),
            ),
        ],
      ),
    );
  }

  /// سكرول القايمة وهي مفتوحة بيقفل الشبكة (بس السحب العمودي بتاع القايمة نفسه).
  bool _onListScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical || n.depth != 0) return false;
    final shaded = n.metrics.pixels > 18;
    if (shaded != _scrollShade) setState(() => _scrollShade = shaded);
    return false;
  }

  /// (329) شرائح الفلاتر الشغالة: كل واحدة ليها × بتطفّي الفلتر بتاعها.
  List<Widget> _activeChips(AppScope a, AppData d) {
    final t = a.tr.t;
    Widget chip(String label, VoidCallback clear, {Key? key}) => Container(
          key: key,
          padding: const EdgeInsetsDirectional.only(
              start: Sp.x10, end: Sp.x6, top: 5, bottom: 5),
          decoration: BoxDecoration(
            color: a.acc[0].withValues(alpha: .14),
            borderRadius: BorderRadius.circular(Rd.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // (335) الفترة ممكن تبقى طويلة (تاريخين + وقت)، فبتقصّر
              // بدل ما تكسر الشيب.
              Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.cap,
                          fontWeight: FontWeight.w700,
                          color: a.acc[0]))),
              const SizedBox(width: Sp.x4),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: clear,
                child: Icon(CupertinoIcons.xmark_circle_fill,
                    size: 15, color: a.acc[0], semanticLabel: t('clear')),
              ),
            ],
          ),
        );
    String wName(String id) {
      for (final w in d.wallets) {
        if (w.id == id) return walletLabel(w.name);
      }
      return id;
    }

    return [
      if (_w.isNotEmpty)
        chip('${t('wallet')}: ${wName(_w)}', () => setState(() => _w = '')),
      if (_cat.isNotEmpty)
        chip('${t('category')}: ${catLabel(_cat)}',
            () => setState(() => _cat = ''),
            key: const ValueKey('log-chip-cat')),
      // (335) الفترة الجاية من التقارير بتظهر كفلتر شغال ويتشال بضغطة
      if (_rangeFrom.isNotEmpty || _rangeTo.isNotEmpty)
        chip(
            _rangeLabel.isNotEmpty
                ? _rangeLabel
                : '${_rangeFrom.isEmpty ? t('log_any_day') : _whenText(_rangeFrom)}'
                    ' – ${_rangeTo.isEmpty ? t('log_any_day') : _whenText(_rangeTo)}',
            key: const ValueKey('log-chip-range'),
            () => setState(() {
                  _rangeFrom = '';
                  _rangeTo = '';
                  _rangeLabel = '';
                })),
      if (_payee.isNotEmpty)
        chip('${t('payee')}: $_payee', () => setState(() => _payee = '')),
      if (_tag.isNotEmpty)
        chip('${t('tags')}: $_tag', () => setState(() => _tag = '')),
      if (_min.isNotEmpty || _max.isNotEmpty)
        chip(
            '${t('log_min')}: ${_min.isEmpty ? '—' : _min} · ${t('log_max')}: ${_max.isEmpty ? '—' : _max}',
            () => setState(() {
                  _min = '';
                  _max = '';
                })),
      // 'all' هو الافتراضي، فمش بيتعرض كفلتر شغال
      if (_period.isNotEmpty && _period != 'all')
        chip(t('log_period'), () => setState(() => _period = 'all')),
      if ([_w, _cat, _payee, _tag, _min, _max, _rangeFrom]
                  .where((x) => x.isNotEmpty)
                  .length +
              (_period != 'all' ? 1 : 0) >
          1)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _clearFilters();
            setState(() {});
          },
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: Sp.x10, vertical: 5),
            decoration: BoxDecoration(
              color: a.pal.text.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(Rd.pill),
            ),
            child: Text(t('clear'),
                style: TextStyle(
                    fontSize: Fs.cap,
                    fontWeight: FontWeight.w700,
                    color: a.pal.text)),
          ),
        ),
    ];
  }

  /// (329) كارت ملخص الشهر: صافي الشهر + عدد العمليات + حلقة + وسوم
  /// المصروفات/الدخل. الأرقام من بيانات الشهر نفسه.
  Widget _monthSummary(AppScope a, AppData d, DateTime now) {
    final p = a.pal;
    final dark = p.text.computeLuminance() > .5;
    final s = d.settings;
    final m = _displayMonth(now);
    final r = _monthOnly == null
        ? reportRange('m', 0, s.startDay, now, s.lang)
        : customReportRange(DateTime(m.year, m.month),
            DateTime(m.year, m.month + 1, 0), s.lang);
    final L = inRange(d.tx, r);
    final sm = sumsOf(L);
    final cur = s.cur;
    final expense = sm.expense.toDouble();
    final income = sm.income.toDouble();
    Widget legend(Color c, Color ink, String label, num v, String sign) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
              const SizedBox(width: Sp.x4),
              Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.cap, height: 1, color: p.text))),
            ]),
            Padding(
                padding:
                    const EdgeInsetsDirectional.only(start: Sp.x10, top: Sp.x3),
                // (402) الرقم بيكتب نفسه لما يتغيّر، مش مع كل rebuild.
                child: AnimNum(
                    value: v,
                    builder: (c, av) => Text(
                        '${signedNum(av.round(), sign == '-' ? -1 : 1)} $cur',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: Fs.small,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: ink)))),
          ],
        );
    return Container(
      margin: const EdgeInsets.fromLTRB(Sp.x16, Sp.x16, Sp.x16, 0),
      constraints: const BoxConstraints(minHeight: 83),
      padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x12, Sp.x14, Sp.x12),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(Rd.xl),
        boxShadow: _logSurfaceShadow(p),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.tr.t('log_net_month'),
                    style: TextStyle(
                        fontSize: Fs.p12_5,
                        height: 1,
                        fontWeight: FontWeight.w600,
                        color: p.mut)),
                const SizedBox(height: Sp.x6),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Flexible(
                      child: Text('${fmtNum(sm.bal.round())} $cur',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: Fs.titleL,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              color: sm.bal < 0
                                  ? _logExpenseInk(p)
                                  : incText(p)))),
                  const SizedBox(width: Sp.x6),
                  Icon(
                      sm.bal < 0
                          ? CupertinoIcons.arrow_up_right
                          : CupertinoIcons.arrow_down_right,
                      size: 17,
                      color: sm.bal < 0 ? _logExpenseInk(p) : incText(p)),
                ]),
                const SizedBox(height: Sp.x6),
                // (331) سنة الشهر في الحبة فوق خلاص، فالسطر بيعرض الشهر بس
                // عشان يفضل سطر واحد عند 393.
                Text(
                    a.tr
                        .t('log_ops_month')
                        .replaceFirst('{n}', d2a(L.length))
                        .replaceFirst('{w}', opsWord(a.tr.isAr, L.length))
                        .replaceFirst(
                            '{m}',
                            r.s.year == now.year
                                ? monthNames(a.tr.lang)[r.s.month - 1]
                                : r.label),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: Fs.p11_5, height: 1, color: p.mut)),
              ],
            ),
          ),
          Container(
            width: .5,
            height: 54,
            margin: const EdgeInsets.symmetric(horizontal: Sp.x10),
            color: dark ? p.line : kSepLine,
          ),
          Expanded(
              child: Row(
            children: [
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  legend(const Color(0xFFFF3B30), _logExpenseInk(p),
                      a.tr.t('log_expenses'), sm.expense, '-'),
                  const SizedBox(height: Sp.x6),
                  legend(const Color(0xFF34C759), incText(p),
                      a.tr.t('type_income'), sm.income, '+'),
                ],
              )),
              const SizedBox(width: Sp.x4),
              SizedBox(
                width: 55,
                height: 55,
                child: CustomPaint(painter: _LogRing(expense, income)),
              ),
            ],
          )),
        ],
      ),
    );
  }

  DateTime _displayMonth(DateTime now) =>
      _monthOnly == null ? now : DateTime.parse('$_monthOnly-01');

  /// (379) نفس منتقي التاريخ اللي في التقارير — مكوّن واحد مش نسخة.
  /// شهر واحد = فلتر الشهر، وفترة مخصصة = حدود الفترة.
  Future<void> _pickMonth(DateTime now) async {
    final m = _displayMonth(now);
    final pick = await showAppSheet<ReportPick>(
        context,
        ReportRangeSheet(
          initial: DateTimeRange(
              start: DateTime(m.year, m.month, 1),
              end: DateTime(m.year, m.month + 1, 0)),
          initialMonth: m,
        ),
        compact: true);
    if (!mounted || pick == null) return;
    setState(() {
      _dayOnly = null;
      if (pick.month != null) {
        final mm = pick.month!;
        _monthOnly = '${mm.year.toString().padLeft(4, '0')}-'
            '${mm.month.toString().padLeft(2, '0')}';
        _rangeFrom = '';
        _rangeTo = '';
        _rangeLabel = '';
        _weekSel = '$_monthOnly-01';
      } else if (pick.range != null) {
        final r = pick.range!;
        _monthOnly = null;
        _rangeFrom = isoDay(r.start);
        _rangeTo = isoDay(r.end);
        _rangeLabel = '${isoDay(r.start)} → ${isoDay(r.end)}';
        _weekSel = '';
      }
    });
  }

  Widget _monthPill(AppScope a, DateTime now) {
    final m = _displayMonth(now);
    // (377) مساحة الدوس ٤٤ والنص زي ما هو.
    return TapArea(
      key: const ValueKey('ledger-month-picker'),
      onTap: () => _pickMonth(now),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
            child: Text(monthYearIn(m.month, m.year, a.tr.lang),
                style: TextStyle(
                    fontSize: Fs.small,
                    height: 1,
                    fontWeight: FontWeight.w600,
                    color: a.pal.mut),
                maxLines: 1,
                overflow: TextOverflow.ellipsis)),
        const SizedBox(width: Sp.x4),
        Icon(CupertinoIcons.chevron_down, size: 9, color: a.pal.mut),
      ]),
    );
  }

  /// (331) وقت العملية «8:15 م» — t مخزّن بالملي ثانية.
  String _timeOf(AppScope a, Tx x) => clockLabel(x.t, ar: a.tr.isAr);

  /// (330) عنوان اليوم زي الموك: «اليوم — الجمعة، ٣ ديسمبر»، «أمس — الخميس،
  /// ٢ ديسمبر»، وبعد كده «الخميس، ١٠ ديسمبر». مفيش تاريخ ISO على الشاشة.
  String _dayLabel(AppScope a, String iso, DateTime now) {
    final d = DateTime.parse(iso);
    final lang = a.tr.lang;
    final wd = wdNames(lang)[d.weekday - 1];
    final mo = monthNames(lang)[d.month - 1];
    final date = d.year == now.year
        ? '${d2a(d.day)} $mo'
        : '${d2a(d.day)} $mo ${d2a(d.year)}';
    final full = '$wd${a.tr.isAr ? '، ' : ', '}$date';
    if (iso == isoDay(now)) return '${a.tr.t('log_today')} — $full';
    if (iso == isoDay(now.subtract(const Duration(days: 1)))) {
      return '${a.tr.t('log_yesterday')} — $full';
    }
    return a.tr.isAr ? '${d2a(d.day)} $mo ${d2a(d.year)}' : full;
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
        // (402) السطر الجديد بيفتح مكانه وينزل فيه؛ المفتاح بالمعرّف عشان
        // حالة الحركة تفضل مع السطر نفسه.
        units.add(RowDrop(
          key: ValueKey('log|${g.first.id}'),
          txId: g.first.id,
          child: _row(a, g.first, cur),
        ));
        continue;
      }
      final f = g.first;
      final sign = signOf(f.type);
      final sum = netOf(g);
      units.add(RowDrop(
        key: ValueKey('log|${f.id}'),
        txId: f.id,
        child: _TxGroupRow(
        key: ValueKey('$day|$k'),
        icon: catIcon(f.cat),
        color: typeColor(f.type),
        title: f.note.trim(),
        sub:
            '${f.cat.isNotEmpty ? '${catLabel(f.cat)} - ' : ''}${a.tr.isAr ? arCount(g.length, 'عملية', 'عمليتين', 'عمليات', 'عملية') : t('log_grp_n').replaceFirst('{n}', d2a(g.length))}',
        badge: 'x${d2a(g.length)}',
        amount: '${signedNum(sum, sign)} $cur',
        amountColor: sign > 0 ? incText(p) : expText(p),
        children: [for (final x in g) _row(a, x, cur)],
      )));
    }
    // (330) الصفوف بترجع من غير أي صدفة: كارت اليوم هو اللي بيملك الكارت
    // والفواصل وصف «عرض N كمان».
    return units;
  }

  /// (283) السطر التاني في صف السجل: الملاحظة أو النوع، ومعاها القيمة
  /// بالعملة الأساسية لو العملية بعملة تانية، أو «بدون سعر» لو مفيش سعر.
  String _subOf(AppScope a, Tx x, String cur) {
    final base = x.note.isNotEmpty ? x.note : a.tr.t('type_${x.type}');
    final b = baseLabel(x, cur);
    if (b != null) return '$base · $b';
    if (x.cur.isNotEmpty && x.amtBase == null)
      return '$base · ${a.tr.t('no_rate')}';
    final wallets = ref.read(appProvider).wallets;
    String nameOf(String? id) {
      for (final wallet in wallets) {
        if (wallet.id == id) return walletLabel(wallet.name, a.tr.lang);
      }
      return '';
    }

    final from = nameOf(x.w);
    final to = nameOf(x.w2);
    if (x.type == 'transfer' && from.isNotEmpty && to.isNotEmpty) {
      return '$from ${a.tr.isAr ? '←' : '→'} $to';
    }
    return from.isEmpty ? base : '$base · $from';
  }

  String _logAmount(num amount) {
    final value = fmtNum(amount.abs());
    return amount == amount.truncate() ? '$value.${d2a(0)}${d2a(0)}' : value;
  }

  Widget _row(AppScope a, Tx x, String cur) {
    final p = a.pal;
    final sign = signOf(x.type);
    final col = switch (x.cat) {
      kCatFood => const Color(0xFFF2A33D),
      kCatTransport => const Color(0xFF398AD6),
      _ => x.type == 'transfer' ? const Color(0xFF26AEB7) : typeColor(x.type),
    };
    final title = x.type == 'transfer'
        ? (x.note.trim().isEmpty ? a.tr.t('type_transfer') : x.note.trim())
        : x.cat.isNotEmpty
            ? catLabel(x.cat)
            : a.tr.t('type_${x.type}');
    // (186) المحتوى بيتبنى من نفس الدالة للصف وللبريفيو: البريفيو بيتبنى
    // طازة وقت الفتح، فالأرقام بتتبع اختيار شكل الأرقام الحالي دايمًا.
    // خلفية معتمة بنفس لون القروب: البريفيو بياخد الصف لوحده من غير القروب.
    // (224) الزجاج شغال = مفيش خلفية للبريفيو: اللوح نفسه هو الخلفية، ولون
    // p.panel المصمت كان هيقفل العدسة ويخلي نص الكارت ورق ونصه زجاج.
    // (233) قائمة صف المعاملة قايمة ضغط مطوّل، فباقية زجاج مع kGlassMenus.
    final glassOn = kGlassMenus && glassUiOn(context);
    // (330) خلفية الصف = سطح الكارت بالظبط، عشان الكشف تحت الصف يختفي
    // لما الصف مقفول ويبان بس وهو مسحوب.
    Widget content({bool bg = true}) => Container(
          color: bg ? iosSurfaceOf(p) : Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Sp.x14, vertical: Sp.x10),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: col.withValues(alpha: .18),
                    shape: BoxShape.circle,
                  ),
                  child: switch ((x.type, x.cat)) {
                    ('transfer', _) => Icon(
                        CupertinoIcons.arrow_right_arrow_left,
                        size: 18,
                        color: col),
                    (_, kCatTransport) =>
                      Icon(CupertinoIcons.bus, size: 19, color: col),
                    (_, kCatFood) =>
                      const AppIcon.raw(_logBurgerArt, size: 21, filled: true),
                    _ => Text(catIcon(x.cat),
                        style: const TextStyle(fontSize: Fs.title, height: 1)),
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _hlText(
                          title,
                          _q,
                          TextStyle(
                              fontSize: Fs.body,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              color: p.text),
                          a.acc[0],
                          maxLines: 1),
                      const SizedBox(height: Sp.x4),
                      _hlText(
                          _subOf(a, x, cur),
                          _q,
                          TextStyle(
                              fontSize: Fs.small, height: 1, color: p.mut),
                          a.acc[0],
                          maxLines: 1),
                      // (331) وسوم العملية زي الموك
                      if (x.tags.isNotEmpty) ...[
                        const SizedBox(height: Sp.x4),
                        Wrap(
                          spacing: Sp.x4,
                          runSpacing: Sp.x4,
                          children: [
                            for (final g in x.tags.take(3))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: Sp.x6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: p.inp,
                                  borderRadius: BorderRadius.circular(Rd.xs),
                                ),
                                child: Text(g,
                                    style: TextStyle(
                                        fontSize: Fs.p10_5,
                                        height: 1,
                                        color: p.mut)),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: Sp.x8),
                // (331) المبلغ وفوقه الوقت، وبعده سهم الصف على أقصى الشمال
                ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 113),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          // (402) الإشارة والأرقام في جزيرة واحدة؛ الشكل
                          // (‎.00) زي ما هو من _logAmount.
                          '${d2a('\u200E${sign > 0 ? '+' : '-'}${_logAmount(x.amt)}')} '
                          '${x.cur.isEmpty ? cur : x.cur}',
                          textDirection: TextDirection.ltr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: Fs.body,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              color: sign > 0 ? incText(p) : _logExpenseInk(p)),
                        ),
                        if (x.t > 0) ...[
                          const SizedBox(height: Sp.x2),
                          Text(_timeOf(a, x),
                              style: TextStyle(
                                  fontSize: Fs.cap, height: 1, color: p.mut)),
                        ],
                      ],
                    )),
                // (402) مفيش شيفرون على صف عملية: صف الرئيسية بيفتح نفس
                // التفاصيل ومن غير شيفرون، والقاعدة واحدة في الشاشتين.
                // الشيفرون لسه على الصفوف اللي بتفتح شاشة (الضبط والتقارير).
              ],
            ),
          ),
        );
    // (186) قائمة سياق مخصصة بدل CupertinoContextMenu: كارت واحد متصل
    // (بريفيو + أفعال من غير فاصل ولا فراغ)، جنب الصف نفسه.
    final child = Builder(
      builder: (rowCtx) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        // (402) الدوس بيفتح تفاصيل العملية، والضغط المطوّل بيسيب القايمة.
        onTap: () => openTxDetail(rowCtx, x, cur),
        onLongPress: () {
          final rb = rowCtx.findRenderObject();
          final rect =
              rb is RenderBox ? rb.localToGlobal(Offset.zero) & rb.size : null;
          _txMenu(a, x, cur, content(bg: !glassOn), rect, glassOn);
        },
        child: content(),
      ),
    );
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
      duplicateAction: _SwipeAction(
          icon: CupertinoIcons.plus_square_on_square,
          label: a.tr.t('duplicate'),
          color: const Color(0xFFA85D15),
          onTap: () => duplicateTx(ref, x)),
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
      AppScope a, Tx x, String cur, Widget preview, Rect? rect, bool glassOn) {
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
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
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
                Divider(
                    height: 1, thickness: 1, color: glassDivider(p, glassOn)),
                _mi(p, t('edit'), CupertinoIcons.pencil, () {
                  Navigator.pop(ctx);
                  showTxEdit(context, x, cur: cur);
                }),
                Divider(
                    height: 1, thickness: 1, color: glassDivider(p, glassOn)),
                _mi(p, t('duplicate'), CupertinoIcons.plus_square_on_square,
                    () {
                  Navigator.pop(ctx);
                  duplicateTx(ref, x);
                }),
                Divider(
                    height: 1, thickness: 1, color: glassDivider(p, glassOn)),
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
          Positioned(left: rect.left, top: top, width: rect.width, child: card),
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
                  child: ClipRect(
                    child: BackdropFilter(
                      enabled: t > 0,
                      filter: ImageFilter.blur(
                          sigmaX: 8 * amt * t, sigmaY: 8 * amt * t),
                      child: const SizedBox.expand(),
                    ),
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
          padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: 13),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: Fs.bodyL,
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
  final (
    String,
    String,
    String,
    String,
    String,
    String,
    String,
    String,
    String
  ) init;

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
  // (335) الفترة: من/إلى. «T» في النص معناها إن الفلتر بالوقت مش يوم كامل.
  late String _from = widget.init.$8;
  late String _to = widget.init.$9;

  /// (335) مفتاح «بالوقت» حالته مستقلة عن النص، عشان يقدر يتفعّل قبل ما
  /// المستخدم يختار أي تاريخ.
  late bool _withTime =
      widget.init.$8.contains('T') || widget.init.$9.contains('T');
  late final TextEditingController _minC =
      TextEditingController(text: widget.init.$4);
  late final TextEditingController _maxC =
      TextEditingController(text: widget.init.$5);

  /// (356) صف التاريخ اللي عجلته مفتوحة: 0 = «من»، 1 = «إلى»، null = مقفولة.
  int? _wheelFor;

  @override
  void dispose() {
    _minC.dispose();
    _maxC.dispose();
    super.dispose();
  }

  // (356) شيت الفلتر المجمّع: تلات مجموعات (العملية، الفترة، المبلغ)، مقبض
  // واحد من `_HalfSheet` بس، «تمام/مسح» فوق، وعجلة التاريخ بتفتح تحت صف
  // «من»/«إلى» نفسه بدل شيت تاني. القيم التسعة و«بالوقت» زي ما هي بالحرف.
  void _reset() => setState(() {
        _w = '';
        _cat = '';
        _payee = '';
        _tag = '';
        _period = 'all';
        _minC.clear();
        _maxC.clear();
        _from = '';
        _to = '';
        _withTime = false;
        _wheelFor = null;
      });

  void _apply() => Navigator.pop(context, (
        _w,
        _cat,
        _period,
        _minC.text.trim(),
        _maxC.text.trim(),
        _payee,
        _tag,
        // لو «بالوقت» شغال لازم الحدين يبقوا بنفس الشكل
        _withTime && _from.isNotEmpty && !_from.contains('T')
            ? '${_from}T00:00'
            : _from,
        _withTime && _to.isNotEmpty && !_to.contains('T') ? '${_to}T23:59' : _to
      ));

  Future<void> _pick<T>(String title, List<IosSelectItem<T>> items, T current,
      ValueChanged<T> set) async {
    final r = await showIosSelect<T>(context,
        title: title, items: items, current: current);
    if (!mounted || r == null) return;
    setState(() => set(r.$1));
  }

  static String _isoDay(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// (356) العجلة بترجع يوم بس؛ جزء الوقت بيتغيّر من عجلة الوقت اللي تحتها.
  void _setDay(bool start, DateTime d) {
    final cur = start ? _from : _to;
    final out =
        cur.contains('T') ? '${_isoDay(d)}T${cur.substring(11)}' : _isoDay(d);
    if (start) {
      _from = out;
    } else {
      _to = out;
    }
  }

  void _setTime(bool start, DateTime d) {
    final cur = start ? _from : _to;
    final day = cur.isEmpty
        ? _isoDay(d)
        : (cur.contains('T') ? cur.substring(0, 10) : cur);
    final out = '${day}T${d.hour.toString().padLeft(2, '0')}:'
        '${d.minute.toString().padLeft(2, '0')}';
    if (start) {
      _from = out;
    } else {
      _to = out;
    }
  }

  Widget _amt(AppScope a, TextEditingController c, String hint) {
    final p = a.pal;
    return Expanded(
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: Sp.x12),
        decoration: BoxDecoration(
          color: p.text.withValues(alpha: .07),
          borderRadius: BorderRadius.circular(Rd.s),
        ),
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(color: p.text, fontSize: Fs.body),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: p.mut, fontSize: Fs.bodyS),
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 11),
          ),
        ),
      ),
    );
  }

  Widget _groupTitle(AppScope a, String s) => Padding(
        padding:
            const EdgeInsetsDirectional.only(start: 10, top: 12, bottom: 4),
        child: Text(s,
            style: TextStyle(
                fontSize: Fs.small,
                fontWeight: FontWeight.w600,
                color: a.pal.mut)),
      );

  Widget _card(AppScope a, List<Widget> rows) => DecoratedBox(
        decoration: BoxDecoration(
          color: iosSurfaceOf(a.pal),
          borderRadius: BorderRadius.circular(Rd.m),
        ),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                  height: 1,
                  thickness: .5,
                  indent: 14,
                  endIndent: 14,
                  color: a.pal.line.withValues(alpha: .5)),
            rows[i],
          ],
        ]),
      );

  Widget _row(AppScope a, String name, String value,
          {VoidCallback? onTap, bool active = false, Widget? trailing}) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
            child: Row(children: [
              Text(name,
                  style: TextStyle(
                      fontSize: Fs.body,
                      fontWeight: FontWeight.w600,
                      color: a.pal.text)),
              const Spacer(),
              if (trailing != null)
                trailing
              else ...[
                Flexible(
                  child: Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.bodyS,
                          color: active ? a.acc[0] : a.pal.mut)),
                ),
                if (onTap != null) ...[
                  const SizedBox(width: Sp.x8),
                  chev(context, size: 12),
                ],
              ],
            ]),
          ),
        ),
      );

  /// صف «من»/«إلى» + عجلة التاريخ تحته (وعجلة الوقت كمان لو «بالوقت» شغال).
  Widget _bound(AppScope a, {required bool start}) {
    final t = a.tr.t;
    final p = a.pal;
    final v = start ? _from : _to;
    final text = v.isEmpty
        ? t('log_any_day')
        : (v.contains('T') ? '${v.substring(0, 10)} ${v.substring(11)}' : v);
    final open = _wheelFor == (start ? 0 : 1);
    final base = DateTime.tryParse(v) ?? DateTime.now();
    // (356) العجلة يوم بس، فحدودها بتتقارن باليوم: لو الطرف التاني فيه وقت
    // (14:00) واخترنا نفس اليوم للطرف ده، Cupertino بيرفض البداية قبل الحد.
    final otherRaw = DateTime.tryParse(start ? _to : _from);
    final other = otherRaw == null
        ? null
        : DateTime(otherRaw.year, otherRaw.month, otherRaw.day);
    return Column(children: [
      GestureDetector(
        key: ValueKey(start ? 'log-range-from' : 'log-range-to'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _wheelFor = open ? null : (start ? 0 : 1)),
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
            child: Row(children: [
              Text(t(start ? 'from' : 'to'),
                  style: TextStyle(
                      fontSize: Fs.body,
                      fontWeight: FontWeight.w600,
                      color: p.text)),
              const Spacer(),
              Flexible(
                child: Text(text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: Fs.bodyS, color: open ? a.acc[0] : p.mut)),
              ),
              if (v.isNotEmpty)
                GestureDetector(
                  key: ValueKey(start ? 'log-range-from-x' : 'log-range-to-x'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() {
                    if (start) {
                      _from = '';
                    } else {
                      _to = '';
                    }
                    _wheelFor = null;
                  }),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
                    child: Icon(CupertinoIcons.xmark_circle_fill,
                        size: 15, color: p.mut),
                  ),
                ),
              const SizedBox(width: Sp.x4),
              chev(context, size: 12),
            ]),
          ),
        ),
      ),
      if (open) ...[
        SizedBox(
          height: 216,
          child: CupertinoDatePicker(
            key: ValueKey(start ? 'log-wheel-from' : 'log-wheel-to'),
            mode: CupertinoDatePickerMode.date,
            dateOrder: DatePickerDateOrder.dmy,
            initialDateTime: base,
            minimumDate: start ? null : other,
            maximumDate: start ? other : null,
            onDateTimeChanged: (d) => setState(() => _setDay(start, d)),
          ),
        ),
        if (_withTime)
          SizedBox(
            height: 216,
            child: CupertinoDatePicker(
              key: ValueKey(start ? 'log-time-from' : 'log-time-to'),
              mode: CupertinoDatePickerMode.time,
              initialDateTime: DateTime(
                  2000,
                  1,
                  1,
                  v.contains('T') ? base.hour : (start ? 0 : 23),
                  v.contains('T') ? base.minute : (start ? 0 : 59)),
              onDateTimeChanged: (d) => setState(() => _setTime(start, d)),
            ),
          ),
      ],
    ]);
  }

  String _walletLabel(String Function(String) t) {
    for (final w in widget.wallets) {
      if (w.id == _w) return '${w.ico} ${walletLabel(w.name)}';
    }
    return t('all');
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x10, Sp.x18, Sp.x24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // (356) المقبض اللي فوق جاي من `_HalfSheet` — مش بنحط مقبض تاني هنا.
          SizedBox(
            height: 44,
            child: Stack(alignment: Alignment.center, children: [
              Text(t('log_filter'),
                  style: TextStyle(
                      fontSize: Fs.title,
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                child: GestureDetector(
                  key: const ValueKey('log-filter-reset'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _reset,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Sp.x6),
                    child: Center(
                      child: Text(t('clear'),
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
                  key: const ValueKey('log-filter-apply'),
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
          _groupTitle(a, t('tx_detail')),
          _card(a, [
            _row(a, t('wallet'), _walletLabel(t), onTap: () {
              _pick<String>(
                  t('wallet'),
                  [
                    IosSelectItem('', t('all')),
                    for (final w in widget.wallets)
                      IosSelectItem(w.id, '${w.ico} ${walletLabel(w.name)}'),
                  ],
                  widget.wallets.any((w) => w.id == _w) ? _w : '',
                  (v) => _w = v);
            }),
            _row(a, t('category'),
                _cat.isEmpty ? t('all') : '${catIcon(_cat)} ${catLabel(_cat)}',
                onTap: () {
              _pick<String>(
                  t('category'),
                  [
                    IosSelectItem('', t('all')),
                    for (final c in widget.cats)
                      IosSelectItem(c, '${catIcon(c)} ${catLabel(c)}'),
                  ],
                  widget.cats.contains(_cat) ? _cat : '',
                  (v) => _cat = v);
            }),
            if (widget.payees.isNotEmpty)
              _row(a, t('payee'), _payee.isEmpty ? t('all') : _payee,
                  onTap: () {
                _pick<String>(
                    t('payee'),
                    [
                      IosSelectItem('', t('all')),
                      for (final v in widget.payees) IosSelectItem(v, v),
                    ],
                    widget.payees.contains(_payee) ? _payee : '',
                    (v) => _payee = v);
              }),
            if (widget.tags.isNotEmpty)
              _row(a, t('tags'), _tag.isEmpty ? t('all') : _tag, onTap: () {
                _pick<String>(
                    t('tags'),
                    [
                      IosSelectItem('', t('all')),
                      for (final v in widget.tags) IosSelectItem(v, v),
                    ],
                    widget.tags.contains(_tag) ? _tag : '',
                    (v) => _tag = v);
              }),
          ]),
          _groupTitle(a, t('log_period')),
          _card(a, [
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(Sp.x10, Sp.x10, Sp.x10, Sp.x10),
              child: Seg2<String>(
                value: _period,
                onChanged: (v) => setState(() => _period = v),
                items: [
                  ('all', t('log_p_all')),
                  ('month', t('log_p_month')),
                  ('last', t('log_p_last')),
                  ('week', t('log_p_week')),
                ],
              ),
            ),
            _bound(a, start: true),
            _bound(a, start: false),
            GestureDetector(
              key: const ValueKey('log-range-timed'),
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() {
                _withTime = !_withTime;
                if (!_withTime) {
                  _from = _from.isEmpty ? '' : _from.substring(0, 10);
                  _to = _to.isEmpty ? '' : _to.substring(0, 10);
                }
              }),
              child: _row(a, t('log_with_time'), '',
                  trailing: CupertinoSwitch(
                    value: _withTime,
                    onChanged: (v) => setState(() {
                      _withTime = v;
                      if (!_withTime) {
                        _from = _from.isEmpty ? '' : _from.substring(0, 10);
                        _to = _to.isEmpty ? '' : _to.substring(0, 10);
                      }
                    }),
                  )),
            ),
          ]),
          _groupTitle(a, t('amount')),
          _card(a, [
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x12, Sp.x8, Sp.x12, Sp.x8),
              child: Row(
                children: [
                  _amt(a, _minC, t('log_min')),
                  const SizedBox(width: 10),
                  _amt(a, _maxC, t('log_max')),
                ],
              ),
            ),
          ]),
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
/// (330) كارت اليوم: باند ملوّن فوقه عنوان اليوم على اليمين وصافي اليوم على
/// الشمال، وتحته صفوف اليوم في نفس الكارت بفواصل مزاحة، وآخر صف «عرض N كمان»
/// بيفتح باقي اليوم. قبل كده كان كل صف كارت لوحده والستاك بيبان وراه.
class _DayCard extends StatefulWidget {
  final String label;
  final String cur;
  final num net;
  final List<Widget> units;
  final String? moreLabel;
  final int previewCount;
  const _DayCard({
    super.key,
    required this.label,
    required this.cur,
    required this.net,
    required this.units,
    this.moreLabel,
    required this.previewCount,
  });

  @override
  State<_DayCard> createState() => _DayCardState();
}

class _DayCardState extends State<_DayCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final dark = p.text.computeLuminance() > .5;
    final many = widget.units.length > widget.previewCount;
    final shown =
        _open ? widget.units : widget.units.take(widget.previewCount).toList();

    final rows = <Widget>[];
    for (var i = 0; i < shown.length; i++) {
      if (i > 0) {
        // فاصل مزاح من جهة الأيقونة زي قوايم iOS
        rows.add(Container(
          height: .5,
          margin: const EdgeInsetsDirectional.only(start: Sp.x14, end: 34),
          color: dark ? p.line : kSepLine,
        ));
      }
      rows.add(shown[i]);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: Sp.x12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(Rd.xl),
        boxShadow: _logSurfaceShadow(p),
      ),
      child: _logAnimatedSize(
          duration: const Duration(milliseconds: 340),
          curve: const Cubic(.32, .72, 0, 1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // باند اليوم
              Container(
                color: dark ? p.inp : const Color(0xFFF6F6F8),
                padding: const EdgeInsetsDirectional.fromSTEB(
                    Sp.x14, Sp.x8, Sp.x14, Sp.x8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: Fs.small,
                              height: 1,
                              fontWeight: FontWeight.w600,
                              color: p.text)),
                    ),
                    const SizedBox(width: Sp.x8),
                    AnimNum(
                        value: widget.net,
                        builder: (c, av) => Text(
                            '${fmtNum(av.round())} ${widget.cur}',
                            style: TextStyle(
                                fontSize: Fs.small,
                                height: 1,
                                fontWeight: FontWeight.w700,
                                color: widget.net >= 0
                                    ? incText(p)
                                    : _logExpenseInk(p)))),
                  ],
                ),
              ),
              Container(height: .5, color: p.line),
              ...rows,
              if (many) ...[
                Container(height: .5, color: dark ? p.line : kSepLine),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _open = !_open),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Sp.x14, vertical: Sp.x8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Icon(
                            _open
                                ? CupertinoIcons.chevron_up
                                : CupertinoIcons.chevron_down,
                            size: 13,
                            color: p.mut),
                        if (!_open) ...[
                          const SizedBox(width: Sp.x6),
                          Flexible(
                            child: Text(widget.moreLabel ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: Fs.small,
                                    height: 1,
                                    fontWeight: FontWeight.w600,
                                    color: p.mut)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          )),
    );
  }
}

class _SwipeReveal extends StatefulWidget {
  final Widget child;
  final _SwipeAction leftAction; // حذف — يتكشّف بالسحب لليمين
  final _SwipeAction duplicateAction;
  final _SwipeAction rightAction; // تعديل — يتكشّف بالسحب للشمال
  static const double actionWidth = 104;
  const _SwipeReveal({
    super.key,
    required this.child,
    required this.leftAction,
    required this.rightAction,
    required this.duplicateAction,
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
  static const double _binW = 104; // عرض الكشف على ناحية الحذف
  static const double _binD = 48; // قطر دايرة السلة
  double _dx = 0; // إزاحة المحتوى بالبكسل: موجب = كشف السلة
  bool _deleting = false;
  bool _gone = false;
  late final AnimationController _ac = AnimationController(
      vsync: this,
      duration: noAnim ? Duration.zero : const Duration(milliseconds: 320));
  // 350 مللي: الغطا يفتح ← الصف يدخل ← الغطا يقفل
  late final AnimationController _dc = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void dispose() {
    _ac.dispose();
    _dc.dispose();
    super.dispose();
  }

  double get _wL => _binW;
  double get _wR => _SwipeReveal.actionWidth;

  VoidCallback? _settleListener;

  void _settle(double target) {
    _ac.stop();
    final old = _settleListener;
    if (old != null) _ac.removeListener(old);
    final anim = Tween<double>(begin: _dx, end: target)
        .chain(CurveTween(curve: const Cubic(.32, .72, 0, 1)));
    void move() {
      if (mounted) setState(() => _dx = anim.evaluate(_ac));
    }

    _settleListener = move;
    _ac.addListener(move);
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
            padding: const EdgeInsets.symmetric(
                horizontal: Sp.x14, vertical: Sp.x10),
            decoration: BoxDecoration(
              color: a.color,
              borderRadius: BorderRadius.circular(Rd.m),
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
                        fontSize: Fs.p12_5)),
              ],
            ),
          ),
        ),
      );

  /// دايرة السلة — بتكبر شوية وقت البلع وبتتوهّج مع فتح الغطا.
  Widget _binLayer() {
    final t = _deleting ? _dc.value : 0.0;
    final lid = t < .34 ? (t / .34) : (t > .86 ? (1 - (t - .86) / .14) : 1.0);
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

  Widget _actionSlot(_SwipeAction action) => Expanded(
          child: ColoredBox(
        color: action.color,
        child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(action.icon, color: Colors.white, size: 16),
          const SizedBox(height: Sp.x3),
          Text(action.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white, fontSize: Fs.cap, height: 1)),
        ])),
      ));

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
              width: w,
              child: left
                  ? (_deleting
                      ? _binLayer()
                      : Row(children: [
                          _actionSlot(widget.leftAction),
                          _actionSlot(widget.duplicateAction),
                        ]))
                  : _btn(widget.rightAction)),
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
            _fire(
                pos.dx < _wL / 2 ? widget.leftAction : widget.duplicateAction);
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
              onHorizontalDragCancel: () => _settle(0),
              onTapUp: _dx != 0 ? (d) => tapAt(d.localPosition) : null,
              child: IgnorePointer(
                  ignoring: _dx.abs() > 1 || _deleting, child: _rowLayer()),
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
  bool shouldReclip(_RevealClip old) => old.strip != strip || old.left != left;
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
                  color: Colors.white, borderRadius: BorderRadius.circular(1)),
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
        // (330) نفس سطح كارت اليوم اللي الصف جواه
        color: iosSurfaceOf(p),
        padding:
            const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.color.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(Rd.s),
              ),
              child: Text(widget.icon, style: const TextStyle(fontSize: Fs.p18)),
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
                              fontSize: Fs.bodyL,
                              fontWeight: FontWeight.w600,
                              color: p.text)),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 1),
                      decoration: BoxDecoration(
                        color: a.acc[0].withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(Rd.s),
                      ),
                      child: Text(widget.badge,
                          style: TextStyle(
                              fontSize: Fs.small,
                              fontWeight: FontWeight.w800,
                              color: a.acc[0])),
                    ),
                  ]),
                  Text(widget.sub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(widget.amount,
                style: TextStyle(
                    fontSize: Fs.bodyL,
                    fontWeight: FontWeight.w600,
                    color: widget.amountColor)),
            const SizedBox(width: 6),
            Icon(
                _open ? CupertinoIcons.chevron_up : CupertinoIcons.chevron_down,
                size: 14,
                color: p.mut),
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
        _logAnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _open
              ? Column(children: kids)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

// Don't mutate an AnimatedSize during layout when zoom changes and motion is off.
Widget _logAnimatedSize({
  required Duration duration,
  Curve curve = Curves.linear,
  required Widget child,
}) =>
    noAnim
        ? child
        : AnimatedSize(
            duration: duration,
            curve: curve,
            alignment: Alignment.topCenter,
            child: child,
          );

/// (329) حلقة صغيرة لأرقام الشهر في السجل.
class _LogRing extends CustomPainter {
  final double expense, income;
  const _LogRing(this.expense, this.income);

  @override
  void paint(Canvas canvas, Size size) {
    final total = expense + income;
    void ring(double inset, double value, Color color) {
      final rect = (Offset.zero & size).deflate(inset);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x338E8E93);
      canvas.drawOval(rect, paint);
      if (total > 0 && value > 0) {
        paint.color = color;
        canvas.drawArc(
            rect, -math.pi / 2, math.pi * 2 * (value / total), false, paint);
      }
    }

    ring(4, expense, const Color(0xFFEA5354));
    ring(10, income, const Color(0xFF39BC78));
  }

  @override
  bool shouldRepaint(covariant _LogRing old) =>
      old.expense != expense || old.income != income;
}
