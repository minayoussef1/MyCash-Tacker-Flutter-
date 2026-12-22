import 'dart:async';

import 'package:flutter/cupertino.dart' show CupertinoButton, CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/data/accounts_data.dart';
import '../core/i18n/strings.dart';
import '../core/legal/legal.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import 'consent_screen.dart';
import 'ios_list.dart';
import 'country_sheet.dart';
import '../core/theme/tokens.dart';
import 'kit.dart';
import '../core/theme/sys.dart';

/// بوابة أول تشغيل:
/// اللغة والبلد ← الموافقة على الخصوصية والشروط ← الشكل ← عرض متحرك سريع للتطبيق.
/// المستخدم القديم اللي إصدار الوثائق عنده قديم بيشوف خطوة الموافقة بس.
class OnboardingGate extends ConsumerStatefulWidget {
  final Widget child;
  const OnboardingGate({super.key, required this.child});

  @override
  ConsumerState<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends ConsumerState<OnboardingGate> {
  bool? _legalOk;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ok = await Legal.accepted();
    if (mounted) setState(() => _legalOk = ok);
  }

  @override
  Widget build(BuildContext context) {
    // المستخدم القديم (عنده عمليات أو محافظ) مش هيشوف الأونبوردينج تاني
    final done = ref.watch(appProvider.select(
        (d) => d.rest['obDone'] == true || d.tx.isNotEmpty || d.wallets.isNotEmpty));
    if (_legalOk == null) {
      // لثانية واحدة بس: خلفية فاضية بدل ما نرمي الأونبوردينج في وش المستخدم
      return const Scaffold(body: SizedBox.shrink());
    }
    if (!done) {
      return OnboardingScreen(
        onDone: () async {
          // الموافقة اتحفظت في خطوة الخصوصية، فمش محتاجين نقرا الملف تاني
          if (mounted) setState(() => _legalOk = true);
        },
      );
    }
    if (!_legalOk!) {
      return ConsentScreen(
        onAgreed: () async {
          if (mounted) setState(() => _legalOk = true);
        },
      );
    }
    return widget.child;
  }
}

class OnboardingScreen extends ConsumerStatefulWidget {
  final Future<void> Function()? onDone;
  const OnboardingScreen({super.key, this.onDone});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  bool _forward = true;
  bool _agree = false;

  /// وقت آخر نقرة انتقال، عشان النقرتين السريعتين ورا بعض مايقفزوش خطوتين.
  int _lastTap = 0;

  static const _steps = 4;

  /// (402) النصوص بقت مفاتيح.
  String t(String k) => AppScope.of(context).tr.t(k);

  Future<void> _next() async {
    if (_step == 1) {
      if (!_agree) return;
      await Legal.accept(); // الموافقة بتتخزن مع رقم إصدار الوثائق
    }
    if (_step < _steps - 1) {
      setState(() {
        _forward = true;
        _step++;
      });
      return;
    }
    ref.read(appProvider.notifier).setRest('obDone', true);
    await widget.onDone?.call();
  }

  void _back() {
    if (_step == 0) return;
    setState(() {
      _forward = false;
      _step--;
    });
  }

  /// نقرة في أي حتة على الشاشة = الكارت اللي بعده، بنفس شروط زرار «التالي»
  /// بالظبط. يعني:
  ///  - في كارت الموافقة (الخصوصية والشروط) مفيش نقرة بتعدّيها من غير ما
  ///    المربع يتعلّم، زي الزرار المعطّل بالظبط.
  ///  - في آخر كارت مفيش نقرة بتخلّص، عشان نقرة غلط متقفلش الأونبوردينج —
  ///    الإنهاء بزرار «يلا نبدأ» بس.
  void _tapAdvance() {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastTap < 400) return; // نقرة واحدة لكل انتقال
    _lastTap = now;
    if (_step == 1 && !_agree) return; // بوابة الموافقة زي ما هي
    if (_step >= _steps - 1) return; // آخر كارت: الزرار هو اللي بيخلّص
    unawaited(_next());
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final acc = a.acc[0];
    final d = ref.watch(appProvider);

    Widget title(String s) => Text(s,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: Fs.p26, fontWeight: FontWeight.w800, color: p.text));

    Widget sub(String s) => Padding(
          padding: const EdgeInsets.only(top: Sp.x8),
          child: Text(s,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: Fs.p14_5, height: 1.55, color: p.mut)),
        );

    // رسمة صغيرة فوق الكارت — هي اللي بتعوم في الهوا بهدوء.
    Widget badge(IconData icon, Color color) => _Still(
          child: Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: color.withValues(alpha: .14)),
            child: Icon(icon, size: 32, color: color),
          ),
        );

    // ---------- 1) اللغة والبلد ----------
    Widget langStep() {
      final lang = d.settings.lang;
      final country = accCountry('${d.rest['country'] ?? 'eg'}');
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          badge(CupertinoIcons.textformat_abc, Sys.blueLight),
          const SizedBox(height: 14),
          title(t('ob_lang_title')),
          sub(t('ob_lang_sub')),
          const SizedBox(height: 18),
          IosGroup(rows: [
            for (final l in Tr.langs)
              _OptRow(
                icon: CupertinoIcons.textformat_abc,
                color: Sys.blueLight,
                label: l.$2,
                on: lang == l.$1,
                onTap: () => ref.read(appProvider.notifier).setLang(l.$1),
              ),
          ]),
          const SizedBox(height: 12),
          IosGroup(rows: [
            _OptRow(
              icon: CupertinoIcons.globe,
              color: Sys.incomeLight,
              label: '${country.flag}  ${country.name(a.tr.isAr)} · ${country.cur}',
              on: false,
              onTap: () => _pickCountry(country.code),
            ),
          ]),
        ],
      );
    }

    // ---------- 2) الخصوصية والشروط ----------
    Widget consentStep() => ConsentBody(
          initial: _agree,
          onChanged: (v) => setState(() => _agree = v),
        );

    // ---------- 3) الشكل ----------
    Widget themeStep() {
      final th = d.settings.theme;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          badge(CupertinoIcons.paintbrush_fill, Sys.indigoLight),
          const SizedBox(height: 14),
          title(t('ob_look_title')),
          sub(t('ob_look_sub')),
          const SizedBox(height: 18),
          IosGroup(header: t('sec_theme'), rows: [
            _OptRow(
              icon: CupertinoIcons.sun_max_fill,
              color: Sys.warningLight,
              label: t('ob_light'),
              on: th == 'glasslight',
              onTap: () => ref.read(appProvider.notifier).setMode('light'),
            ),
            _OptRow(
              icon: CupertinoIcons.moon_fill,
              color: Sys.indigoLight,
              label: t('ob_dark'),
              on: th == 'glass' || th == 'dark',
              onTap: () => ref.read(appProvider.notifier).setMode('dark'),
            ),
            _OptRow(
              icon: CupertinoIcons.sun_max_fill,
              color: a.acc[0],
              label: t('ob_auto'),
              on: th == 'auto',
              onTap: () => ref.read(appProvider.notifier).setMode('auto'),
            ),
          ]),
        ],
      );
    }

    // ---------- 4) عرض متحرك ----------
    Widget reelStep() => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            title(t('ob_what_title')),
            const SizedBox(height: 16),
            _FeatureReel(
              items: [
                (
                  CupertinoIcons.creditcard_fill,
                  acc,
                  t('ob_what_1_t'),
                  t('ob_what_1_l'),
                ),
                (
                  CupertinoIcons.mic_fill,
                  Sys.incomeLight,
                  t('ob_what_2_t'),
                  t('ob_what_2_l'),
                ),
                (
                  CupertinoIcons.chat_bubble_fill,
                  Sys.blueLight,
                  t('ob_what_3_t'),
                  t('ob_what_3_l'),
                ),
                (
                  CupertinoIcons.arrow_up_doc,
                  Sys.indigoLight,
                  t('ob_what_4_t'),
                  t('ob_what_4_l'),
                ),
              ],
            ),
          ],
        );

    final Widget body = switch (_step) {
      0 => langStep(),
      1 => consentStep(),
      2 => themeStep(),
      _ => reelStep(),
    };

    final Widget content = AnimatedSwitcher(
      duration: Mot.move,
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

    final String btn = switch (_step) {
      1 => t('ob_agree'),
      4 => t('ob_start2'),
      _ => t('ob_next'),
    };
    final bool canNext = !(_step == 1 && !_agree);

    return Scaffold(
      // (529h) الدوسة على الشاشة كلها اختصار بصري بس، ومش زرار: زرار
      // «التالي» اللي تحت هو الكنترول الحقيقي وعليه اسم. لو خلينا الدوسة
      // تتعرض لقارئ الشاشة، بيبقى عنده هدف دوس بملء الشاشة من غير اسم
      // وبيسرق التركيز من الزرار. فبنستبعدها من الـsemantics ونسيب
      // الاختصار للمس بس.
      body: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: _tapAdvance,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Sp.x20, Sp.x8, Sp.x20, Sp.x20),
            child: Column(
            children: [
              SizedBox(
                height: 44,
                child: Row(
                  children: [
                    if (_step > 0)
                      _RoundIcon(
                        // (320) زرار الرجوع: بيشاور على حرفه (يمين في العربي)
                        icon: chevIconOf(context, start: true),
                        onTap: _back,
                      ),
                    const Spacer(),
                  ],
                ),
              ),
              Expanded(child: Center(child: SingleChildScrollView(child: content))),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _steps; i++)
                    // (529e) نقط الصفحات بشكل UIPageControl: كل النقط دواير
                    // بنفس المقاس، والحالية بلون الأكسنت والباقي باهت.
                    // الكبسولة المطوّلة (٢٢×٨) مش شكل آبل.
                    AnimatedContainer(
                      duration: Mot.appear,
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: Sp.x4),
                      width: 8,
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
                height: 50,
                // (322) CupertinoButton بدل FilledButton: نفس المقاس واللون
                // بالحرف — الكبسولة والقيمة نفسها، بس بدون خلفية المادة.
                child: CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: canNext ? _next : null,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: canNext ? acc : p.mut.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Text(btn,
                        style: TextStyle(
                            fontSize: Fs.title,
                            fontWeight: FontWeight.w700,
                            color: canNext ? Colors.white : p.text.withValues(alpha: .38))),
                  ),
                ),
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }

  /// (379) اختيار البلد بقى شيت مشترك في country_sheet.dart — نفس الباب
  /// بيتنادى من هنا ومن الإعدادات، فمفيش كنترولين لنفس القيمة.
  Future<void> _pickCountry(String cur) async =>
      openCountrySheet(context, ref, cur);
}

/// عرض متحرك بيلف لوحده: بيعرض ميزة كل كام ثانية من غير أي لمس.
class _FeatureReel extends StatefulWidget {
  final List<(IconData, Color, String, String)> items;
  const _FeatureReel({required this.items});

  @override
  State<_FeatureReel> createState() => _FeatureReelState();
}

class _FeatureReelState extends State<_FeatureReel> {
  int _i = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 2400), (_) {
      if (!mounted) return;
      setState(() => _i = (_i + 1) % widget.items.length);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final it = widget.items[_i];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: Mot.big,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: ScaleTransition(scale: Tween<double>(begin: .94, end: 1).animate(anim), child: child),
          ),
          child: Container(
            key: ValueKey(_i),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: iosSurfaceOf(p),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Still(
                  child: Container(
                    width: 74,
                    height: 74,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: it.$2.withValues(alpha: .16),
                    ),
                    child: Icon(it.$1, size: 38, color: it.$2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(it.$3,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
                const SizedBox(height: 8),
                Text(it.$4,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: Fs.bodyS, height: 1.55, color: p.mut)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var k = 0; k < widget.items.length; k++)
              AnimatedContainer(
                duration: Mot.appear,
                margin: const EdgeInsets.symmetric(horizontal: Sp.x3),
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: k == _i ? a.acc[0] : p.mut.withValues(alpha: .3),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// زرار أيقونة صغير (رجوع).
class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIcon({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: iosSurfaceOf(p),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 19, color: p.text),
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
        duration: Mot.press,
        color: _down ? p.line.withValues(alpha: .35) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
        child: Row(
          children: [
            Container(
              width: Ic.tile,
              height: Ic.tile,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(Rd.xs),
              ),
              child: Icon(widget.icon, size: Ic.glyph, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(widget.label,
                  style: TextStyle(fontSize: Fs.bodyL, fontWeight: FontWeight.w500, color: p.text)),
            ),
            AnimatedScale(
              scale: widget.on ? 1 : 0,
              duration: Mot.move,
              curve: Curves.easeOut,
              child: Icon(CupertinoIcons.checkmark, color: a.acc[0], size: 22),
            ),
          ],
        ),
      ),
    );
  }
}

/// (354) حركة الطفو الدايمة اتشالت: الرسمة ساكنة زي باقي العناصر.
class _Still extends StatelessWidget {
  final Widget child;
  const _Still({required this.child});

  @override
  Widget build(BuildContext context) => child;
}
