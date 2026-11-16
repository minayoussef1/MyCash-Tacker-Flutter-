import 'package:flutter/material.dart';

import '../core/theme/app_scope.dart';
import 'add_screen.dart';
import '../core/notify/reminders.dart';
import 'debts_screen.dart';
import 'plan_screen.dart';
import 'voice_sheet.dart';
import 'home_screen.dart';
import 'log_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'widgets.dart';

/// الهيكل: 4 تابات + زرار + في النص (الدوك).
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;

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

  static const _titles = ['nav_home', 'nav_reports', 'nav_log', 'nav_settings'];
  static const _icons = [
    Icons.home_rounded,
    Icons.bar_chart_rounded,
    Icons.receipt_long_rounded,
    Icons.settings_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final body = _i == 0
        ? HomeScreen(onGo: (i) => setState(() => _i = i))
        : _i == 1
            ? ReportsScreen(onGo: (i) => setState(() => _i = i))
            : _i == 2
            ? const LogScreen()
            : _i == 3
                ? const SettingsScreen()
                : Center(
            child: Text('${t(_titles[_i])} · ${t('soon')}',
                style: TextStyle(color: a.pal.mut, fontSize: 16)),
          );

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: SafeArea(bottom: false, child: body),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: GlassCard(
              radius: 30,
              color: a.pal.nav,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _item(a, 0),
                  _item(a, 1),
                  _fab(a, t('soon')),
                  _item(a, 2),
                  _item(a, 3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(AppScope a, int i) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _i = i),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(_icons[i],
              size: 26, color: _i == i ? a.acc[0] : a.pal.mut),
        ),
      );

  Widget _fab(AppScope a, String soon) => GestureDetector(
        onTap: () => showAddChooser(context),
        child: Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: a.acc,
            ),
          ),
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
        ),
      );
}
