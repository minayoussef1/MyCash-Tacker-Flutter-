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

  /// مفتاح جسم التاب الحالي (175): الضغط على التاب المفتوح أصلًا بيلفّه لفوق.
  final GlobalKey _bodyKey = GlobalKey();

  /// ضغطة على التاب اللي مفتوح بالفعل = ارجع لفوق (iOS). بيدور على أول
  /// Scrollable رأسي في شجرة الشاشة الحالية ويعمل animateTo(0) — أو jumpTo
  /// لو noAnim شغال. الأفقي (PageView الكروت مثلًا) بيتتجاهل عمدًا.
  void _retapScroll() {
    final el = _bodyKey.currentContext as Element?;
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
    final body = switch (_i) {
      0 => HomeScreen(onGo: (i) => setState(() => _i = i)),
      1 => ReportsScreen(onGo: (i) => setState(() => _i = i)),
      2 => const LogScreen(),
      _ => const SettingsScreen(),
    };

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
            key: _bodyKey,
            onNotification: _onScroll,
            child: body,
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
