import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../core/data/accounts_data.dart';
import '../core/i18n/strings.dart';
import '../core/legal/legal.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import 'consent_screen.dart';
import 'ios_list.dart';
import 'stack_menu.dart';

/// بوابة أول تشغيل:
/// اللغة والبلد ← الموافقة على الخصوصية والشروط ← الشكل ← شكل الدوك (زجاج
/// سائل أو عادي، 214) ← عرض متحرك سريع للتطبيق، وبعدها التطبيق بيفتح.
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

  static const _steps = 5;

  String _s(String ar, String en) => AppScope.of(context).tr.isAr ? ar : en;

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
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: p.text));

    Widget sub(String s) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(s,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14.5, height: 1.55, color: p.mut)),
        );

    // رسمة صغيرة فوق الكارت — هي اللي بتعوم في الهوا بهدوء.
    Widget badge(IconData icon, Color color) => _Float(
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
          badge(Icons.translate_rounded, const Color(0xFF007AFF)),
          const SizedBox(height: 14),
          title(_s('اللغة والبلد', 'Language and country')),
          sub(_s('تقدر تغيّرهم في أي وقت من الإعدادات.', 'You can change both later in settings.')),
          const SizedBox(height: 18),
          IosGroup(rows: [
            for (final l in Tr.langs)
              _OptRow(
                icon: Icons.translate_rounded,
                color: const Color(0xFF007AFF),
                label: l.$2,
                on: lang == l.$1,
                onTap: () => ref.read(appProvider.notifier).setLang(l.$1),
              ),
          ]),
          const SizedBox(height: 12),
          IosGroup(rows: [
            _OptRow(
              icon: Icons.public_rounded,
              color: const Color(0xFF34C759),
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
          badge(Icons.palette_rounded, const Color(0xFF5856D6)),
          const SizedBox(height: 14),
          title(_s('شكل التطبيق', 'App appearance')),
          sub(_s('الشكل التلقائي بيتبع إعداد جهازك.', "Automatic follows your device setting.")),
          const SizedBox(height: 18),
          IosGroup(rows: [
            _OptRow(
              icon: Icons.light_mode_rounded,
              color: const Color(0xFFFF9500),
              label: _s('فاتح', 'Light'),
              on: th == 'glasslight',
              onTap: () => ref.read(appProvider.notifier).setMode('light'),
            ),
            _OptRow(
              icon: Icons.dark_mode_rounded,
              color: const Color(0xFF5856D6),
              label: _s('داكن', 'Dark'),
              on: th == 'glass' || th == 'dark',
              onTap: () => ref.read(appProvider.notifier).setMode('dark'),
            ),
            _OptRow(
              icon: Icons.brightness_auto_rounded,
              color: const Color(0xFF8E8E93),
              label: _s('تلقائي', 'Automatic'),
              on: th == 'auto',
              onTap: () => ref.read(appProvider.notifier).setMode('auto'),
            ),
          ]),
        ],
      );
    }

    // ---------- 4) شكل الدوك (214) ----------
    // نفس مفتاح الإعدادات بالظبط: rest['liquidGlass'] — الاختيار هنا بيغيّر
    // الشكل فورًا (main.dart بيقرا المفتاح)، ومفيش مفتاح تاني للاختيار ده.
    Widget glassStep() {
      final glassOn = d.rest['liquidGlass'] != false;
      final darkNow = p.brightness == Brightness.dark;
      Widget opt({
        required bool glass,
        required bool on,
        required String name,
        required String hint,
        required VoidCallback tap,
      }) =>
          _GlassChoice(
            glass: glass,
            on: on,
            dark: darkNow,
            title: name,
            sub: hint,
            onTap: tap,
          );
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          badge(Icons.auto_awesome_rounded, const Color(0xFF5856D6)),
          const SizedBox(height: 14),
          title(_s('شكل الدوك', 'Dock style')),
          sub(_s('اختار شكل شريط التنقل، وتقدر تغيّره في أي وقت من الإعدادات.',
              'Pick the look of the navigation bar. You can change it later in settings.')),
          const SizedBox(height: 18),
          opt(
            glass: true,
            on: glassOn,
            name: _s('زجاج سائل', 'Liquid glass'),
            hint: _s('اللي ورا الشريط بيبان متموّه ومقوّس زي الآيفون',
                'What is behind the bar shows through, blurred and bent'),
            tap: () => ref.read(appProvider.notifier).setRest('liquidGlass', true),
          ),
          const SizedBox(height: 10),
          opt(
            glass: false,
            on: !glassOn,
            name: _s('عادي', 'Normal'),
            hint: _s('لون ثابت، وأخف على البطارية', 'Solid colour, lighter on the battery'),
            tap: () => ref.read(appProvider.notifier).setRest('liquidGlass', false),
          ),
        ],
      );
    }

    // ---------- 5) عرض متحرك ----------
    Widget reelStep() => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            title(_s('إيه اللي التطبيق بيعمله', 'What the app does')),
            const SizedBox(height: 16),
            _FeatureReel(
              items: [
                (
                  Icons.account_balance_wallet_rounded,
                  acc,
                  _s('سجّل مصروفك في ثانية', 'Log an expense in a second'),
                  _s('اكتب المبلغ وخلاص، والباقي التطبيق بيحسبه.', 'Type the amount; the app does the rest.'),
                ),
                (
                  Icons.mic_rounded,
                  const Color(0xFF34C759),
                  _s('أو اتكلم وهيتسجل', 'Or just say it'),
                  _s('الإدخال بالصوت بيحوّل كلامك لعملية.', 'Voice entry turns what you say into an entry.'),
                ),
                (
                  Icons.sms_rounded,
                  const Color(0xFF007AFF),
                  _s('رسائل البنك بتقترح عليك', 'Bank messages suggest entries'),
                  _s('الاقتراحات بتظهرلك، ومفيش حاجة بتتسجل من غير موافقتك.',
                      'Suggestions appear for you; nothing is saved without your OK.'),
                ),
                (
                  Icons.cloud_upload_rounded,
                  const Color(0xFF5856D6),
                  _s('نسخة مشفّرة على درايف', 'Encrypted backup on Drive'),
                  _s('بكلمة سرك انت، وتقدر ترجّعها في أي وقت.', 'With your own password, restorable any time.'),
                ),
              ],
            ),
          ],
        );

    final Widget body = switch (_step) {
      0 => langStep(),
      1 => consentStep(),
      2 => themeStep(),
      3 => glassStep(),
      _ => reelStep(),
    };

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

    final String btn = switch (_step) {
      1 => _s('أوافق وأكمل', 'Agree and continue'),
      4 => _s('يلا نبدأ', "Let's start"),
      _ => _s('التالي', 'Next'),
    };
    final bool canNext = !(_step == 1 && !_agree);

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tapAdvance,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
            children: [
              SizedBox(
                height: 44,
                child: Row(
                  children: [
                    if (_step > 0)
                      _RoundIcon(
                        icon: CupertinoIcons.chevron_back,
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
                  onPressed: canNext ? _next : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: acc,
                    disabledBackgroundColor: p.mut.withValues(alpha: .35),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                  ),
                    child: Text(btn,
                        style:
                            const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// اختيار البلد: بيحفظ كود البلد ويظبط العملة الافتراضية على عملة البلد.
  Future<void> _pickCountry(String cur) async {
    String? picked;
    await showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(_s('البلد', 'Country'),
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w800, color: AppScope.of(context).pal.text)),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final c in kAccCountries)
                    GestureDetector(
                      onTap: () {
                        picked = c.code;
                        Navigator.pop(context);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: c.code == cur
                              ? AppScope.of(context).acc[0].withValues(alpha: .14)
                              : AppScope.of(context).pal.inp,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: c.code == cur
                                  ? AppScope.of(context).acc[0]
                                  : AppScope.of(context).pal.line),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('${c.flag}  ${c.name(AppScope.of(context).tr.isAr)} · ${c.cur}',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppScope.of(context).pal.text)),
                            ),
                            if (c.code == cur)
                              Icon(CupertinoIcons.checkmark_alt,
                                  size: 18, color: AppScope.of(context).acc[0]),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    final n = ref.read(appProvider.notifier);
    n.setRest('country', picked);
    n.setCur(accCountry(picked).cur);
  }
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
          duration: const Duration(milliseconds: 520),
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
                _Float(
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
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
                const SizedBox(height: 8),
                Text(it.$4,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, height: 1.55, color: p.mut)),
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
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: k == _i ? 18 : 7,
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
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: p.text)),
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

/// (214) كارت اختيار شكل الدوك في الأونبوردينج: معاينة صغيرة للشريط فوق
/// (زجاج حقيقي أو لون ثابت) + الاسم + سطر توضيحي + دايرة اختيار.
/// المعاينة الزجاجية بتستخدم نفس العدسة بتاعة الدوك، ولو الشادر مش مدعوم على
/// الجهاز بتترسم بلون ثابت زي الدوك بالظبط (مش بنوعد بحاجة مش هتحصل).
class _GlassChoice extends StatelessWidget {
  final bool glass;
  final bool on;
  final bool dark;
  final String title, sub;
  final VoidCallback onTap;
  const _GlassChoice({
    required this.glass,
    required this.on,
    required this.dark,
    required this.title,
    required this.sub,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final acc = a.acc[0];
    final card = dark ? const Color(0xFF1C1C1E) : Colors.white;
    final edge = dark ? const Color(0xFF3A3A3C) : const Color(0xFFE3E3E8);
    // (233) معاينة الشريط في الأونبوردينج بتتبع مفتاح الدوك، عشان لو
    // اتقفل يبان الشكل اللي هيتثبت فعلًا.
    final canLens = kGlassDock && glass && ImageFilter.isShaderFilterSupported;
    const rows = [Color(0xFF4F7CFF), Color(0xFF34C759), Color(0xFFFF9F0A)];

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on ? acc : edge, width: on ? 2 : 1),
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 62,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(color: dark ? Colors.black : const Color(0xFFF2F2F7)),
                    ),
                    // 3 صفوف ملوّنة زي قايمة العمليات
                    for (var i = 0; i < 3; i++)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 2.0 + i * 18,
                        height: 15,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: rows[i],
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                    // شريط الدوك نفسه
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 26,
                      child: canLens
                          // (229) بلور المعاينة بيتقفل مع مفتاح التمويه زي
                          // أي لينس في التطبيق (مش const بقى عشان ده).
                          ? LiquidGlassLens(
                              style: LiquidGlassStyle(
                                shape: LiquidGlassShape.roundedRectangle(cornerRadius: 13),
                                refractionIndex: 1.07,
                                refractionWidth: 12,
                                blur: blurScale > 0 ? 4 : 0,
                                saturation: 1.08,
                              ),
                            )
                          : DecoratedBox(
                              decoration: BoxDecoration(
                                color: dark ? const Color(0xFF1C1C1E) : Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: edge),
                              ),
                            ),
                    ),
                    // 4 نقط مكان أيقونات التابات
                    for (var i = 0; i < 4; i++)
                      Positioned(
                        right: 16.0 + i * 22,
                        bottom: 8.5,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: p.text.withValues(alpha: .7), width: 1.3),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700, color: p.text)),
                      const SizedBox(height: 2),
                      Text(sub, style: TextStyle(fontSize: 12, height: 1.35, color: p.mut)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? acc : Colors.transparent,
                    border: on ? null : Border.all(color: p.mut.withValues(alpha: .5), width: 1.6),
                  ),
                  child: on
                      ? const Icon(CupertinoIcons.checkmark_alt, size: 14, color: Colors.white)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// حركة «طفو» هادية لرسمة الكارت: مش عايزين حاجة ملفتة، بس إحساس إن الرسمة
/// عايمة في الهوا — طلوع ونزول بطيء مع ميلان خفيف جداً، بيلف ويرجع من غير توقف.
///
/// - الرسمة متحركة بـ Transform بس، فمقاسها في الـ layout ثابت ومفيش اهتزاز
///   في المحتوى حواليها.
/// - بتقف لو الجهاز طالب تقليل الحركة (Reduce Motion): بترجع تثبت في نص
///   الحركة من غير أي تحريك.
/// - بتقف لوحدها وبتتنضف أول ما الكارت بيسيب الشاشة (dispose للكونترولر)،
///   فمفيش تحريك شغال برّه الشاشة.
class _Float extends StatefulWidget {
  final Widget child;

  /// أقصى طفو لفوق ولتحت بالبكسل.
  final double dy;

  /// أقصى ميلان بالراديان.
  final double rot;

  /// مدة الاتجاه الواحد (طلوع أو نزول). كله 3.6 ثانية.
  final Duration period;

  const _Float({
    required this.child,
    this.dy = 5,
    this.rot = 0.012,
    this.period = const Duration(milliseconds: 3600),
  });

  @override
  State<_Float> createState() => _FloatState();
}

class _FloatState extends State<_Float> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.period);
  late final Animation<double> _t =
      CurvedAnimation(parent: _c, curve: Curves.easeInOut);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      if (_c.isAnimating) _c.stop();
      _c.value = 0.5; // وضع ثابت في نص الحركة
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) {
        final v = _t.value * 2 - 1; // -1 .. 1
        return Transform.translate(
          offset: Offset(0, v * widget.dy),
          child: Transform.rotate(angle: v * widget.rot, child: child),
        );
      },
      child: widget.child,
    );
  }
}
