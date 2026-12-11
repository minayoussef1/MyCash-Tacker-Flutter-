import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/finance.dart';
import '../core/security/app_lock.dart';
import '../core/state/app_state.dart';

import '../core/notify/reminders.dart';
import '../core/notify/widget_sync.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import 'debts_screen.dart';
import 'add_screen.dart';
import 'stack_menu.dart';
import 'dock.dart';
import 'home_screen.dart';
import 'log_screen.dart';
import 'month_report_sheet.dart';
import 'plan_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'tour_screen.dart';
import 'voice_sheet.dart';
import 'widgets.dart';

/// الهيكل: 4 تابات + زرار + في النص (الدوك)
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  int _i = 0;

  /// السكرول بيطفي بلور الدوك: أغلى حاجة في الفريم هي snapshot الباكدروب،
  /// وبتتكرر كل فريم وانت بتسحب الليست. ValueNotifier عشان الدوك هو اللي
  /// يتبني من جديد، مش الشاشة كلها.
  final ValueNotifier<bool> _scrolling = ValueNotifier<bool>(false);
  Timer? _scrollStop;

  /// (285) مفتاح لكل تاب: الضغط على التاب المفتوح بيلفّه لفوق، ولازم يلاقي
  /// الليست بتاعة التاب النشط مش أول ليست في الشجرة.
  late final List<GlobalKey> _tabKeys = [
    for (var i = 0; i < 4; i++) GlobalKey(),
  ];

  /// (285) التابات الأربعة بيتبنوا مرة واحدة وبيفضلوا في الشجرة. قبل كده كان
  /// switch بيبني التاب النشط بس، فأي تبديل كان بيهد الشاشة ويبنيها من جديد:
  /// السكرول بيرجع لفوق، وفلتر اليوم والبحث في السجل بيضيعوا.
  late final List<Widget> _tabs = [
    HomeScreen(onGo: (i) => setState(() => _i = i)),
    ReportsScreen(onGo: (i) => setState(() => _i = i)),
    const LogScreen(),
    const SettingsScreen(),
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
      if (w is Scrollable && axisDirectionToAxis(w.axisDirection) == Axis.vertical) {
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
          duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
    }
  }


  bool _onScroll(ScrollNotification n) {
    if (n is ScrollStartNotification ||
        n is ScrollUpdateNotification ||
        n is OverscrollNotification) {
      if (!_scrolling.value) _scrolling.value = true;
      _scrollStop?.cancel();
      _scrollStop = Timer(const Duration(milliseconds: 140), () => _scrolling.value = false);
    } else if (n is ScrollEndNotification) {
      _scrollStop?.cancel();
      _scrollStop = Timer(const Duration(milliseconds: 140), () => _scrolling.value = false);
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    remRoute.addListener(_onRoute);
    // (270) ضغطة من ويدجت الشاشة الرئيسية
    widgetIntent.addListener(_onWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onRoute();
      _onWidget();
      _maybeTour();
      if (mounted) maybeMonthReport(context, ref);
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
  void dispose() {
    remRoute.removeListener(_onRoute);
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
      showAppSheet(context, const VoiceSheet());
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
            preTags: x.tags.join('، '));
        return;
      }
    }
    openAddScreen(context, preType: 'expense', focusAmount: true);
  }

  /// فتح الشاشة المناسبة لما تدوس على إشعار أو على عنصر في الجرس
  void _onRoute() {
    final r = remRoute.value;
    if (r == null || !mounted) return;
    remRoute.value = null;
    switch (r.$1) {
      case 'rep':
        setState(() => _i = 1);
      case 'add':
        showAddChooser(context);
      case 'bill':
      case 'bills':
      case 'sub':
        openPlan(context);
      case 'loan':
        openDebts(context);
    }
  }

  @override
  Widget build(BuildContext context) {

    // (206) رجوع أندرويد: من أي تاب غير الرئيسية يرجّع للرئيسية الأول،
    // ويخرج من التطبيق من الرئيسية بس. أي شاشة/شيت مفتوح فوق الشل بيتقفل
    // قبل كده لوحده (Navigator)، فده بيشتغل بس لما الشل هو اللي ظاهر.
    return PopScope(
      canPop: _i == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _i != 0) setState(() => _i = 0);
      },
      child: PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: IndexedStack(
              index: _i,
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  KeyedSubtree(key: _tabKeys[i], child: _tabs[i]),
              ],
            ),
          ),
        ),
        bottomNavigationBar: AppDock(
          index: _i,
          scrolling: _scrolling,
          onTap: (i) {
            if (i == _i) {
              _retapScroll();
            } else {
              setState(() => _i = i);
            }
          },
          onFab: () => showAddChooser(context),
        ),
      ),
      ),
    );
  }
}
