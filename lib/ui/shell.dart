import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/notify/reminders.dart';
import '../core/theme/app_scope.dart';
import 'debts_screen.dart';
import 'dock.dart';
import 'home_screen.dart';
import 'log_screen.dart';
import 'plan_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'voice_sheet.dart';
import 'widgets.dart';

/// الهيكل: 4 تابات + زرار + في النص (الدوك)
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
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
    WidgetsBinding.instance.addPostFrameCallback((_) => _onRoute());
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
