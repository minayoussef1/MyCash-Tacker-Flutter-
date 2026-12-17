import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/strings.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'stack_menu.dart' show showAppSheet;

/// (336) حقل بحث iOS في أعلى القائمة: نفس شكل الموك (كبسولة رمادية، أيقونة
/// بحث، وزر مسح لما يكون فيه نص).
class SettingsSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  const SettingsSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final has = controller.text.isNotEmpty;
    // Material عشان TextField يشتغل بره Scaffold كمان (اختبارات/شيتات)
    return Material(
      color: Colors.transparent,
      child: Container(
      // (377) ٤٤ مش ٣٦: ده أول حاجة بتتداس في الإعدادات، وقاعدة هدف
      // اللمس ٤٤ في التطبيق بتمنع أصغر من كده (اختبار 377 بيفشل لو نزل).
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: Sp.x8),
      decoration: BoxDecoration(
        color: p.inp,
        borderRadius: BorderRadius.circular(Rd.s),
      ),
      // (359) في العربي العدسة على اليمين (حرف البداية) والنص على شمالها.
      // الـ Row كان بياخد اتجاه مش عربي هنا، فالعدسة كانت بتطلع على الشمال.
      child: Row(
        textDirection:
            AppScope.of(context).tr.isAr ? TextDirection.rtl : TextDirection.ltr,
        children: [
          Icon(CupertinoIcons.search, size: 17, color: p.mut),
          const SizedBox(width: Sp.x6),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: Fs.body, color: p.text),
              cursorColor: p.text,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: hint,
                hintStyle: TextStyle(fontSize: Fs.body, color: p.mut),
              ),
            ),
          ),
          if (has)
            GestureDetector(
              onTap: onClear,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.all(Sp.x4),
                child: Icon(CupertinoIcons.xmark_circle_fill, size: 17, color: p.mut),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

class DigitsPicker extends StatelessWidget {
  final String value;
  final ValueChanged<String> onPick;
  const DigitsPicker({required this.value, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    Widget opt(String k, String digits, String label) {
      final sel = value == k;
      return Expanded(
        child: GestureDetector(
          onTap: () => onPick(k),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: Sp.x10),
            decoration: BoxDecoration(
              color: sel ? a.acc[0].withValues(alpha: .12) : p.inp,
              borderRadius: BorderRadius.circular(Rd.m),
              border: Border.all(color: sel ? a.acc[0] : p.line, width: sel ? 2.5 : 1),
            ),
            child: Column(
              children: [
                Text(digits,
                    style: TextStyle(
                        fontSize: Fs.titleL,
                        fontWeight: FontWeight.w800,
                        color: sel ? a.acc[0] : p.text)),
                const SizedBox(height: 2),
                Text(label, style: TextStyle(fontSize: Fs.small, color: p.mut)),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('look_digits'),
              style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w500, color: p.text)),
          const SizedBox(height: 10),
          Row(children: [
            opt('western', '123', t('digits_western')),
            const SizedBox(width: 10),
            opt('arabic', d2a('123'), t('digits_arabic')),
          ]),
        ],
      ),
    );
  }
}

/// صف سلايدر رفيع بستايل آبل: عنوان + النسبة الحالية + سلايدر
class ScaleRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  const ScaleRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final pct = (value * 100).round();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x8),
      child: Row(
        children: [
          Container(
            width: Ic.tile,
            height: Ic.tile,
            alignment: Alignment.center,
            decoration:
                BoxDecoration(color: color, borderRadius: BorderRadius.circular(Rd.xs)),
            child: Icon(icon, size: Ic.glyph, color: Colors.white),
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
                    Text(pctNum(pct), style: TextStyle(fontSize: Fs.p13_5, color: p.mut)),
                  ],
                ),
                SizedBox(
                  height: 28,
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
    );
  }
}

void pickLang(BuildContext context, WidgetRef ref) {
  final a = AppScope.of(context);
  final t = a.tr.t;
  final p = a.pal;
  final s = ref.read(appProvider).settings;
  showAppSheet(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('language'),
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 14),
        IosGroup(dividerIndent: 16, rows: [
          for (final l in Tr.langs)
            PressHighlight(
              onTap: () {
                Navigator.pop(context);
                ref.read(appProvider.notifier).setLang(l.$1);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: 13),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(l.$2,
                          style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w500, color: p.text)),
                    ),
                    if (s.lang == l.$1)
                      Icon(CupertinoIcons.checkmark_alt, size: 20, color: a.acc[0]),
                  ],
                ),
              ),
            ),
        ]),
      ],
    ),
    compact: true,
  );
}

/// عن التطبيق: الجولة والمساعدة وعن التطبيق في مكان واحد
