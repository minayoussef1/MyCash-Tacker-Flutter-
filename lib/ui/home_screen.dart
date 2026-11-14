import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'widgets.dart';

/// شاشة اختبار المرحلة 0: بتجرّب الثيمات والأداء واللغة والتخزين.
/// هتتبدّل بالرئيسية الحقيقية في المرحلة 1.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final s = d.settings;

    Widget section(String title, Widget body) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15, color: p.mut)),
                const SizedBox(height: 10),
                body,
              ],
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 130),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('app_name'),
                  style: TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w800, color: p.text)),
              const SizedBox(height: 6),
              Text(t('phase0'), style: TextStyle(color: p.mut)),
            ],
          ),
        ),
        section(
          t('theme'),
          Seg<String>(
            value: s.theme,
            onChanged: n.setTheme,
            items: [
              for (final k in ['glass', 'glasslight', 'dark', 'light', 'auto'])
                (k, t('theme_$k')),
            ],
          ),
        ),
        section(
          t('perf'),
          Seg<Perf>(
            value: s.perf,
            onChanged: n.setPerf,
            items: [for (final k in Perf.values) (k, t('perf_${k.name}'))],
          ),
        ),
        section(
          t('language'),
          Seg<String>(
            value: s.lang,
            onChanged: n.setLang,
            items: const [('ar', 'العربية'), ('en', 'English')],
          ),
        ),
        section(
          t('accent'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final k in kAccents.keys.take(12))
                GestureDetector(
                  onTap: () => n.setAccent(k),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [
                        hexColor(kAccents[k]![0]),
                        hexColor(kAccents[k]![1]),
                      ]),
                      border: Border.all(
                        color: s.accent == k ? p.text : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        section(
          t('storage_test'),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${t('tx_count')}: ${d.tx.length}',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700, color: p.text)),
              const SizedBox(height: 4),
              Text(t('storage_hint'),
                  style: TextStyle(color: p.mut, fontSize: 12)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _btn(a, t('add_test'), n.addTestTx, true),
                _btn(a, t('clear_test'), n.clearTestTx, false),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _btn(AppScope a, String label, VoidCallback f, bool primary) =>
      GestureDetector(
        onTap: f,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: primary ? LinearGradient(colors: a.acc) : null,
            color: primary ? null : a.pal.inp,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: primary ? Colors.transparent : a.pal.line),
          ),
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: primary ? Colors.white : a.pal.text)),
        ),
      );
}
