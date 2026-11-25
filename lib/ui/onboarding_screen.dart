import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/security/app_lock.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import 'widgets.dart';

/// أول تشغيل بس: الترحيب، الشكل (فاتح/داكن)، والقفل. بعدها التطبيق بيفتح على طول.
class OnboardingGate extends ConsumerWidget {
  final Widget child;
  const OnboardingGate({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // المستخدم القديم (عنده عمليات أو محافظ) مش هيشوف الترحيب
    final done = ref.watch(appProvider.select(
        (d) => d.rest['obDone'] == true || d.tx.isNotEmpty || d.wallets.isNotEmpty));
    return done ? child : const OnboardingScreen();
  }
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;

  void _next() {
    if (_step < 2) {
      setState(() => _step++);
    } else {
      ref.read(appProvider.notifier).setRest('obDone', true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final acc = a.acc[0];
    final d = ref.watch(appProvider);
    final theme = d.settings.theme;
    final lock = lockMode(d);

    Widget title(String s) => Text(s,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: p.text));

    Widget sub(String s) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(s,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.6, color: p.mut)),
        );

    Widget opt(IconData i, String label, bool on, VoidCallback onTap) => GestureDetector(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassCard(
              radius: 25,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(i, color: on ? acc : p.mut),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(label,
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
                  ),
                  if (on) Icon(Icons.check_circle_rounded, color: acc),
                ],
              ),
            ),
          ),
        );

    final Widget content = switch (_step) {
      0 => Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.account_balance_wallet_rounded, size: 72, color: acc),
          const SizedBox(height: 20),
          title(t('ob_title')),
          sub(t('ob_desc')),
        ]),
      1 => Column(mainAxisSize: MainAxisSize.min, children: [
          title(t('ob_theme_q')),
          const SizedBox(height: 20),
          opt(Icons.light_mode_rounded, t('ob_light'), theme == 'light',
              () => ref.read(appProvider.notifier).setTheme('light')),
          opt(Icons.dark_mode_rounded, t('ob_dark'), theme == 'dark',
              () => ref.read(appProvider.notifier).setTheme('dark')),
        ]),
      _ => Column(mainAxisSize: MainAxisSize.min, children: [
          title(t('ob_lock_q')),
          sub(t('ob_later')),
          const SizedBox(height: 20),
          opt(Icons.lock_open_rounded, t('lock_none'), lock == 'none',
              () => chooseLock(context, ref, 'none')),
          opt(Icons.pin_rounded, t('lock_pin'), lock == 'pin',
              () => chooseLock(context, ref, 'pin')),
          opt(Icons.fingerprint_rounded, t('lock_bio'), lock == 'bio',
              () => chooseLock(context, ref, 'bio')),
        ]),
    };

    final btn = _step == 0 ? t('ob_start') : (_step == 1 ? t('ob_next') : t('ob_finish'));

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: Center(child: SingleChildScrollView(child: content)),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _step ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: i == _step ? acc : p.mut.withValues(alpha: 0.3),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(onPressed: _next, child: Text(btn)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
