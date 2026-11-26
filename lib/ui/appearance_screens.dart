import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/fonts.dart';
import '../core/theme/palette.dart';
import 'kit.dart';
import 'ios_list.dart';
import 'widgets.dart';

/// ترتيب الألوان زي القديم (من اليمين لليسار في RTL)
const _accOrder = [
  'blue', 'sky', 'indigo', 'violet', 'purple2', 'pink2',
  'rose', 'red2', 'orange2', 'amber', 'lime', 'green2',
  'emerald', 'teal2', 'cyan', 'slate', 'graphite', 'brown',
];

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

Widget _header(BuildContext context, AppScope a, String top, String big, String sub) => Column(
      children: [
        Row(
          children: [
            RoundBtn(onTap: () => Navigator.of(context).pop(), child: chev(context, color: a.pal.text)),
            Expanded(
              child: Center(
                child: Text(top, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: a.pal.text)),
              ),
            ),
            const SizedBox(width: 44),
          ],
        ),
        const SizedBox(height: 18),
        Text(big, style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: a.pal.text)),
        const SizedBox(height: 6),
        Text(sub, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: a.pal.mut)),
        const SizedBox(height: 22),
      ],
    );

Widget _card(AppScope a, List<Widget> kids) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: IosCard(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids),
      ),
    );

Widget _cardLabel(AppScope a, String s) => Padding(
      padding: const EdgeInsets.only(bottom: 14, top: 2),
      child: Text(s, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: a.pal.mut)),
    );

Widget _divider(AppScope a) => Divider(height: 1, thickness: 1, color: a.pal.line);

Widget _row(BuildContext context, AppScope a, String label, {Widget? trailing, String? value, VoidCallback? onTap}) =>
    GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 19),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: a.pal.text)),
            ),
            if (value != null)
              Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: a.pal.mut)),
            if (trailing != null) trailing,
            if (onTap != null) ...[const SizedBox(width: 6), chev(context, size: 20)],
          ],
        ),
      ),
    );

class _Swatch extends StatelessWidget {
  final String k;
  final bool selected;
  final VoidCallback onTap;
  const _Swatch({required this.k, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final g = kAccents[k]!;
    final dot = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [hexColor(g[0]), hexColor(g[1])],
        ),
      ),
      child: selected ? const Center(child: Icon(Icons.check_rounded, color: Colors.white, size: 18)) : null,
    );
    return GestureDetector(
      onTap: onTap,
      child: selected
          ? Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: a.acc[0], width: 2.5)),
              child: dot,
            )
          : dot,
    );
  }
}

Widget _swatchGrid(String? selectedKey, ValueChanged<String> onPick) => GridView.count(
      crossAxisCount: 6,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 14,
      crossAxisSpacing: 14,
      children: [
        for (final k in _accOrder) _Swatch(k: k, selected: selectedKey == k, onTap: () => onPick(k)),
      ],
    );

// =====================================================================
// المظهر
// =====================================================================
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final s = d.settings;
    final n = ref.read(appProvider.notifier);
    final mode = s.theme == 'auto' ? 'auto' : ((s.theme == 'dark' || s.theme == 'glass') ? 'dark' : 'light');
    final lg = d.rest['lg'] == 'tinted' ? 'tinted' : 'clear';
    final font = resolveFont(d.rest['font']);

    Widget tile(String k, String emoji) {
      final sel = mode == k;
      return Expanded(
        child: GestureDetector(
          onTap: () => n.setMode(k),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: sel ? a.acc[0].withValues(alpha: .12) : p.inp,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: sel ? a.acc[0] : p.line, width: sel ? 2.5 : 1),
              boxShadow: sel ? [BoxShadow(color: a.acc[0].withValues(alpha: .16), spreadRadius: 4, blurRadius: 0)] : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 6),
                  Text(t('mode_$k'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: p.text)),
                  if (sel) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(color: a.acc[0], shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded, color: Colors.white, size: 15),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              _header(context, a, t('nav_settings'), t('theme'), t('ap_sub')),
              _card(a, [
                _cardLabel(a, t('ap_style')),
                Row(
                  children: [
                    tile('light', '☀️'),
                    const SizedBox(width: 12),
                    tile('dark', '🌙'),
                    const SizedBox(width: 12),
                    tile('auto', '◐'),
                  ],
                ),
                const SizedBox(height: 8),
                _divider(a),
                _row(context, a, t('ap_glass'),
                    value: t(lg == 'tinted' ? 'glass_tint' : 'glass_clear'),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const GlassStyleScreen()))),
                _divider(a),
                _row(context, a, t('ap_font'),
                    value: font ?? t('font_system'),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const FontScreen()))),
                _divider(a),
                _row(
                  context,
                  a,
                  t('ap_colors_cust'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final c in a.acc)
                        Container(
                          width: 32,
                          height: 32,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const ColorsScreen())),
                ),
              ]),
              _card(a, [
                _cardLabel(a, t('ap_colors')),
                _swatchGrid(s.accent == 'custom' ? null : s.accent, n.setAccent),
              ]),
              _card(a, [
                _cardLabel(a, t('perf')),
                Seg2<Perf>(
                  value: s.perf,
                  onChanged: n.applyPerf,
                  items: [for (final k in Perf.values) (k, t('perf_${k.name}'))],
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// الزجاج السائل: شفاف / ملوّن
// =====================================================================
class GlassStyleScreen extends ConsumerWidget {
  const GlassStyleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final lg = d.rest['lg'] == 'tinted' ? 'tinted' : 'clear';
    final n = ref.read(appProvider.notifier);
    Widget opt(String k, String title, String sub) {
      final sel = lg == k;
      return GestureDetector(
        onTap: () => n.setRest('lg', k),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: sel ? a.acc[0].withValues(alpha: .12) : p.inp,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: sel ? a.acc[0] : p.line, width: sel ? 2.5 : 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
                    const SizedBox(height: 4),
                    Text(sub, style: TextStyle(fontSize: 14, color: p.mut)),
                  ],
                ),
              ),
              if (sel)
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(color: a.acc[0], shape: BoxShape.circle),
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 16),
                ),
            ],
          ),
        ),
      );
    }

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              _header(context, a, t('theme'), t('ap_glass'), t('glass_sub')),
              opt('clear', t('glass_clear'), t('glass_clear_sub')),
              opt('tinted', t('glass_tint'), t('glass_tint_sub')),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// الخط
// =====================================================================
class FontScreen extends ConsumerWidget {
  const FontScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final current = resolveFont(d.rest['font']) ?? 'system';
    final n = ref.read(appProvider.notifier);
    Widget opt(String key, String name, bool ok) {
      final sel = current == key;
      return GestureDetector(
        onTap: ok ? () => n.setRest('font', key) : null,
        child: Opacity(
          opacity: ok ? 1 : .45,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: sel ? a.acc[0].withValues(alpha: .12) : p.inp,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: sel ? a.acc[0] : p.line, width: sel ? 2.5 : 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
                      const SizedBox(height: 4),
                      Text(ok ? 'أبجد هوز حطي 1234 My Cash' : t('font_missing'),
                          style: TextStyle(
                              fontSize: 18,
                              color: p.mut,
                              fontFamily: (ok && key != 'system') ? key : null)),
                    ],
                  ),
                ),
                if (sel)
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(color: a.acc[0], shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 16),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              _header(context, a, t('theme'), t('ap_font'), t('font_sub')),
              opt('system', t('font_system'), true),
              for (final k in kFontFiles.keys) opt(k, k, loadedFonts.contains(k)),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(t('font_hint'), style: TextStyle(fontSize: 12, color: p.mut, height: 1.7)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// تخصيص الألوان: لون واحد أو مزج لونين
// =====================================================================
class ColorsScreen extends ConsumerStatefulWidget {
  const ColorsScreen({super.key});

  @override
  ConsumerState<ColorsScreen> createState() => _ColorsScreenState();
}

class _ColorsScreenState extends ConsumerState<ColorsScreen> {
  double _hue = 220;
  int _slot = 0;

  @override
  void initState() {
    super.initState();
    final pair = accentPair(ref.read(appProvider).settings);
    _hue = HSLColor.fromColor(pair[0]).hue;
  }

  void _apply(bool mix) {
    final n = ref.read(appProvider.notifier);
    final pair = accentPair(ref.read(appProvider).settings);
    final c = HSLColor.fromAHSL(1, _hue, .85, .55).toColor();
    if (mix) {
      final l = [_hex(pair[0]), _hex(pair[1])];
      l[_slot] = _hex(c);
      n.setAccCustom(l);
    } else {
      final c2 = HSLColor.fromAHSL(1, (_hue + 14) % 360, .85, .62).toColor();
      n.setAccCustom([_hex(c), _hex(c2)]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final s = d.settings;
    final n = ref.read(appProvider.notifier);
    final mix = d.rest['mix'] == true;
    final pair = accentPair(s);

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              _header(context, a, t('theme'), t('ap_colors_cust'), t('cc_sub')),
              _card(a, [
                Row(
                  children: [
                    Expanded(
                      child: Text(t('cc_mix'),
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.mut)),
                    ),
                    Sw2(
                      value: mix,
                      onChanged: (v) {
                        n.setRest('mix', v);
                        if (!v) {
                          _slot = 0;
                          final c = pair[0];
                          n.setAccCustom([_hex(c), _hex(c)]);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (mix)
                  Row(
                    children: [
                      for (var i = 0; i < 2; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _slot = i;
                              _hue = HSLColor.fromColor(pair[i]).hue;
                            }),
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: pair[i],
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                    color: _slot == i ? p.text : Colors.transparent, width: 3),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  )
                else
                  Container(
                    height: 60,
                    decoration: BoxDecoration(
                      color: pair[0],
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                if (mix) ...[
                  const SizedBox(height: 10),
                  Container(
                    height: 38,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: pair),
                      borderRadius: BorderRadius.circular(19),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                _HueSlider(
                  hue: _hue,
                  onChanged: (h) {
                    setState(() => _hue = h);
                    _apply(mix);
                  },
                ),
                const SizedBox(height: 16),
                Text(t('cc_note'), style: TextStyle(fontSize: 14, color: p.mut, height: 1.6)),
              ]),
              _card(a, [
                _cardLabel(a, t('ap_colors')),
                _swatchGrid(s.accent == 'custom' ? null : s.accent, (k) {
                  if (mix) {
                    final g = kAccents[k]![0];
                    final l = [_hex(pair[0]), _hex(pair[1])];
                    l[_slot] = g;
                    n.setAccCustom(l);
                  } else {
                    n.setAccent(k);
                  }
                }),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _HueSlider extends StatelessWidget {
  final double hue;
  final ValueChanged<double> onChanged;
  const _HueSlider({required this.hue, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (ctx, c) {
          final w = c.maxWidth;
          const th = 38.0;
          double toHue(double dx) => ((dx / w).clamp(0.0, 1.0) * 360).toDouble();
          final x = (hue / 360 * (w - th)).clamp(0.0, w - th).toDouble();
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => onChanged(toHue(d.localPosition.dx)),
            onPanUpdate: (d) => onChanged(toHue(d.localPosition.dx)),
            child: SizedBox(
              height: th,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    top: 5,
                    bottom: 5,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(colors: [
                          for (var i = 0; i <= 12; i++) HSLColor.fromAHSL(1, i * 30.0, 1, .5).toColor(),
                        ]),
                      ),
                    ),
                  ),
                  Positioned(
                    left: x,
                    child: Container(
                      width: th,
                      height: th,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 8, offset: const Offset(0, 2))],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
