import 'package:flutter/cupertino.dart';
import '../core/theme/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/strings.dart';
import '../core/logic/home_prefs.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/fonts.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'home_screen.dart';
import 'home_styles.dart';
import 'kit.dart';
import 'look_widgets.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'stack_menu.dart';
import 'widgets.dart';

/// ترتيب الألوان زي القديم (من اليمين لليسار في RTL)
const _accOrder = [
  'blue', 'sky', 'indigo', 'violet', 'purple2', 'pink2',
  'rose', 'red2', 'orange2', 'amber', 'lime', 'green2',
  'emerald', 'teal2', 'cyan', 'slate', 'graphite', 'brown',
];

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

// (312) P3-12: سطر صغير رمادي تحت عنوان الشاشة.
// (369) العنوان بقى على الناف بار المشترك، والسطر فضل أول سطر في المحتوى
// تحت البار — نفس النص ونفس الستايل، مكانه بس اللي اتحرك.
Widget _subLine(AppScope a, String sub) => sub.isEmpty
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.only(bottom: Sp.x18),
        child: Text(sub,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: Fs.sub, color: a.pal.mut)),
      );

/// صف اختيار iOS: عنوان + سطر وصف اختياري + علامة صح عادية (بدون دايرة) على المختار
Widget _selRow(AppScope a, String title, String sub, bool sel, VoidCallback? onTap,
        {TextStyle? subStyle}) =>
    PressHighlight(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x12),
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
      padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, Sp.x14),
      child: Text(s, style: TextStyle(fontSize: Fs.sub, color: a.pal.mut, height: 1.5)),
    );

/// (237) عنوان قسم برّه الكارت، زي iOS Settings
Widget _section(AppScope a, String s) => Padding(
      padding: const EdgeInsets.only(top: Sp.x8, bottom: 7),
      child: Text(s,
          style: TextStyle(fontSize: Fs.sub, fontWeight: FontWeight.w600, color: a.pal.mut)),
    );

/// (237) صف بمفتاح: نفس مقاسات IosRow بالظبط، والمفتاح في آخر الصف
Widget _switchRow(AppScope a, IconData icon, Color color, String label, bool value,
        ValueChanged<bool> onChanged, {String? sub}) =>
    // (371) الصف والمفتاح عقدة واحدة: الاسم من الصف والحالة من المفتاح.
    MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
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
    ),
    );

/// (237) قوة التمويه: عنوان صغير + سلايدر تحته، وبيهتا كله لما التمويه مقفول
Widget _card(AppScope a, List<Widget> kids) => Padding(
      padding: const EdgeInsets.only(bottom: Sp.x16),
      child: IosCard(
        padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x16, Sp.x18, Sp.x16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: kids),
      ),
    );

Widget _cardLabel(AppScope a, String s) => Padding(
      padding: const EdgeInsets.only(bottom: Sp.x14, top: Sp.x2),
      child: Text(s, style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w600, color: a.pal.mut)),
    );

/// (372) أسماء الألوان اللي قارئ الشاشة بيقولها — التدرّج بيتسمى ككل،
/// مش نصه. الأسماء اللي مش في الخريطة بتترجع باسمها اللاتيني.
const Map<String, (String ar, String en)> kAccNames = {
  'blue': ('أزرق', 'Blue'),
  'teal': ('تركوازي', 'Teal'),
  'green': ('أخضر', 'Green'),
  'purple': ('بنفسجي وردي', 'Purple pink'),
  'pink': ('وردي', 'Pink'),
  'red': ('أحمر برتقالي', 'Red orange'),
  'orange': ('برتقالي', 'Orange'),
  'sky': ('سماوي', 'Sky'),
  'indigo': ('نيلي', 'Indigo'),
  'violet': ('بنفسجي', 'Violet'),
  'purple2': ('بنفسجي فاتح', 'Light purple'),
  'pink2': ('وردي فاتح', 'Light pink'),
  'rose': ('زهري', 'Rose'),
  'red2': ('أحمر غامق', 'Deep red'),
  'orange2': ('برتقالي فاتح', 'Light orange'),
  'amber': ('عنبري', 'Amber'),
  'lime': ('ليموني', 'Lime'),
  'green2': ('أخضر غامق', 'Dark green'),
  'emerald': ('زمردي', 'Emerald'),
  'teal2': ('تركوازي غامق', 'Dark teal'),
  'cyan': ('أزرق سماوي', 'Cyan'),
  'slate': ('رمادي مزرق', 'Blue grey'),
  'graphite': ('جرافيت', 'Graphite'),
  'brown': ('بني', 'Brown'),
  'sunset': ('غروب', 'Sunset'),
  'ocean': ('محيط', 'Ocean'),
  'aurora': ('شفق', 'Aurora'),
  'berry': ('توتي', 'Berry'),
  'mint': ('نعناعي', 'Mint'),
  'flame': ('لهبي', 'Flame'),
  'candy': ('كاندي', 'Candy'),
  'gold': ('ذهبي', 'Gold'),
  'midnight': ('ليلي', 'Midnight'),
  'peach': ('خوخي', 'Peach'),
  'lagoon': ('بحيرة', 'Lagoon'),
  'cherry': ('كرزي', 'Cherry'),
};

/// (372) نص ثنائي اللغة للـsemantics جوه ملف مش بيستخدم `_s`.
String _s2(AppScope a, String ar, String en) => a.tr.isAr ? ar : en;

/// (372) اسم اللون من الخريطة، وباسمه اللاتيني لو مش موجود فيها.
String _accLabel(String k, bool ar) {
  final n = kAccNames[k];
  return n == null ? k : (ar ? n.$1 : n.$2);
}

class _Swatch extends StatelessWidget {
  final String k;
  final bool selected;
  final VoidCallback onTap;
  const _Swatch({required this.k, required this.selected, required this.onTap});

  /// (372) الاسم والموضع: «أزرق، ١ من ٣٦» بدل «زرار» من غير اسم.
  String _name(bool ar) {
    final n = kAccNames[k];
    return n == null ? k : (ar ? n.$1 : n.$2);
  }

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
      child: selected ? const Center(child: Icon(CupertinoIcons.checkmark, color: Colors.white, size: 18)) : null,
    );
    final pos = _accOrder.indexOf(k) + 1;
    return Semantics(
      button: true,
      selected: selected,
      label: '${_name(a.tr.isAr)}، ${d2a(pos)} ${a.tr.isAr ? 'من' : 'of'} ${d2a(_accOrder.length)}',
      child: GestureDetector(
      onTap: onTap,
      child: selected
          ? Container(
              padding: const EdgeInsets.all(Sp.x3),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: a.acc[0], width: 2.5)),
              child: dot,
            )
          : dot,
      ),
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
    final p = a.pal;
    final langName = Tr.langs
        .firstWhere((l) => l.$1 == s.lang, orElse: () => ('en', 'English'))
        .$2;
    double sc(String k, double lo, double hi) =>
        (double.tryParse('${d.rest[k] ?? ''}') ?? 1.0).clamp(lo, hi).toDouble();
    final fontScale = sc('fontScale', 0.85, 1.40);
    final uiZoom = sc('uiZoom', 0.85, 1.15);
    void setScale(String k, double v) => n.setRest(k, v.toStringAsFixed(2));

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('theme'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 40),
          children: [
            _subLine(a, t('ap_sub')),

            // (349) شاشة المظهر اتعملت من جديد: أربع مجموعات، ١٢ صف،
            // شاشة واحدة. «التخصيص» اتشال، و«شكل الكروت» بقى كونترول
            // واحد (homeStyle) بدل تلاتة، والتمويه بقى مغلق/خفيف/قوي.
            _section(a, t('sec_theme')),
            IosGroup(rows: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Sp.x14, vertical: Sp.x10),
                child: Row(children: [
                  Text(t('theme'),
                      style: TextStyle(
                          fontSize: Fs.body,
                          fontWeight: FontWeight.w500,
                          color: p.text)),
                  const Spacer(),
                  SizedBox(
                    width: 186,
                    child: IosSegment<String>(
                      items: [
                        ('light', t('mode_light')),
                        ('dark', t('mode_dark')),
                        ('auto', t('mode_auto')),
                      ],
                      value: mode,
                      haptic: false,
                      onChanged: (v) => n.setMode(v),
                    ),
                  ),
                ]),
              ),
              IosRow(
                icon: CupertinoIcons.globe,
                color: const Color(0xFF30B0C7),
                label: t('language'),
                value: langName,
                onTap: () => pickLang(context, ref),
              ),
              // (349) سواتشات الأكسنت inline، والمختار عليه رينج. الضغط على
              // سواتش بيغيّر اللون فورًا، والضغط على الصف بيفتح الألوان
              // المتقدمة (لون الكارت والحواف) — الحاجتين اللي كانوا في
              // «التخصيص» وبس.
              IosRow(
                icon: CupertinoIcons.paintbrush_fill,
                color: const Color(0xFFFF375F),
                label: t('ap_accent'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final k in _accOrder.take(6))
                      // (372) السواتش هنا كمان بيتقرا باسمه وموضعه من الستة
                      // اللي في الصف، مش «زرار» من غير اسم.
                      Semantics(
                        button: true,
                        selected: s.accent == k,
                        label: '${_accLabel(k, a.tr.isAr)}، '
                            '${d2a(_accOrder.take(6).toList().indexOf(k) + 1)} '
                            '${a.tr.isAr ? 'من' : 'of'} ${d2a(6)}',
                        child: GestureDetector(
                        onTap: () => n.setAccent(k),
                        child: Container(
                          width: 24,
                          height: 24,
                          margin: const EdgeInsets.only(left: Sp.x6),
                          decoration: BoxDecoration(
                            color: hexColor(kAccents[k]![0]),
                            shape: BoxShape.circle,
                            border: s.accent == k
                                ? Border.all(color: p.text, width: 2)
                                : null,
                          ),
                        ),
                      ),
                      ),
                  ],
                ),
                onTap: () => _push(context, const AdvancedColorsScreen()),
              ),
            ]),

            _section(a, t('sec_size')),
            IosGroup(rows: [
              ScaleRow(
                icon: CupertinoIcons.textformat_size,
                color: const Color(0xFF007AFF),
                label: t('look_font_scale'),
                value: fontScale,
                min: 0.85,
                max: 1.40,
                onChanged: (v) => setScale('fontScale', v),
              ),
              ScaleRow(
                icon: CupertinoIcons.arrow_down_right_arrow_up_left,
                color: const Color(0xFF34C759),
                label: t('look_ui_zoom'),
                value: uiZoom,
                min: 0.85,
                max: 1.15,
                onChanged: (v) => setScale('uiZoom', v),
              ),
              IosRow(
                icon: CupertinoIcons.textformat_size,
                color: const Color(0xFFFF9500),
                label: t('ap_font'),
                value: font ?? t('font_system'),
                onTap: () => _push(context, const FontScreen()),
              ),
            ]),
            // (349) إعادة الضبط: زر نص عادي تحت المجموعة، مش كارت بيبان صف.
            Padding(
              padding: const EdgeInsets.only(bottom: Sp.x16),
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    setScale('fontScale', 1.0);
                    setScale('uiZoom', 1.0);
                    setScale('blurScale', 1.0);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Sp.x12, vertical: Sp.x6),
                    child: Text(
                      t('look_reset'),
                      style: TextStyle(
                          fontSize: Fs.body,
                          fontWeight: FontWeight.w600,
                          color: accentTextOn(a.pal, a.acc[0])),
                    ),
                  ),
                ),
              ),
            ),

            _section(a, t('ap_sec_home')),
            IosGroup(rows: [
              // (349) كونترول واحد لشكل الكروت. StackPicker وصف «الكروت»
              // اتشالوا: التلاتة كانوا بيكتبوا في متغيرين مختلفين.
              _styleCard(context, ref, HomeStyle.of(d.rest['homeStyle'])),
              IosRow(
                icon: CupertinoIcons.square_grid_2x2,
                color: const Color(0xFF34C759),
                label: t('ap_widgets'),
                value: hw.onCount == 0
                    ? t('ap_widgets_off')
                    : t('ap_widgets_on').replaceFirst('{n}', d2a(hw.onCount)),
                onTap: () => _push(context, const WidgetsScreen()),
              ),
              // (351) مفاتيح الرئيسية انتقلت هنا من شاشة «الرئيسية» القديمة:
              // باب واحد لشكل الرئيسية بدل اتنين.
              _switchRow(a, CupertinoIcons.sun_max_fill, const Color(0xFFFF9500),
                  t('tg_verdict'), d.rest['showVerdict'] != false,
                  (v) => n.setRest('showVerdict', v)),
              _switchRow(a, CupertinoIcons.chart_bar_fill, const Color(0xFF5856D6),
                  t('tg_forecast'), d.rest['showForecast'] != false,
                  (v) => n.setRest('showForecast', v)),
              _switchRow(a, CupertinoIcons.creditcard_fill, const Color(0xFFFF3B30),
                  t('tg_debts'), d.rest['showDebts'] != false,
                  (v) => n.setRest('showDebts', v)),
              _switchRow(a, CupertinoIcons.calendar, const Color(0xFF34C759),
                  t('home_monthrep'), d.rest['monthRep'] != false,
                  (v) => n.setRest('monthRep', v)),
            ]),

            _section(a, t('sec_effects')),
            IosGroup(rows: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Sp.x14, vertical: Sp.x10),
                // (373) الصف والمفتاح عقدة واحدة.
                child: MergeSemantics(child: Row(children: [
                  Icon(CupertinoIcons.drop_fill,
                      size: 17, color: const Color(0xFF0A84FF)),
                  const SizedBox(width: Sp.x12),
                  Expanded(
                    child: Text(t('perf_glass'),
                        style: TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w500,
                            color: p.text)),
                  ),
                  IosSwitch(
                    label: t('perf_glass'),
                    key: const ValueKey('glass-dock-switch'),
                    value: d.rest['liquidGlass'] != false,
                    haptic: false,
                    onChanged: (v) => n.setRest('liquidGlass', v),
                  ),
                ])),
              ),
              IosRow(
                icon: CupertinoIcons.circle_grid_hex,
                color: const Color(0xFF30B0C7),
                label: t('ap_blur'),
                value: !blurOn
                    ? t('ap_off')
                    : (blurAmt < .8 ? t('ap_blur_soft') : t('ap_blur_strong')),
                onTap: () => _push(
                    context,
                    _OptionScreen(
                      title: t('ap_blur'),
                      value: !blurOn
                          ? 'off'
                          : (blurAmt < .8 ? 'soft' : 'strong'),
                      items: [
                        ('off', t('ap_off')),
                        ('soft', t('ap_blur_soft')),
                        ('strong', t('ap_blur_strong')),
                      ],
                      // (351) كاتب واحد للتمويه في التطبيق كله.
                      onPick: (v) => n.setBlur(v),
                    )),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Sp.x14, vertical: Sp.x10),
                // (373) الصف والمفتاح عقدة واحدة.
                child: MergeSemantics(child: Row(children: [
                  Icon(CupertinoIcons.bolt_slash_fill,
                      size: 17, color: const Color(0xFFFF9500)),
                  const SizedBox(width: Sp.x12),
                  Expanded(
                    child: Text(t('perf_no_anim'),
                        style: TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w500,
                            color: p.text)),
                  ),
                  IosSwitch(
                    label: t('perf_no_anim'),
                    value: d.rest['noAnim'] == true,
                    haptic: false,
                    onChanged: (v) => n.setRest('noAnim', v),
                  ),
                ])),
              ),
              // (349) شكل الأرقام بيحجز مكانه دايمًا: قبل كده كان بيظهر
              // بلغة عربي بس، فأي تغيير لغة كان بيزحزح كل اللي تحته.
              IosRow(
                icon: CupertinoIcons.number,
                color: a.acc[0],
                label: t('digits_title'),
                value: d.rest['digits'] == 'arabic'
                    ? t('digits_arabic')
                    : t('digits_western'),
                onTap: () => _push(
                    context,
                    _OptionScreen(
                      title: t('digits_title'),
                      value:
                          d.rest['digits'] == 'arabic' ? 'arabic' : 'western',
                      items: [
                        ('western', t('digits_western')),
                        ('arabic', t('digits_arabic')),
                      ],
                      onPick: (v) => n.setRest('digits', v),
                    )),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// (349) ألوان متقدمة: الحاجتين الوحيدتين اللي كانوا في «التخصيص» وبس
// (لون الكارت والحواف)، من صف لون الأكسنت. الشبكة الكاملة في ColorsScreen.
// =====================================================================
class AdvancedColorsScreen extends ConsumerWidget {
  const AdvancedColorsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final p = a.pal;
    final cardHex = '${d.rest['cardTint'] ?? ''}'.trim();
    final cardTint =
        (cardHex.length == 7 || cardHex.length == 9) ? hexColor(cardHex) : null;
    final corner =
        (double.tryParse('${d.rest['cardCorner'] ?? ''}') ?? Rd.l).clamp(0, 28).toDouble();

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('adv_colors'),
          padding: const EdgeInsets.fromLTRB(0, Sp.x10, 0, Sp.x28),
          children: [
            IosGroup(rows: [
              IosRow(
                icon: CupertinoIcons.paintbrush_fill,
                color: const Color(0xFFFF375F),
                label: t('ap_colors_cust'),
                onTap: () => _push(context, const ColorsScreen()),
              ),
              IosRow(
                icon: CupertinoIcons.rectangle_fill,
                color: a.acc[0],
                label: t('cust_card_color'),
                trailing: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: cardTint == null ? iosSurfaceOf(p) : (p.card ?? cardTint),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: p.line),
                  ),
                ),
                onTap: () => _push(context, const CardColourScreen()),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Sp.x14, vertical: Sp.x4),
                child: Row(children: [
                  Icon(CupertinoIcons.rectangle,
                      size: 17, color: const Color(0xFF30B0C7)),
                  const SizedBox(width: Sp.x12),
                  Text(t('cust_corners'),
                      style: TextStyle(
                          fontSize: Fs.body,
                          fontWeight: FontWeight.w500,
                          color: p.text)),
                  Expanded(
                    child: Slider(
                      value: corner,
                      min: 0,
                      max: 28,
                      divisions: 28,
                      onChanged: (v) =>
                          n.setRest('cardCorner', v.round().toString()),
                    ),
                  ),
                  SizedBox(
                    width: 28,
                    child: Text(d2a('${corner.round()}'),
                        textAlign: TextAlign.end,
                        style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                  ),
                ]),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// اختيار النمط (237): صف واحد في المظهر بيفتح الصفحة دي، وعلامة صح على المختار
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
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x8, Sp.x14, 40),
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
        body: IosNavPage(
          title: t('ap_colors_cust'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 40),
          children: [
            _subLine(a, t('cc_sub')),
            _card(a, [
              // (374) الصف والمفتاح عقدة واحدة.
              MergeSemantics(child: Row(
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
              )),
              const SizedBox(height: 14),
              if (mix)
                Row(
                  children: [
                    for (var i = 0; i < 2; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        // (374) اللون الأول/التاني باسمه وحالته.
                        child: Semantics(
                          button: true,
                          selected: _slot == i,
                          label: i == 0
                              ? (a.tr.isAr ? 'اللون الأول' : 'First colour')
                              : (a.tr.isAr ? 'اللون التاني' : 'Second colour'),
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
      padding: const EdgeInsets.all(Sp.x14),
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
      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x6, Sp.x16, Sp.x24),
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

  /// (374) اسم الشكل وموضعه — من أسماء التطبيق نفسه (home_styles.dart).
  String _name(bool ar) => switch (style) {
        HomeStyle.quietGrouped => ar ? 'هادي ومجمّع' : 'Quiet and grouped',
        HomeStyle.dashboard => ar ? 'لوحة' : 'Dashboard',
        HomeStyle.walletStrip => ar ? 'شريط المحفظة' : 'Wallet strip',
      };

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final ar = a.tr.isAr;
    final pos = HomeStyle.all.indexOf(style) + 1;
    // (374) الصورة المصغّرة دي شاشة الرئيسية الحقيقية مصغّرة، يعني جوّاها
    // عشرات العناصر اللي بتتداس. قارئ الشاشة لازم يشوف عقدة واحدة: «شكل
    // الرئيسية: لوحة، ٢ من ٣، مختار» — مش عشرات أزرار من جوه صورة.
    return Semantics(
      button: true,
      selected: selected,
      label: '${ar ? 'شكل الرئيسية' : 'Home style'}: ${_name(ar)}، '
          '${d2a(pos)} ${ar ? 'من' : 'of'} ${d2a(HomeStyle.all.length)}',
      child: ExcludeSemantics(
      child: GestureDetector(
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
                child: const Icon(CupertinoIcons.checkmark,
                    size: 12, color: Colors.white),
              ),
            ),
        ],
      ),
      ),
      ),
    );
  }
}

/// (243) سلايدر المظهر: مسار رمادي والمقبض #E9E9EB بحد رفيع وظل خفيف.
/// المقبض الأبيض القديم كان بيختفي على الكارت الأبيض في الوضع الفاتح.
// (245) الانتقال لصفحة فرعية: أي صف ليه تفاصيل بيفتح صفحته ويرجع.
Future<void> _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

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
        body: IosNavPage(
          title: title,
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 40),
          children: [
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
    );
  }
}

/// (246) ودجات الرئيسية: تلات مفاتيح في مكان واحد، كلهم مقفولين افتراضيًا.
class WidgetsScreen extends ConsumerWidget {
  const WidgetsScreen();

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
        body: IosNavPage(
          title: t('ap_widgets'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 40),
          children: [
            IosGroup(rows: [
              _switchRow(a, CupertinoIcons.chat_bubble_fill, const Color(0xFF0A84FF),
                  t('w_sms'), hw.sms, (v) => n.setHomeWidget('sms', v),
                  sub: t('w_note_sms')),
              _switchRow(a, CupertinoIcons.question_circle, const Color(0xFFA56E3C),
                  t('w_daily'), hw.daily, (v) => n.setHomeWidget('daily', v),
                  sub: t('w_note_daily')),
              _switchRow(a, CupertinoIcons.bell_fill, const Color(0xFFFF9500),
                  t('w_subs'), hw.subs, (v) => n.setHomeWidget('subs', v),
                  sub: t('w_note_subs')),
            ]),
            _footnote(a, t('ap_widgets_foot')),
          ],
        ),
      ),
    );
  }
}


/// (319) «لون الكارت»: شبكة مربعات، الدوس على واحد بيحفظه فورًا وبيقفل
/// (زي أي اختيار في التطبيق: مفيش زرار تأكيد). «الافتراضي» بيرجّع سطح الكارت
/// الأصلي (أبيض في الفاتح، غامق في الداكن).
class CardColourScreen extends ConsumerWidget {
  const CardColourScreen({super.key});

  /// ألوان فاتحة مقصودة: في الفاتح بتبقى هي لون الكارت، وفي الداكن بتتحوّل
  /// لصبغة ١٦٪ فوق السطح الغامق (شوف iosSurfaceOf)، فالتباين ما بيتكسرش.
  ///
  /// (320) ١٥ لون + «الافتراضي» = ١٦ مربع بالظبط: ٤×٤ من غير مربع لوحده
  /// في الآخر (كان ١٢+١ = ١٣، يعني صف رابع ناقص). وكل لون بعيد عن اللي جنبه
  /// في مساحة Lab (أقل فرق ٧.١) بدل ما الكريمي والأبيض والأصفر الباهت يبقوا
  /// نفس المربع تقريبًا. كلهم لمعتهم عالية: أغمق واحد فيهم نسبة تباينه مع
  /// النص الغامق ١١.٥:١، فالقراية على الكارت ما بتتأثرش.
  static const List<String> tints = [
    '#F3CBD4', '#EFD2CF', '#F4CEBD', '#F1E0CD', // وردي → رملي
    '#DDD5B5', '#D6E1C3', '#C0DFC4', '#C1ECDD', // زيتي → أكوا
    '#BDDDDC', '#CCECF4', '#BBDDF1', '#D8E7FC', // تركواز → أزرق
    '#D3D3E7', '#EBDAF3', '#FCD8EE', // بنفسجي → وردي
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final cur = '${d.rest['cardTint'] ?? ''}'.trim();

    Widget swatch(String? hex) {
      final on = hex == null ? cur.isEmpty : cur.toUpperCase() == hex.toUpperCase();
      final col = hex == null ? iosSurfaceOf(p.withCard(null)) : hexColor(hex);
      // (372) المربع بيتقرا بموضعه: «لون الكارت، ٣ من ١٥». ألوان الكارت
      // مالهاش أسماء في التطبيق، والافتراضي اسمه «الافتراضي».
      final pos = hex == null ? 0 : CardColourScreen.tints.indexOf(hex) + 1;
      return Semantics(
        button: true,
        selected: on,
        label: hex == null
            ? t('cust_card_default')
            : '${_s2(a, 'لون الكارت', 'Card colour')}، ${d2a(pos)} '
                '${a.tr.isAr ? 'من' : 'of'} ${d2a(CardColourScreen.tints.length)}',
        child: GestureDetector(
        onTap: () {
          n.setRest('cardTint', hex ?? '');
          Navigator.of(context).pop();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: col,
                borderRadius: BorderRadius.circular(Rd.l),
                border: Border.all(
                    color: on ? a.acc[0] : p.line, width: on ? 2 : 1),
              ),
              child: on
                  ? Icon(CupertinoIcons.checkmark_alt,
                      size: 20,
                      color: col.computeLuminance() > .6 ? p.text : Colors.white)
                  : null,
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: 62,
              child: Text(hex == null ? t('cust_card_default') : '',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: Fs.small, color: p.mut)),
            ),
          ],
        ),
      ),
      );
    }

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('cust_card_color'),
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 40),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: Sp.x18),
              child: Text(t('cust_card_hint'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: Fs.sub, color: p.mut)),
            ),
            IosGroup(rows: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: Sp.x14, vertical: Sp.x16),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    swatch(null),
                    for (final h in tints) swatch(h),
                  ],
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}
