import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/home_prefs.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/fonts.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'appearance_screens.dart';
import 'ios_list.dart';
import 'widgets.dart';

/// (313) «التخصيص»: كل حاجة بتغيّر شكل التطبيق في مكان واحد.
///
/// مفيش سلوك جديد هنا بالحرف: كل صف إما بينقل لشاشة موجودة أصلًا
/// (النمط، الألوان، الخط، ودجات الرئيسية)، أو بيدير إعداد موجود بنفس
/// الطريقة اللي الشاشة الأصلية بتديره بيها (حجم الخط، حجم الواجهة،
/// التمويه وقوته).
///
/// «لون الكارت» و«الحواف» مش هنا: مفيش إعداد ليهم في الكود لسه،
/// وهياخدوا دفعتهم لوحدهم.
class CustomiseScreen extends ConsumerWidget {
  const CustomiseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final s = d.settings;

    final mode = s.theme == 'auto'
        ? 'auto'
        : ((s.theme == 'dark' || s.theme == 'glass') ? 'dark' : 'light');
    final font = resolveFont(d.rest['font']);
    final hw = HomeWidgets.from(d.rest);
    final blurOn = d.rest['noBlur'] != true;
    final cardHex = '${d.rest['cardTint'] ?? ''}'.trim();
    final cardTint = (cardHex.length == 7 || cardHex.length == 9) ? hexColor(cardHex) : null;
    // (321) الحواف: الرقم بالبكسل، الافتراضي = حافة التطبيق الحالية (14)
    final corner = (double.tryParse('${d.rest['cardCorner'] ?? ''}') ?? Rd.l).clamp(0, 28).toDouble();
    final blurAmt =
        (double.tryParse('${d.rest['blurScale'] ?? ''}') ?? 1.0).clamp(0, 2).toDouble();

    double sc(String k, double lo, double hi) =>
        (double.tryParse('${d.rest[k] ?? ''}') ?? 1.0).clamp(lo, hi).toDouble();
    final fontScale = sc('fontScale', 0.85, 1.40);
    final uiZoom = sc('uiZoom', 0.85, 1.15);
    void setScale(String k, double v) => n.setRest(k, v.toStringAsFixed(2));

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 40),
            children: [
              IosSubHeader(title: t('cust_title')),
              Padding(
                padding: const EdgeInsets.only(bottom: Sp.x18),
                child: Text(t('cust_sub'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: Fs.sub, color: p.mut)),
              ),
              IosGroupHeader(title: t('cust_sec_general')),
              IosGroup(rows: [
                IosRow(
                  icon: CupertinoIcons.circle_lefthalf_fill,
                  color: const Color(0xFF5E5CE6),
                  label: t('theme'),
                  value: t('mode_$mode'),
                  onTap: () => _push(context, const ModePickerScreen()),
                ),
                IosRow(
                  icon: CupertinoIcons.paintbrush_fill,
                  color: const Color(0xFFFF375F),
                  label: t('ap_colors_cust'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final c in a.acc)
                        Container(
                          width: 26,
                          height: 26,
                          margin: const EdgeInsets.only(left: Sp.x6),
                          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  onTap: () => _push(context, const ColorsScreen()),
                ),
                // (319) لون الكارت: مربّع صغير بيعرض اللون الحالي
                IosRow(
                  icon: CupertinoIcons.rectangle_fill,
                  color: const Color(0xFF8E8E93),
                  label: t('cust_card_color'),
                  trailing: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: cardTint == null
                          ? iosSurfaceOf(p)
                          : (p.card ?? cardTint),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: p.line),
                    ),
                  ),
                  onTap: () => _push(context, const CardColourScreen()),
                ),
                // (321) الحواف: سلايدر في نفس الكارت، والرقم بالبكسل مش نسبة
                _SliderRow(
                  icon: CupertinoIcons.rectangle,
                  color: const Color(0xFF30B0C7),
                  label: t('cust_corners'),
                  value: corner,
                  min: 0,
                  max: 28,
                  valueText: d2a('${corner.round()}'),
                  onChanged: (v) => n.setRest('cardCorner', v.round().toString()),
                ),
              ]),
              IosGroupHeader(title: t('cust_sec_font')),
              IosGroup(rows: [
                IosRow(
                  icon: CupertinoIcons.textformat_size,
                  color: const Color(0xFFFF9500),
                  label: t('ap_font'),
                  value: font ?? t('font_system'),
                  onTap: () => _push(context, const FontScreen()),
                ),
                _SliderRow(
                  icon: CupertinoIcons.textformat,
                  color: const Color(0xFF007AFF),
                  label: t('look_font_scale'),
                  value: fontScale,
                  min: 0.85,
                  max: 1.40,
                  onChanged: (v) => setScale('fontScale', v),
                ),
                _SliderRow(
                  icon: CupertinoIcons.arrow_down_right_arrow_up_left,
                  color: const Color(0xFF34C759),
                  label: t('look_ui_zoom'),
                  value: uiZoom,
                  min: 0.85,
                  max: 1.15,
                  onChanged: (v) => setScale('uiZoom', v),
                ),
              ]),
              IosGroupHeader(title: t('ap_blur')),
              IosGroup(rows: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: const Color(0xFF30B0C7),
                            borderRadius: BorderRadius.circular(7)),
                        child:
                            const Icon(CupertinoIcons.circle_grid_hex, size: 18, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(t('ap_blur'),
                            style: TextStyle(
                                fontSize: Fs.title, fontWeight: FontWeight.w500, color: p.text)),
                      ),
                      IosSwitch(
                        value: blurOn,
                        haptic: false,
                        onChanged: (v) => n.setRest('noBlur', !v),
                      ),
                    ],
                  ),
                ),
                // نفس سلوك شاشة التمويه: القوة بتهتا وبتتقفل لما المفتاح مقفول
                _SliderRow(
                  icon: CupertinoIcons.drop_fill,
                  color: const Color(0xFF0A84FF),
                  label: t('look_blur'),
                  value: blurAmt,
                  min: 0,
                  max: 2,
                  enabled: blurOn,
                  onChanged: (v) => n.setRest('blurScale', v.toStringAsFixed(2)),
                ),
              ]),
              IosGroupHeader(title: t('ap_sec_home')),
              IosGroup(rows: [
                IosRow(
                  icon: CupertinoIcons.square_grid_2x2,
                  color: const Color(0xFF34C759),
                  label: t('ap_widgets'),
                  value: hw.onCount == 0
                      ? t('ap_widgets_off')
                      : t('ap_widgets_on').replaceFirst('{n}', d2a(hw.onCount)),
                  onTap: () => _push(context, const WidgetsScreen()),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// صف سلايدر: نفس شكل صف الحجم في «الشكل واللغة» — الرقم على سطر العنوان
/// والسلايدر سطر لوحده تحته، والاتنين في نفس الكارت.
class _SliderRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final bool enabled;

  /// (321) نص القيمة بدل النسبة: «الحواف» بتتعرض بالبكسل (22) مش 22%.
  final String? valueText;
  const _SliderRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.enabled = true,
    this.valueText,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final pct = (value * 100).round();
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: IgnorePointer(
        ignoring: !enabled,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x8, Sp.x14, Sp.x10),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(label,
                              style: TextStyle(
                                  fontSize: Fs.title, fontWeight: FontWeight.w500, color: p.text)),
                        ),
                        Text(valueText ?? d2a('$pct%'),
                            style: TextStyle(fontSize: 13.5, color: p.mut)),
                      ],
                    ),
                    SizedBox(
                      height: 34,
                      child: CupertinoSlider(
                        value: value,
                        min: min,
                        max: max,
                        activeColor: a.acc[0],
                        onChanged: onChanged,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
      return GestureDetector(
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
      );
    }

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, 40),
            children: [
              IosSubHeader(title: t('cust_card_color')),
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
      ),
    );
  }
}
