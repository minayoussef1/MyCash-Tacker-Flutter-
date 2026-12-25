import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/security/app_lock.dart';
import '../core/perf/frame_stats.dart';
import '../core/state/app_state.dart';

import '../core/logic/daily_questions.dart';
import '../core/logic/dq_answers.dart';
import '../core/notify/reminders.dart';
import '../core/sms/sms_inbox.dart';
import '../core/notify/widget_sync.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import 'debts_screen.dart';
import 'add_screen.dart';
import 'dock.dart';
import 'perf_hud.dart';
import 'home_screen.dart';
import 'sms_home_banner.dart';
import 'log_screen.dart';
import 'month_report_sheet.dart';
import 'plan_screen.dart';
import 'sms_screen.dart';
import 'stack_menu.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'tour_screen.dart';
import 'add_chooser.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';
import 'home_skin.dart';

/// Five persistent tabs and the raised Add button.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int _i = 0;

  /// (539) قارئ زمن الفريم بقى في OverlayEntry مستقلة، مش جوّه Stack الشل.
  /// قبل كده كان child في نفس الـStack، وكل ما الرقم يتغيّر كان الـlayer
  /// اللي فيه الشاشة كلها بيتوسّخ — يعني الأداة كانت بتحسب نفسها. دلوقتي
  /// الـentry لوحدها وجوّاها RepaintBoundary، فالتحديث بيرسم شريحة صغيرة.
  OverlayEntry? _hudEntry;
  bool _hudOn = false;

  /// (540) مفاتيح التابات لأداة القياس: الشاشة الحالية ووصف التنقّل.
  static const List<String> _tabIds = [
    'nav_home',
    'nav_reports',
    'nav_log',
    'nav_settings',
    'nav_debts',
  ];
  int _lastTab = 0;

  void _onTabIndex() {
    final to = homeTabIndex.value;
    if (to == _lastTab || to < 0 || to >= _tabIds.length) return;
    final from = _lastTab;
    _lastTab = to;
    FrameStats.setScreen(_tabIds[to]);
    FrameStats.markNavigation('${_tabIds[from]}>${_tabIds[to]}');
  }

  /// (345) تبديل التاب مش قطع لحظي بين فريمين: المحتوى الجديد بيدخل على
  /// 380ms (نفس رقم الموك للـ opacity/filter). التابات نفسها بتفضل عايشة
  /// في الـIndexedStack، فمفيش إعادة بناء ولا ضياع سكرول.

  /// (285) مفتاح لكل تاب: الضغط على التاب المفتوح بيلفّه لفوق، ولازم يلاقي
  /// الليست بتاعة التاب النشط مش أول ليست في الشجرة.
  late final List<GlobalKey> _tabKeys = [
    for (var i = 0; i < 5; i++) GlobalKey(),
  ];

  /// (343) التابات بتتبني أول مرة تتفتح بس، وبعد كده بتفضل في الشجرة.
  /// قبل كده كل الخمسة كانوا بيتبنوا مع أول فريم، والرئيسية لوحدها بتاخد
  /// ~620ms، فالتطبيق كان بيدفع تمن تاب السجل والإعدادات قبل ما حد يفتحهم.
  final Set<int> _built = {0};

  /// (343) بعد أول فريم بنبني باقي التابات واحدة واحدة في الخلفية، بدل ما
  /// تتبنى كلها قبل ما حد يشوف حاجة، وبدل ما أول ضغطة على تاب تدفع تمن
  /// بنائه. الفريم الأول بيفضل الرئيسية بس، والتبديل بعد كده فوري.
  Future<void> _prewarm() async {
    for (var i = 1; i < 5; i++) {
      if (!mounted) return;
      if (_built.contains(i)) continue;
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;
      setState(() => _built.add(i));
    }
  }

  /// (285) التابات بيتبنوا مرة واحدة وبيفضلوا في الشجرة. قبل كده كان
  /// switch بيبني التاب النشط بس، فأي تبديل كان بيهد الشاشة ويبنيها من جديد:
  /// السكرول بيرجع لفوق، وفلتر اليوم والبحث في السجل بيضيعوا.
  late final List<Widget> _tabs = [
    HomeScreen(onGo: (i) => setState(() { _i = i; homeTabIndex.value = i; })),
    ReportsScreen(onGo: (i) => setState(() { _i = i; homeTabIndex.value = i; })),
    const LogScreen(),
    const SettingsScreen(),
    const DebtsScreen(embedded: true),
  ];

  /// ضغطة على التاب اللي مفتوح بالفعل = ارجع لفوق (iOS). بيدور على أول
  /// Scrollable رأسي في شجرة الشاشة الحالية ويعمل animateTo(0) — أو jumpTo
  /// لو noAnim شغال. الأفقي (PageView الكروت مثلًا) بيتتجاهل عمدًا.
  void _retapScroll() {
    final el = _tabKeys[_i].currentContext as Element?;
    if (el == null) return;
    ScrollableState? found;
    void walk(Element e) {
      if (found != null) return;
      final w = e.widget;
      if (w is Scrollable &&
          axisDirectionToAxis(w.axisDirection) == Axis.vertical) {
        found = (e as StatefulElement).state as ScrollableState;
        return;
      }
      e.visitChildren(walk);
    }

    el.visitChildren(walk);
    final s = found;
    if (s == null || !s.mounted) return;
    final pos = s.position;
    if (pos.pixels <= 0) return;
    if (noAnim) {
      pos.jumpTo(0);
    } else {
      pos.animateTo(0,
          duration: Mot.move,
          curve: Curves.easeOutCubic);
    }
  }

  @override
  void initState() {
    super.initState();
    remRoute.addListener(_onRoute);
    // (540) الأداة بتسجّل الشاشة الحالية والتنقّل من غير ما ترسم حاجة.
    _lastTab = homeTabIndex.value;
    homeTabIndex.addListener(_onTabIndex);
    // (270) ضغطة من ويدجت الشاشة الرئيسية
    widgetIntent.addListener(_onWidget);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      FrameStats.setScreen(_tabIds[_lastTab]);
      _syncHud(ref.read(appProvider).rest['perfHud'] == true);
      _onRoute();
      _onWidget();
      // (439) إجابات الإشعارات اللي اتلمست والتطبيق مقفول بتتدمج هنا.
      unawaited(_mergeDqAnswers());
      _maybeTour();
      // (555) رسالة بنك لسه ما اتأكدتش = شيت بيفتح لوحده أول ما التطبيق يفتح.
      _maybeSmsSheet();
      if (mounted) maybeMonthReport(context, ref);
      // (343) تسخين التابات بعد ما أول شاشة تظهر
      if (!noAnim) unawaited(_prewarm());
    });
  }

  /// الجولة بتظهر لوحدها أول مرة بعد الترحيب، وبعدها لازم يتطلبها من الإعدادات
  void _maybeTour() {
    if (!mounted) return;
    final d = ref.read(appProvider);
    if (!d.settings.done) return;
    if (d.rest['tourDone'] == true) return;
    if (lockOn(d)) return; // القفل بيتفتح الأول، والجولة موجودة في الإعدادات
    showTour(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    // (439) رجوع للتطبيق: دمج أي إجابة اتلمست من إشعار في الوقت اللي كان مقفول.
    if (st == AppLifecycleState.resumed) unawaited(_mergeDqAnswers());
  }

  /// (439) دمج ملف الإجابات في السجل: مرة واحدة، idempotent، وبتاريخ يوم
  /// الرد مش يوم الدمج.
  Future<void> _mergeDqAnswers() async {
    try {
      final dir = await dqDir();
      if (dir == null) return;
      final list = readDqAnswersSync(dir.path);
      if (list.isEmpty) return;
      final d = ref.read(appProvider);
      final res = mergeDqAnswers(d.tx, dailyQuestions(d), list);
      if (res.applied > 0) {
        ref
            .read(appProvider.notifier)
            .applyDqMerge(res.tx, dailyQsToJson(res.qs));
      }
      await clearDqAnswers(dir: dir.path);
    } catch (_) {}
  }

  @override
  void dispose() {
    _hudEntry?.remove();
    _hudEntry = null;
    WidgetsBinding.instance.removeObserver(this);
    remRoute.removeListener(_onRoute);
    homeTabIndex.removeListener(_onTabIndex);
    widgetIntent.removeListener(_onWidget);
    super.dispose();
  }

  /// (270) voice = شيت الصوت، add = إضافة مصروف والمبلغ في التركيز،
  /// repeat:<id> = نفس آخر عملية جاهزة للمراجعة والحفظ.
  void _onWidget() {
    final v = widgetIntent.value;
    if (v == null || !mounted) return;
    widgetIntent.value = null;
    final parts = v.split(':');
    final act = parts.first;
    if (act == 'voice') {
      // (441) مسار واحد للصوت: الكومبوزر جوّه الفورم، مش شيت الصوت القديم.
      openAddScreen(context, voice: true);
      return;
    }
    if (act == 'repeat' && parts.length > 1) {
      final d = ref.read(appProvider);
      final hits = d.tx.where((x) => x.id == parts[1]).toList();
      if (hits.isNotEmpty) {
        final x = hits.first;
        openAddScreen(context,
            preType: x.type,
            preCat: x.cat,
            preNote: x.note,
            preAmt: x.amt,
            preW: x.w,
            prePayee: x.payee,
            preTags: x.tags.join(AppScope.of(context).tr.t('sep_comma_space')));
        return;
      }
    }
    openAddScreen(context, preType: 'expense', focusAmount: true);
  }

  /// (555) رسالة البنك بقت شيت عند الفتح مش كارت في الرئيسية. مرة واحدة
  /// لكل رسالة: الإغلاق بأي طريق بيسجّلها متشافتة.
  void _maybeSmsSheet() {
    if (!mounted) return;
    final d = ref.read(appProvider);
    final pend = SmsInbox.pending(d);
    if (pend.isEmpty) return;
    final shown = d.rest['smsSheetShown'];
    final seen = shown is Map ? shown : const {};
    // (555) كل رسالة بتفتح مرة واحدة: قفل الشيت (بأي طريق) بيسجّلها هنا،
    // فمش بيفتح تاني لنفس الرسالة — والصف في الجرس بيفضل مكانه.
    final next = pend.where((p) => seen[p.pid] == null).toList();
    if (next.isEmpty) return;
    showAppSheet(context, SmsStartSheet(pid: next.first.pid), compact: true);
  }

  /// فتح الشاشة المناسبة لما تدوس على إشعار أو على عنصر في الجرس
  void _onRoute() {
    final r = remRoute.value;
    if (r == null || !mounted) return;
    remRoute.value = null;
    switch (r.$1) {
      case 'rep':
        setState(() { _i = 1; homeTabIndex.value = 1; });
      case 'add':
        showAddChooser(context);
      case 'bill':
      case 'bills':
      case 'sub':
        openPlan(context);
      case 'sms':
        // (555) صف رسالة بنك في الجرس بيفتح رسايل البنك.
        openBankSms(context);
      case 'loan':
        openDebts(context);
    }
  }

  /// (484) الكومبوزر موجود في تاب الرئيسية بس: ٤٨ كبسولة + ٨ تحتيها. أي سطح
  /// عائم لازم يقعد فوقه، مش فوق الدوك بس. التحديث بعد الفريم، مش أثناء
  /// البناء، عشان الشريطين اللي بيقروا الرقم ما يعملوش setState في نص بناء.
  void _syncDockExtra() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final v = _i == 0 ? 56.0 : 0.0;
      if (dockExtraInset.value != v) dockExtraInset.value = v;
    });
  }

  /// (539) إدخال/شيل قارئ زمن الفريم من الـOverlay.
  void _syncHud(bool on) {
    if (!mounted || on == _hudOn) return;
    _hudOn = on;
    if (!on) {
      _hudEntry?.remove();
      _hudEntry = null;
      return;
    }
    final entry = OverlayEntry(
      builder: (c) => Positioned(
        left: Sp.x8,
        bottom: dockBarTop(c) + Sp.x8,
        child: const FrameHud(),
      ),
    );
    _hudEntry = entry;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_hudOn || _hudEntry != entry) return;
      Overlay.of(context, rootOverlay: true).insert(entry);
    });
  }

  @override
  Widget build(BuildContext context) {
    _syncDockExtra();
    // (539) المفتاح بيتفتح من الضبط — بنسمع عليه هنا بدل ما نبني الـHUD
    // جوّه الشجرة.
    ref.listen(appProvider.select((d) => d.rest['perfHud'] == true),
        (prev, next) => _syncHud(next));
    // (206) رجوع أندرويد: من أي تاب غير الرئيسية يرجّع للرئيسية الأول،
    // ويخرج من التطبيق من الرئيسية بس. أي شاشة/شيت مفتوح فوق الشل بيتقفل
    // قبل كده لوحده (Navigator)، فده بيشتغل بس لما الشل هو اللي ظاهر.
    return PopScope(
      canPop: _i == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _i != 0) setState(() { _i = 0; homeTabIndex.value = 0; });
      },
      child: PageBackground(
        child: Stack(children: [
          // (529bc) شريط الحالة فوق الرئيسية بياخد نفس لون أول الخلفية
          // المتدرّجة، وإلا بيبان خط فاصل بينه وبين تدرّج الصفحة.
          if (_i == 0)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.paddingOf(context).top,
              child: const ColoredBox(color: Skin.top),
            ),
          Scaffold(
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: SafeArea(
            bottom: false,
            // (411) اتشال: كان تاب المحتوى بيعمل cross-fade في 380ms.
            // آبل بتغيّر التاب فورًا، من غير أي تلاشي.
            child: IndexedStack(
              index: _i,
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  KeyedSubtree(
                    key: _tabKeys[i],
                    // (343) اللي لسه ما اتفتحش مكانه فاضي، مش شاشة مبنية.
                    child: _built.contains(i)
                        ? _tabs[i]
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
          // (493) قاعدة آبل الرابعة: الكيبورد بيرفع الشريط مش بيغطيه.
          // (494) الـTransform بيتحط وقت الكيبورد بس: أي Transform — حتى
          // بإزاحة صفر — بيعمل layer جديد، وBackdropFilter بتاع زجاج الدوك
          // بياخد اللي مرسوم تحته في نفس الـlayer، فالزجاج كان بيبان مصمت.
          bottomNavigationBar: _kbUp(context)
              ? Transform.translate(
                  offset: Offset(0, -MediaQuery.viewInsetsOf(context).bottom),
                  child: _dock(),
                )
              : _dock(),
        ),
        // (533) مينا: الصف اللي ورا الشريط بيتقطع على حرفه — «بيتقطع على
        // الزجاج». المحتوى لازم يتلاشى قبل ما يوصل، على كل شاشة الشريط
        // بيمشي عليها. تلاشي ٢٤pt فوق حرف الشريط بلون الصفحة: المحتوى
        // بيخف لحد ما يختفي عند الحرف، والشريط الزجاج بيفضل وراه حاجة
        // يكسرها (المحتوى اللي تحته لسه بيتسكرول تحته).
        Positioned(
          left: 0,
          right: 0,
          bottom: dockBarTop(context),
          height: Sp.x24,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppScope.of(context).pal.page.withValues(alpha: 0),
                    AppScope.of(context).pal.page,
                  ],
                ),
              ),
            ),
          ),
        ),
        ]),
      ),
    );
  }

  bool _kbUp(BuildContext c) => MediaQuery.viewInsetsOf(c).bottom > 0;

  Widget _dock() => AppDock(
            index: _i,
            onTap: (i) {
              if (i == _i) {
                _retapScroll();
              } else {
                setState(() {
                  _i = i;
                  homeTabIndex.value = i;
                  _built.add(i);
                });
              }
            },
          );
}
