import 'package:flutter/cupertino.dart';
import '../core/theme/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/home_prefs.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/fonts.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'home_screen.dart';
import 'home_styles.dart';
import 'kit.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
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
                child: Text(top, style: TextStyle(fontSize: Fs.titleL, fontWeight: FontWeight.w700, color: a.pal.text)),
              ),
            ),
            const SizedBox(width: 44),
          ],
        ),
        const SizedBox(height: 18),
        Text(big, style: TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: a.pal.text)),
        const SizedBox(height: 6),
        Text(sub, textAlign: TextAlign.center, style: TextStyle(fontSize: Fs.bodyL, color: a.pal.mut)),
        const SizedBox(height: 22),
      ],
    );

/// صف اختيار iOS: عنوان + سطر وصف اختياري + علامة صح عادية (بدون دايرة) على المختار
Widget _selRow(AppScope a, String title, String sub, bool sel, VoidCallback? onTap,
        {TextStyle? subStyle}) =>
    PressHighlight(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w500, color: a.pal.text)),
                  if (sub.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(sub, style: subStyle ?? TextStyle(fontSize: Fs.bodyS, color: a.pal.mut)),
                  ],
                ],
              ),
            ),
            if (sel) Icon(CupertinoIcons.checkmark_alt, size: 20, color: a.acc[0]),
          ],
        ),
      ),
    );

Widget _footnote(AppScope a, String s) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Text(s, style: TextStyle(fontSize: Fs.sub, color: a.pal.mut, height: 1.5)),
    );

/// (237) عنوان قسم برّه الكارت، زي iOS Settings
Widget _section(AppScope a, String s) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 7),
      child: Text(s,
          style: TextStyle(fontSize: Fs.sub, fontWeight: FontWeight.w600, color: a.pal.mut)),
    );

/// (237) صف بمفتاح: نفس مقاسات IosRow بالظبط، والمفتاح في آخر الصف
Widget _switchRow(AppScope a, IconData icon, Color color, String label, bool value,
        ValueChanged<bool> onChanged, {String? sub}) =>
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(7)),
            child: Icon(icon, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: sub == null
                ? Text(label,
                    style: TextStyle(
                        fontSize: Fs.title, fontWeight: FontWeight.w500, color: a.pal.text))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: TextStyle(
                              fontSize: Fs.title,
                              fontWeight: FontWeight.w500,
                              color: a.pal.text)),
                      const SizedBox(height: 2),
                      Text(sub,
                          style: TextStyle(fontSize: 12.5, color: a.pal.mut, height: 1.4)),
                    ],
                  ),
          ),
          IosSwitch(value: value, onChanged: onChanged, haptic: false),
        ],
      ),
    );

/// (237) قوة التمويه: عنوان صغير + سلايدر تحته، وبيهتا كله لما التمويه مقفول
Widget _blurRow(AppScope a, bool enabled, double value, ValueChanged<double> onChanged) => Opacity(
      opacity: enabled ? 1 : .45,
      child: IgnorePointer(
        ignoring: !enabled,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 42),
                child: Text(a.tr.t('look_blur'),
                    style: TextStyle(fontSize: Fs.body, color: a.pal.mut)),
              ),
              // (243) سلايدر المظهر بمقبض رمادي فاتح بدل الأبيض
              SizedBox(
                height: 28,
                child: _AppSlider(
                  value: value,
                  min: 0,
                  max: 2,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ),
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
      child: Text(s, style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w600, color: a.pal.mut)),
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
    final d = ref.watch(appProvider);
    final s = d.settings;
    final n = ref.read(appProvider.notifier);
    final mode = s.theme == 'auto' ? 'auto' : ((s.theme == 'dark' || s.theme == 'glass') ? 'dark' : 'light');
    final font = resolveFont(d.rest['font']);
    // (245) التمويه: مفتوح ولا مقفول + القوة المحفوظة (القيمة ما بتتغيّرش لو مقفول)
    final blurOn = d.rest['noBlur'] != true;
    final hw = HomeWidgets.from(d.rest);
    final blurAmt =
        (double.tryParse('${d.rest['blurScale'] ?? ''}') ?? 1.0).clamp(0, 2).toDouble();

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              _header(context, a, t('nav_settings'), t('theme'), t('ap_sub')),
              // (237) المظهر اتعمل من جديد على شكل iOS: كروت IosGroup مقصوصة
              // على الخلفية الرمادية، وعناوين الأقسام برّه الكارت، وأيقونة
              // مربعة ملوّنة في بداية كل صف. مربعات «النمط» الثلاثة اتشالت
              // وبقت صف واحد بيفتح شاشة اختيار بعلامة صح (زي شاشة الخط).
              // (245) الشكل: تلات معاينات حقيقية في صف واحد، واسم كل واحد تحته
              _section(a, t('ap_home_style')),
              IosGroup(rows: [
                _styleCard(context, ref, HomeStyle.of(d.rest['homeStyle'])),
              ]),
              // (246) الرئيسية: ودجات اختيارية، مقفولة افتراضيًا
              _section(a, t('ap_sec_home')),
              IosGroup(rows: [
                IosRow(
                  icon: Icons.widgets_rounded,
                  color: const Color(0xFF34C759),
                  label: t('ap_widgets'),
                  value: hw.onCount == 0
                      ? t('ap_widgets_off')
                      : t('ap_widgets_on').replaceFirst('{n}', d2a(hw.onCount)),
                  onTap: () => _push(context, const _WidgetsScreen()),
                ),
              ]),
              // (245) العرض: كل صف بيورّي القيمة الحالية وبيفتح صفحته
              _section(a, t('ap_display')),
              IosGroup(rows: [
                IosRow(
                  icon: Icons.brightness_6_rounded,
                  color: const Color(0xFF5E5CE6),
                  label: t('ap_style'),
                  value: t('mode_$mode'),
                  onTap: () => _push(context, const ModePickerScreen()),
                ),
                IosRow(
                  icon: Icons.layers_rounded,
                  color: const Color(0xFF34C759),
                  label: t('ap_cards'),
                  value: d.rest['deckFlat'] == true ? t('ap_cards_flat') : t('ap_cards_stacked'),
                  onTap: () => _push(
                      context,
                      _OptionScreen(
                        title: t('ap_cards'),
                        value: d.rest['deckFlat'] == true ? 'flat' : 'stacked',
                        items: [
                          ('stacked', t('ap_cards_stacked')),
                          ('flat', t('ap_cards_flat')),
                        ],
                        onPick: (v) => n.setDeckFlat(v == 'flat'),
                      )),
                ),
                IosRow(
                  icon: Icons.water_drop_rounded,
                  color: const Color(0xFF0A84FF),
                  label: t('ap_dock'),
                  value: d.rest['liquidGlass'] == false ? t('ap_dock_plain') : t('perf_glass'),
                  onTap: () => _push(
                      context,
                      _OptionScreen(
                        title: t('ap_dock'),
                        value: d.rest['liquidGlass'] == false ? 'plain' : 'glass',
                        items: [
                          ('plain', t('ap_dock_plain')),
                          ('glass', t('perf_glass')),
                        ],
                        onPick: (v) => n.setRest('liquidGlass', v == 'glass'),
                      )),
                ),
                // (245) التمويه: القيمة بتورّي «مغلق» بس لما يكون مقفول،
                // ولما يكون شغال بتورّي القوة لوحدها
                IosRow(
                  icon: Icons.blur_on_rounded,
                  color: const Color(0xFF30B0C7),
                  label: t('ap_blur'),
                  value: blurOn ? d2a(blurAmt.toStringAsFixed(2)) : t('ap_off'),
                  onTap: () => _push(context, const _BlurScreen()),
                ),
              ]),
              // (245) الخط والألوان
              _section(a, t('ap_sec_font')),
              IosGroup(rows: [
                IosRow(
                  icon: Icons.format_size_rounded,
                  color: const Color(0xFFFF9500),
                  label: t('ap_font'),
                  value: font ?? t('font_system'),
                  onTap: () => _push(context, const FontScreen()),
                ),
                IosRow(
                  icon: Icons.palette_rounded,
                  color: const Color(0xFFFF375F),
                  label: t('ap_colors_cust'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final c in a.acc)
                        Container(
                          width: 26,
                          height: 26,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  onTap: () => _push(context, const ColorsScreen()),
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
// اختيار النمط (237): صف واحد في المظهر بيفتح الصفحة دي، وعلامة صح على المختار
// =====================================================================
class ModePickerScreen extends ConsumerWidget {
  const ModePickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final mode = d.settings.theme == 'auto'
        ? 'auto'
        : ((d.settings.theme == 'dark' || d.settings.theme == 'glass') ? 'dark' : 'light');
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: LargeTitlePage(
            title: t('ap_style'),
            leading: const IosBackButton(),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 40),
              children: [
                IosGroup(dividerIndent: 16, rows: [
                  for (final k in const ['auto', 'dark', 'light'])
                    _selRow(a, t('mode_$k'), '', mode == k, () => n.setMode(k)),
                ]),
              ],
            ),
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
      return Opacity(
        opacity: ok ? 1 : .45,
        child: _selRow(
          a,
          name,
          ok ? (a.tr.isAr ? 'أبجد هوز حطي 1234 My Cash' : 'The quick brown fox 1234 My Cash') : t('font_missing'),
          current == key,
          ok ? () => n.setRest('font', key) : null,
          subStyle: TextStyle(
              fontSize: Fs.title,
              color: p.mut,
              fontFamily: (ok && key != 'system') ? key : null),
        ),
      );
    }

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: LargeTitlePage(
            title: t('ap_font'),
            leading: const IosBackButton(),
            body: ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 40),
            children: [
              IosGroup(dividerIndent: 16, rows: [
                opt('system', t('font_system'), true),
                for (final k in kFontFiles.keys) opt(k, k, loadedFonts.contains(k)),
              ]),
              _footnote(a, t('font_sub')),
              _footnote(a, t('font_hint')),
            ],
          ),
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
                                borderRadius: BorderRadius.circular(Rd.xxl),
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
                Text(t('cc_note'), style: TextStyle(fontSize: Fs.bodyS, color: p.mut, height: 1.6)),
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
                        borderRadius: BorderRadius.circular(Rd.l),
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

// =====================================================================
// (243) شكل الشاشة الرئيسية + الكروت + الدوك
// =====================================================================

/// كارت الأشكال: تلات صور مصغّرة جنب بعض، المختار عليه إطار وعلامة صح.
Widget _styleCard(BuildContext context, WidgetRef ref, HomeStyle cur) => Padding(
      padding: const EdgeInsets.all(14),
      // (245) التلاتة بيملوا عرض الكارت بالتساوي، بنسبة 1:1.34 زي الموك
      child: LayoutBuilder(builder: (ctx, c) {
        final tw = ((c.maxWidth - 20) / 3).clamp(56.0, 140.0).toDouble();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final s in HomeStyle.all)
              _StyleThumb(
                style: s,
                selected: s == cur,
                width: tw,
                height: tw * 1.34,
                onTap: () => _openStyleSheet(context, ref, cur),
              ),
          ],
        );
      }),
    );

Future<void> _openStyleSheet(BuildContext context, WidgetRef ref, HomeStyle cur) =>
    showAppSheet(context, _StyleSheet(current: cur), compact: true);

/// شيت اختيار الشكل: نفس التلاتة بس أكبر، والضغط بيحفظ فورًا ويقفل.
class _StyleSheet extends ConsumerWidget {
  final HomeStyle current;
  const _StyleSheet({required this.current});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(t('ap_home_style'),
              style: TextStyle(
                  fontSize: Fs.title, fontWeight: FontWeight.w700, color: p.text)),
          const SizedBox(height: 16),
          // العرض بيتقاس على الشاشة (أقصى 114) عشان ما يفيضش على الأجهزة الضيقة
          LayoutBuilder(builder: (ctx, c) {
            final tw = ((c.maxWidth - 16) / 3).clamp(56.0, 114.0).toDouble();
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final s in HomeStyle.all)
                  _StyleThumb(
                    style: s,
                    selected: s == current,
                    width: tw,
                    height: tw * 2.21,
                    onTap: () {
                      ref.read(appProvider.notifier).setHomeStyle(s.key);
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

/// (244) صورة مصغّرة لشكل الشاشة الرئيسية — الشاشة الحقيقية نفسها
/// (HomeScreen) مصغّرة بـFittedBox، فمش ممكن تختلف عن الشكل اللي هيتطبّق.
class _StyleThumb extends StatelessWidget {
  final HomeStyle style;
  final bool selected;
  final double width, height;
  final VoidCallback? onTap;
  const _StyleThumb({
    required this.style,
    required this.selected,
    required this.width,
    required this.height,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: width,
            height: height,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                  color: selected ? a.acc[0] : p.line,
                  width: selected ? 2.2 : 1),
            ),
            // (244) المصغّر بقى الشاشة نفسها مصغّرة، مش رسمة
            child: HomeStyleMini(style: style),
          ),
          if (selected)
            Positioned(
              left: 7,
              top: 7,
              child: Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration:
                    BoxDecoration(shape: BoxShape.circle, color: a.acc[0]),
                child: const Icon(Icons.check_rounded,
                    size: 12, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}

/// (243) سلايدر المظهر: مسار رمادي والمقبض #E9E9EB بحد رفيع وظل خفيف.
/// المقبض الأبيض القديم كان بيختفي على الكارت الأبيض في الوضع الفاتح.
class _AppSlider extends StatelessWidget {
  final double value, min, max;
  final ValueChanged<double> onChanged;
  const _AppSlider({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dark = p.text.computeLuminance() > 0.5;
    const th = 28.0;
    return LayoutBuilder(builder: (ctx, c) {
      final w = c.maxWidth;
      double at(double dx) {
        final f = (dx / w).clamp(0.0, 1.0).toDouble();
        final t = rtl ? 1 - f : f;
        return (min + (max - min) * t).clamp(min, max).toDouble();
      }

      final f = ((value - min) / (max - min)).clamp(0.0, 1.0).toDouble();
      final x = (w * (rtl ? 1 - f : f)).clamp(0.0, w).toDouble();
      final knob = (x - 11).clamp(0.0, w - 22).toDouble();
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => onChanged(at(d.localPosition.dx)),
        onHorizontalDragUpdate: (d) => onChanged(at(d.localPosition.dx)),
        child: SizedBox(
          height: th,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: (th - 4) / 2,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFD1D1D6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Positioned(
                left: rtl ? 0 : x,
                right: rtl ? w - x : 0,
                top: (th - 4) / 2,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: a.acc[0],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Positioned(
                left: knob,
                top: (th - 22) / 2,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFE9E9EB),
                    border: Border.all(
                        color: dark
                            ? const Color(0xFF6E6E74)
                            : const Color(0xFFCECED3),
                        width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: dark ? .45 : .18),
                        blurRadius: 4,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

// =====================================================================
// (245) صفحات فرعية للقالب الجديد: أي صف ليه تفاصيل بيفتح صفحته ويرجع.
// الانتقال نفسه من الثيم (IosRightTransitionsBuilder) — سحب من الجنب،
// والرجوع بسحب الحافة عن طريق EdgeBack.
// =====================================================================
Future<void> _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// صفحة اختيار عامة: عنوان + خيارات بعلامة صح، والاختيار بيحفظ ويرجع فورًا.
class _OptionScreen extends StatelessWidget {
  final String title;
  final String value;
  final List<(String, String)> items;
  final ValueChanged<String> onPick;
  const _OptionScreen(
      {required this.title, required this.value, required this.items, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              _header(context, a, a.tr.t('theme'), title, ''),
              IosGroup(rows: [
                for (final it in items)
                  _selRow(a, it.$2, '', it.$1 == value, () {
                    onPick(it.$1);
                    Navigator.of(context).pop();
                  }),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

/// (246) ودجات الرئيسية: تلات مفاتيح في مكان واحد، كلهم مقفولين افتراضيًا.
class _WidgetsScreen extends ConsumerWidget {
  const _WidgetsScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final hw = HomeWidgets.from(d.rest);
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              _header(context, a, t('theme'), t('ap_widgets'), ''),
              IosGroup(rows: [
                _switchRow(a, Icons.chat_bubble_rounded, const Color(0xFF0A84FF),
                    t('w_sms'), hw.sms, (v) => n.setHomeWidget('sms', v),
                    sub: t('w_note_sms')),
                _switchRow(a, Icons.help_outline_rounded, const Color(0xFFA56E3C),
                    t('w_daily'), hw.daily, (v) => n.setHomeWidget('daily', v),
                    sub: t('w_note_daily')),
                _switchRow(a, Icons.notifications_active_rounded, const Color(0xFFFF9500),
                    t('w_subs'), hw.subs, (v) => n.setHomeWidget('subs', v),
                    sub: t('w_note_subs')),
              ]),
              _footnote(a, t('ap_widgets_foot')),
            ],
          ),
        ),
      ),
    );
  }
}

/// صفحة التمويه: المفتاح والقوة في صفحة واحدة، والقوة بتهتا لما المفتاح مقفول.
class _BlurScreen extends ConsumerWidget {
  const _BlurScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final on = d.rest['noBlur'] != true;
    final amt =
        (double.tryParse('${d.rest['blurScale'] ?? ''}') ?? 1.0).clamp(0, 2).toDouble();
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              _header(context, a, t('theme'), t('ap_blur'), ''),
              IosGroup(rows: [
                _switchRow(a, Icons.blur_on_rounded, const Color(0xFF30B0C7), t('ap_blur'), on,
                    (v) => n.setRest('noBlur', !v)),
                _blurRow(a, on, amt, (v) => n.setRest('blurScale', v.toStringAsFixed(2))),
              ]),
              _footnote(a, t('ap_glass_foot')),
            ],
          ),
        ),
      ),
    );
  }
}
