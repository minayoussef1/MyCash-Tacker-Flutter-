import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/security/app_lock.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'ios_list.dart';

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
  bool _forward = true;
  final _nameC = TextEditingController();

  @override
  void dispose() {
    _nameC.dispose();
    super.dispose();
  }

  void _next() {
    if (_step < 3) {
      setState(() {
        _forward = true;
        _step++;
      });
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
        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: p.text));

    Widget sub(String s) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(s,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.5, color: p.mut)),
        );

    // صف اختيار على طريقة iOS: أيقونة ملونة، والعلامة على الطرف لو متحدد
    Widget opt(IconData i, Color c, String label, bool on, VoidCallback onTap) =>
        _OptRow(icon: i, color: c, label: label, on: on, onTap: onTap);

    Widget hero() => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.4, end: 1.0),
          duration: const Duration(milliseconds: 800),
          curve: Curves.elasticOut,
          builder: (context, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: a.acc, begin: Alignment.topLeft, end: Alignment.bottomRight),
              boxShadow: [
                BoxShadow(color: acc.withValues(alpha: .35), blurRadius: 30, offset: const Offset(0, 12)),
              ],
            ),
            child: const Icon(Icons.account_balance_wallet_rounded, size: 60, color: Colors.white),
          ),
        );

    Widget swatch(String k) {
      final c = hexColor(kAccents[k]![0]);
      final on = d.settings.accent == k;
      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          ref.read(appProvider.notifier).setAccent(k);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c,
            border: on ? Border.all(color: p.text, width: 3) : null,
          ),
          child: on ? const Icon(Icons.check_rounded, color: Colors.white) : null,
        ),
      );
    }

    final Widget body = switch (_step) {
      0 => Column(mainAxisSize: MainAxisSize.min, children: [
          hero(),
          const SizedBox(height: 28),
          title(t('ob_title')),
          sub(t('ob_desc')),
        ]),
      1 => Column(mainAxisSize: MainAxisSize.min, children: [
          title(t('ob_name_q')),
          sub(t('ob_name_sub')),
          const SizedBox(height: 24),
          IosGroup(rows: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: TextField(
                controller: _nameC,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.text),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: t('ob_name_hint'),
                  hintStyle: TextStyle(color: p.mut),
                ),
                onChanged: (v) => ref.read(appProvider.notifier).setName(v.trim()),
              ),
            ),
          ]),
        ]),
      2 => Column(mainAxisSize: MainAxisSize.min, children: [
          title(t('ob_theme_q')),
          const SizedBox(height: 20),
          // معاينة حية بلون الاختيار الحالي
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: a.acc, begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('total_balance'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              const Text('12,500', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
            ]),
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 12,
            children: [for (final k in const ['blue', 'teal', 'green', 'purple', 'pink', 'orange']) swatch(k)],
          ),
          const SizedBox(height: 22),
          IosGroup(rows: [
            opt(Icons.light_mode_rounded, const Color(0xFFFF9500), t('ob_light'), theme == 'light',
                () => ref.read(appProvider.notifier).setTheme('light')),
            opt(Icons.dark_mode_rounded, const Color(0xFF5856D6), t('ob_dark'), theme == 'dark',
                () => ref.read(appProvider.notifier).setTheme('dark')),
          ]),
        ]),
      _ => Column(mainAxisSize: MainAxisSize.min, children: [
          title(t('ob_lock_q')),
          sub(t('ob_later')),
          const SizedBox(height: 24),
          IosGroup(rows: [
            opt(Icons.lock_open_rounded, const Color(0xFF8E8E93), t('lock_none'), lock == 'none',
                () => chooseLock(context, ref, 'none')),
            opt(Icons.pin_rounded, const Color(0xFF007AFF), t('lock_pin'), lock == 'pin',
                () => chooseLock(context, ref, 'pin')),
            opt(Icons.fingerprint_rounded, const Color(0xFF34C759), t('lock_bio'), lock == 'bio',
                () => chooseLock(context, ref, 'bio')),
          ]),
        ]),
    };

    // انتقال بين الخطوات: الجديدة تدخل من اليمين (أو الشمال في العربي) والقديمة تطلع
    final Widget content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) {
        final slide = Tween<Offset>(
          begin: Offset(_forward ? 0.12 : -0.12, 0),
          end: Offset.zero,
        ).animate(anim);
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: KeyedSubtree(key: ValueKey(_step), child: body),
    );

    final btn = _step == 0 ? t('ob_start') : (_step < 3 ? t('ob_next') : t('ob_finish'));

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
                  for (var i = 0; i < 4; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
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
                child: FilledButton(
                  onPressed: _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: acc,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                  ),
                  child: Text(btn,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// صف اختيار iOS مع تأثير ضغط خفيف
class _OptRow extends StatefulWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool on;
  final VoidCallback onTap;
  const _OptRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.on,
    required this.onTap,
  });

  @override
  State<_OptRow> createState() => _OptRowState();
}

class _OptRowState extends State<_OptRow> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        color: _down ? p.line.withValues(alpha: .35) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(widget.icon, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(widget.label,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: p.text)),
            ),
            AnimatedScale(
              scale: widget.on ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.elasticOut,
              child: Icon(Icons.check_rounded, color: a.acc[0], size: 22),
            ),
          ],
        ),
      ),
    );
  }
}
