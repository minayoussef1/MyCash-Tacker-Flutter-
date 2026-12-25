// (550) سكشن «الجاي قريب»: عنوان صغير هادي فوق كارت مجمّع، صف لكل تجديد قريب
// — زي الأقسام المجمّعة في Settings، مش صف في لستة عادية. الكارت كله بيفتح
// الخطة، والسحب بيقفله ويحوّله لتذكير في الجرس.
//
// الصفوف بتفصل بخط شعرة بنفس إزاحة صفوف كارت «حساباتك» اللي تحته، والكارت
// نفسه بنفس سطحه وحوافه وظله، عشان القارتين يبقوا عيلة واحدة.
//
// (551) الإقفال في المكان: مفيش أي حاجة بتسافر على الشاشة. الكارت بيصغر
// ناحية مركزه وبيبهت، والمساحة بتتقفل فاللي تحت بيستقر لفوق، والجرس بينبض.
import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/commit_logic.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/sys.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'home_skin.dart' show Skin, disclosureIcon;
import 'ios_list.dart' show PressHighlight;
import 'plan_screen.dart' show openPlan;
import 'reminders_screen.dart' show bellPulse;

/// (551) جدول الحركة: ٢٦٠ms إجمالي. العنوان بيروح في أول ١٢٠، الكارت بيبهت
/// ويصغر في أول ٢٠٠، والمساحة بتتقفل من ١٤٠ لـ٢٦٠. الجرس بيبدأ عند ٢٠٠،
/// والقرار بيتكتب عند ٢٤٠ عشان الرقم يلف بعد ما الجرس اتحرّك.
const Duration kRenewSink = Duration(milliseconds: 260);
const int _kTotal = 260;
const int _kHeadMs = 120;
const int _kCardMs = 200;
const int _kGapFrom = 140;
const int _kBellAt = 200;
const int _kCommitAt = 240;

/// مسافة السحب اللي بتخلي السكشن يقفل (أو سرعة سوّاقة).
const double _kSwipe = 60;
const double _kSwipeV = 700;

class RenewSoon extends ConsumerStatefulWidget {
  const RenewSoon({super.key});

  @override
  ConsumerState<RenewSoon> createState() => _RenewSoonState();
}

class _RenewSoonState extends ConsumerState<RenewSoon>
    with TickerProviderStateMixin {
  // (551) بيتعملوا في initState مش late: السكشن بيرجع SizedBox.shrink لما
  // مفيش تجديدات، فالـlate كان بيتعمل أول مرة جوّه dispose ويرمي.
  late final AnimationController _sink;
  late final AnimationController _snap;

  Timer? _bellAt;
  Timer? _commitAt;
  double _drag = 0;
  bool _sinking = false;

  @override
  void initState() {
    super.initState();
    _sink = AnimationController(vsync: this, duration: kRenewSink);
    _snap = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 200));
  }

  @override
  void dispose() {
    _bellAt?.cancel();
    _commitAt?.cancel();
    _sink.dispose();
    _snap.dispose();
    super.dispose();
  }

  /// التجديدات اللي في السكشن: خلال ٣ أيام، من غير اللي اتشال بالبنان.
  /// الشرط على التاريخ نفسه، فلو التجديد اتحرك لقدام السكشن بيرجع لوحده.
  List<(Sub, int)> _due(AppData d) {
    final raw = d.rest['renewSnooze'];
    final snoozed = raw is Map ? raw : const {};
    final out = <(Sub, int)>[];
    for (final s in CommitData.from(d.rest).subs) {
      if (snoozed[s.id] == s.next) continue;
      final n = daysTo(s.next);
      if (n > 3) continue;
      out.add((s, n));
    }
    out.sort((x, y) => x.$2.compareTo(y.$2));
    return out;
  }

  String _when(AppScope a, Sub s, int days) {
    final t = a.tr.t;
    return (days < 0 ? t('sub_renews_overdue') : t('sub_renews_on'))
        .replaceFirst('{d}', _ddmm(s.next));
  }

  /// الزمن المنقضي من الحركة، بالمللي.
  double _ms(double p) => p * _kTotal;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final d = ref.watch(appProvider);
    final due = _due(d);
    if (due.isEmpty) return const SizedBox.shrink();
    final cur = d.settings.cur;

    // (551) الإقفال بيترسم من قيمة الـcontroller، فلازم نسمع لها كل فريم.
    return AnimatedBuilder(
      animation: _sink,
      builder: (c, _) => _sinkFrame(a, p, due, cur),
    );
  }

  Widget _sinkFrame(AppScope a, Pal p, List<(Sub, int)> due, String cur) {
    final raw = _sink.value;
    final headOp =
        1 - Curves.easeOut.transform((_ms(raw) / _kHeadMs).clamp(0.0, 1.0));
    final cardT = const Cubic(0.4, 0.0, 0.2, 1)
        .transform((_ms(raw) / _kCardMs).clamp(0.0, 1.0));
    final gap = Curves.easeOutCubic.transform(
        ((_ms(raw) - _kGapFrom) / (_kTotal - _kGapFrom)).clamp(0.0, 1.0));

    final content = Padding(
      padding: const EdgeInsets.only(top: Sp.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Opacity(
            opacity: headOp,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                  start: Sp.x20, end: Sp.x16, bottom: Sp.x6),
              child: Text(a.tr.t('coming_soon'),
                  style: TextStyle(
                      fontSize: Fs.sub,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      color: p.mut)),
            ),
          ),
          // (551) الكارت بيصغر ناحية مركزه وبيبهت — ما بيسيبش حدوده.
          Opacity(
            opacity: 1 - cardT,
            child: Transform.scale(
              scale: 1 - .08 * cardT,
              child: _card(a, p, due, cur),
            ),
          ),
        ],
      ),
    );

    // المساحة بتتقفل، فاللي تحت بيطلع في الفجوة بدل ما ينط.
    return ClipRect(
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        heightFactor: 1 - gap,
        child: content,
      ),
    );
  }

  Widget _card(AppScope a, Pal p, List<(Sub, int)> due, String cur) {
    final sep = a.tr.isAr ? '\u060C ' : ', ';
    final label = due
        .map((e) => '${e.$1.name}$sep${_when(a, e.$1, e.$2)}$sep'
            '${amtText(e.$1.amt, cur).trim()}')
        .join(sep);
    return Semantics(
      container: true,
      button: true,
      label: label,
      hint: a.tr.t('renew_swipe_hint'),
      excludeSemantics: true,
      onTap: () => openPlan(context),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) {
          _snap.stop();
          setState(() => _drag = 0);
        },
        onHorizontalDragUpdate: (g) {
          if (_sinking) return;
          setState(() => _drag += g.delta.dx);
        },
        onHorizontalDragEnd: _endDrag,
        onHorizontalDragCancel: _snapBack,
        child: Transform.translate(
          offset: Offset(_drag, 0),
          child: PressHighlight(
            haptic: false,
            onTap: () => openPlan(context),
            child: _cardBody(a, p, due, cur),
          ),
        ),
      ),
    );
  }

  Widget _cardBody(AppScope a, Pal p, List<(Sub, int)> due, String cur) {
    final rows = <Widget>[];
    for (var i = 0; i < due.length; i++) {
      if (i > 0) {
        // نفس خط الشعرة بتاع صفوف كارت «حساباتك»: بيبدأ بعد التايل وبيوصل
        // لحرف الحشو.
        rows.add(Padding(
          key: const ValueKey('renewSep'),
          padding: const EdgeInsetsDirectional.only(
              start: Sp.x16 + 30 + Sp.x12, end: Sp.x16),
          child: Container(
            height: 1 / MediaQuery.of(context).devicePixelRatio,
            color: Colors.black.withValues(alpha: .09),
          ),
        ));
      }
      rows.add(_row(a, p, due[i].$1, due[i].$2, cur));
    }
    return Container(
      key: const ValueKey('renewCard'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Skin.surface,
        borderRadius: BorderRadius.circular(Rd.xxl),
        boxShadow: cardShadowOf(p),
      ),
      child: Column(children: rows),
    );
  }

  Widget _row(AppScope a, Pal p, Sub s, int days, String cur) => Padding(
        key: ValueKey('renewRow${s.id}'),
        padding:
            const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0x38FF9500),
                  borderRadius: BorderRadius.circular(Rd.xs),
                ),
                child: const Icon(CupertinoIcons.bell_fill,
                    size: 17, color: Sys.warningLight),
              ),
              const SizedBox(width: Sp.x12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // (550) الاسم والمبلغ مقاساتهم صريحة: ١٦ بوزن ٦٠٠، مش
                    // وارثين مقاس أي حاجة حواليهم.
                    Text(s.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: Fs.bodyL,
                            fontWeight: FontWeight.w600,
                            color: p.text)),
                    const SizedBox(height: Sp.x2),
                    Text(_when(a, s, days),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: Fs.small,
                            fontWeight: FontWeight.w500,
                            color: p.mut)),
                  ],
                ),
              ),
              const SizedBox(width: Sp.x8),
              // (550) المبلغ بلون النص مش أحمر: التجديد مبلغ مجدول مش خسارة،
              // و٢٠ كان بيطغى على أرصدة الحسابات اللي تحت.
              Text(amtText(s.amt, cur).trim(),
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: Fs.bodyL,
                      fontWeight: FontWeight.w600,
                      color: p.text)),
              const SizedBox(width: Sp.x6),
              Icon(disclosureIcon(context), size: 13, color: p.mut),
            ],
          ),
        ),
      );

  void _endDrag(DragEndDetails e) {
    if (_sinking) return;
    final v = e.velocity.pixelsPerSecond.dx;
    if (_drag.abs() < _kSwipe && v.abs() < _kSwipeV) {
      _snapBack();
      return;
    }
    _dismiss();
  }

  /// رجوع مكانه لو السحبة مش كفاية — مش قفزة.
  void _snapBack() {
    if (_drag == 0 || _sinking) return;
    final anim = Tween<double>(begin: _drag, end: 0)
        .animate(CurvedAnimation(parent: _snap, curve: Curves.easeOut));
    void tick() {
      if (!mounted) return;
      setState(() => _drag = anim.value);
    }

    _snap.addListener(tick);
    _snap.forward(from: 0).whenComplete(() {
      _snap.removeListener(tick);
      if (mounted) setState(() => _drag = 0);
    });
  }

  /// (551) الإقفال: كل حاجة في مكانها. الجرس بينبض عند ٢٠٠، والقرار بيتكتب
  /// عند ٢٤٠ عشان رقم البادج يلف بعد ما الجرس اتحرّك.
  void _dismiss() {
    if (_sinking) return;
    setState(() {
      _sinking = true;
      _drag = 0;
    });
    _sink.forward(from: 0);
    _bellAt = Timer(const Duration(milliseconds: _kBellAt), () {
      bellPulse.value++;
    });
    _commitAt = Timer(const Duration(milliseconds: _kCommitAt), _commit);
  }

  /// التجديد بيبقى تذكير لسه ما اتشافش في الجرس. نفس مفتاح تنبيه الاشتراك،
  /// فلو البادج كان محسوبه أصلًا الرقم ما بيتغيّرش — الجرس بيدق والبادج
  /// بينبض وخلاص.
  void _commit() {
    if (!mounted) return;
    final d = ref.read(appProvider);
    final raw = d.rest['renewSnooze'];
    final m = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    for (final e in _due(d)) {
      m[e.$1.id] = e.$1.next;
    }
    ref.read(appProvider.notifier).setRest('renewSnooze', m);
    setState(() => _sinking = false);
    _sink.value = 0;
  }
}

String _ddmm(String iso) {
  final p = iso.length >= 10 ? iso.substring(0, 10).split('-') : iso.split('-');
  if (p.length < 3) return iso;
  final d = int.tryParse(p[2]) ?? 0;
  final m = int.tryParse(p[1]) ?? 0;
  return '${fmtNum(d)}/${fmtNum(m)}';
}
