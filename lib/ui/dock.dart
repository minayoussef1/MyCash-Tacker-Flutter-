import 'package:flutter/material.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/sic_data.dart';
import 'widgets.dart';

/// الدوك: كبسولة بيضا + فقاعة تحت التاب المختار + زرار + في النص (زي القديم)
class AppDock extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onFab;
  const AppDock({super.key, required this.index, required this.onTap, required this.onFab});

  Widget _icon(int i, bool on, Color c) {
    switch (i) {
      case 0:
        return AppIcon.raw(on ? kHomeFilled : kHomeOutline, size: 25, color: c, stroke: 1.7, filled: on);
      case 1:
        return PngIcon('nav_rep', size: 26, color: c);
      case 2:
        return PngIcon('nav_log', size: 26, color: c);
      default:
        return AppIcon.raw(on ? kGearFilled : kGearOutline, size: 25, color: c, stroke: 1.7, filled: on);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    const keys = ['nav_home', 'nav_reports', 'nav_log', 'nav_settings'];

    Widget item(int i) {
      final on = index == i;
      final c = on ? a.acc[0] : p.mut;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(i),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: on ? a.acc[0].withValues(alpha: .12) : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: on ? a.acc[0].withValues(alpha: .28) : Colors.transparent),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _icon(i, on, c),
                const SizedBox(height: 3),
                Text(t(keys[i]),
                    maxLines: 1,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c)),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: GlassCard(
          radius: 38,
          color: p.nav,
          padding: EdgeInsets.zero,
          child: SizedBox(
            height: 76,
            child: Row(
              children: [
                Expanded(child: item(0)),
                Expanded(child: item(1)),
                SizedBox(
                  width: 78,
                  child: Center(
                    child: GestureDetector(
                      onTap: onFab,
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: a.acc[0],
                          boxShadow: [
                            BoxShadow(
                              color: a.acc[0].withValues(alpha: .38),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: AppIcon('plus', size: 28, color: Colors.white, stroke: 2.4),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(child: item(2)),
                Expanded(child: item(3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
