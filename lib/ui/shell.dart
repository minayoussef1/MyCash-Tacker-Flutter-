import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/finance.dart';
import '../core/security/app_lock.dart';
import '../core/state/app_state.dart';

import '../core/notify/reminders.dart';
import '../core/theme/app_scope.dart';
import 'debts_screen.dart';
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onRoute();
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
    super.dispose();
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

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: body,
          ),
        ),
        bottomNavigationBar: AppDock(
          index: _i,
          scrolling: _scrolling,
          onTap: (i) => setState(() => _i = i),
          onFab: () => showAddChooser(context),
        ),
      ),
    );
  }
}
