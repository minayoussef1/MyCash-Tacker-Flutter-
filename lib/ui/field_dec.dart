import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import 'ios_list.dart' show iosSurfaceOf;
import '../core/theme/sys.dart';

/// (315a) حقل النص بشكل iOS: التسمية جوّه الصندوق كـplaceholder، وبتختفي أول
/// ما المستخدم يكتب — مش بتصغر وتطلع على حد الصندوق زي ما مادة (أندرويد)
/// بتعمل مع `labelText` الافتراضي.
///
/// اللي بيتغيّر شكلي بس: نفس `TextField` بنفس الـcontroller والتحقق والـfocus،
/// فمفيش أي سلوك بيتغيّر.
///
/// لو الحقل عنده تسمية وhint مع بعض، التسمية هي اللي بتظهر (اسم الحقل أهم من
/// المثال)، والـhint بيبقى مش مستخدم. الحالات دي متسمّاة في تقرير 315a.
///
/// `bordered: false` = الحقل المملوء من غير حد (شكل شيت الإضافة).
/// `dense: false` = نفس ارتفاع الحقول القديمة اللي مكانتش dense.
InputDecoration fieldDec(
  AppScope a,
  String label, {
  String? hint,
  String? suffixText,
  Widget? prefixIcon,
  String? helper,
  bool bordered = true,
  bool dense = false,
  FontWeight labelWeight = FontWeight.w400,
  EdgeInsetsGeometry? contentPadding,
}) {
  final hasLabel = label.trim().isNotEmpty;
  // (402) الحد للحالة المتحددة بس: حقل مركّز عليه حد بلون التمييز، وغير
  // المركّز مالوش حد خالص — بيفصل بالتعبئة زي حقول iOS. الحد الرمادي حوالين
  // الحقل كان نفس عيب الحد حوالين الكارت.
  OutlineInputBorder ob({required bool focused}) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(Rd.l),
        borderSide: focused
            ? BorderSide(color: a.acc[0], width: 1.5)
            : BorderSide.none,
      );

  return InputDecoration(
    // (316) التسمية بقت `hintText` مش `labelText`: مع FloatingLabelBehavior.never
    // كان مادة لسه بيرسم التسمية باهتة جوه الحقل حتى بعد ما المستخدم يكتب
    // (اتشاف في لقطة 316). الـhint بيختفي خالص أول ما فيه نص، زي iOS.
    hintText: hasLabel ? label : hint,
    suffixText: suffixText,
    prefixIcon: prefixIcon,
    helperText: helper,
    helperStyle: helper == null ? null : TextStyle(color: a.pal.mut, fontSize: Fs.sub),
    prefixIconConstraints: prefixIcon == null ? null : const BoxConstraints(minWidth: 0, minHeight: 0),
    hintStyle: TextStyle(color: a.pal.mut, fontWeight: labelWeight),
    filled: true,
    // (529n) جوه شيت مجمّع الحقل بيتاخد من السطح اللي حواليه: أبيض على
    // رمادي. على صفحة عادية بيفضل رمادي زي ما هو.
    fillColor: (!bordered || a.form) ? iosSurfaceOf(a.pal) : a.pal.inp,
    isDense: dense,
    contentPadding: contentPadding,
    border: ob(focused: false),
    enabledBorder: ob(focused: false),
    focusedBorder: ob(focused: true),
  );
}

/// (316) حقل نص iOS كامل: نفس `TextField` بالحرف، وبيضيف زرار مسح ✕ رمادي
/// جوّه الحقل لما يكون فيه نص.
///
/// الزرار بيشتغل على نفس الـcontroller وبيبلّغ `onChanged` بالقيمة الفاضية
/// عشان أي تحقق أو حفظ حساس للنص يفضل شغال زي ما هو.
///
/// `showClear: false` للحقول اللي الزرار بيزحمها (مبالغ جانبها رمز العملة).
class IosField extends StatelessWidget {
  final TextEditingController? controller;
  final InputDecoration decoration;
  final TextStyle? style;
  final TextInputType? keyboardType;
  final TextAlign textAlign;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final Color? cursorColor;
  final int? maxLength;
  final TextAlignVertical? textAlignVertical;
  final int? maxLines;
  final int? minLines;
  final bool readOnly;
  final TextDirection? textDirection;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;
  final bool showClear;
  // (511) تسمية فوق الحقل وسطر خطأ تحته — زي نماذج iOS المجمّعة.
  final String? label;
  final String? error;
  // (513) نوع الحقل الرقمي. null = تلقائي: كيبورد رقمي = money.
  final NumFormat? numFormat;

  const IosField({
    super.key,
    this.controller,
    required this.decoration,
    this.style,
    this.keyboardType,
    this.textAlign = TextAlign.start,
    this.onChanged,
    this.focusNode,
    this.onSubmitted,
    this.autofocus = false,
    this.cursorColor,
    this.maxLength,
    this.textAlignVertical,
    this.maxLines = 1,
    this.minLines,
    this.readOnly = false,
    this.textDirection,
    this.textInputAction,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.showClear = true,
    this.label,
    this.error,
    this.numFormat,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final ctl = controller;
    // الزرار بيتحط جوّه الـdecoration كـValueListenableBuilder، فالـTextField
    // نفسه ما بيتبنيش تاني مع كل حرف — الحالة (المؤشر، التحديد، التركيز) بتفضل
    // زي ما هي.
    final dec = (ctl == null || !showClear || readOnly)
        ? decoration
        : decoration.copyWith(
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: ctl,
              builder: (c, v, _) => v.text.isEmpty
                  ? const SizedBox(width: 0, height: 0)
                  : _ClearButton(onTap: () {
                      ctl.clear();
                      onChanged?.call('');
                    }),
            ),
          );
    // (513) تلقائي: أي كيبورد رقمي = مبلغ، إلا لو الشاشة حدّدت نوع تاني.
    final kind = numFormat ??
        (keyboardType?.index == TextInputType.number.index ? NumFormat.money : NumFormat.none);
    final List<TextInputFormatter>? fmt = switch (kind) {
      NumFormat.money => const [NumberGroupFormatter()],
      NumFormat.digits => [DigitsOnlyFormatter(maxLength: maxLength)],
      NumFormat.none => null,
    };
    final field = TextField(
      controller: controller,
      inputFormatters: fmt,
      decoration: dec,
      style: style,
      keyboardType: keyboardType,
      textAlign: textAlign,
      onChanged: onChanged,
      focusNode: focusNode,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      cursorColor: cursorColor ?? a.acc[0],
      maxLength: maxLength,
      textAlignVertical: textAlignVertical,
      maxLines: obscureText ? 1 : maxLines,
      minLines: minLines,
      readOnly: readOnly,
      textDirection: textDirection,
      textInputAction: textInputAction,
      obscureText: obscureText,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
    );
    if (label == null && error == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null)
          Padding(
            // (511) نفس بداية نص الحقل (12 = حشو الحقل الافتراضي في dense).
            padding: const EdgeInsetsDirectional.only(start: 12, bottom: 6),
            child: Text(label!,
                style: TextStyle(
                    fontSize: Fs.sub, fontWeight: FontWeight.w500, color: a.pal.mut)),
          ),
        field,
        if (error != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, top: 6),
            child: Row(children: [
              const Icon(CupertinoIcons.exclamationmark_circle_fill,
                  size: 13, color: Sys.expenseLight),
              const SizedBox(width: 4),
              Expanded(
                child: Text(error!,
                    style: const TextStyle(fontSize: Fs.sub, color: Sys.expenseLight)),
              ),
            ]),
          ),
      ],
    );
  }
}

/// ✕ رمادي جوّه الحقل — نفس مقاس أيقونة iOS (17) ومساحة دوس ٤٤.
class _ClearButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ClearButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Semantics(
      button: true,
      label: 'Clear',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // مقاس ثابت: Center لوحده بياخد عرض الحقل كله جوه خانة الـsuffix
        // فيزحّ النص برّه. 44×44 هي مساحة الدوس، والأيقونة 17 في نصها.
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Icon(CupertinoIcons.clear_circled_solid, size: 17, color: p.mut),
          ),
        ),
      ),
    );
  }
}


/// (513) نوع الحقل الرقمي:
/// money = مبلغ مالي (تجميع + كسر + سالب)،
/// digits = سلسلة أرقام (كود، PIN، آخر ٤ أرقام، رقم فاتورة) — مفيش أي تنسيق.
enum NumFormat { none, money, digits }

/// (513) أرقام بس: لا تجميع، لا كسور، لا سالب.
class DigitsOnlyFormatter extends TextInputFormatter {
  final int? maxLength;
  const DigitsOnlyFormatter({this.maxLength});
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    // (513) الأرقام الهندية بتتحوّل للاتينية قبل الفلترة.
    var raw = newValue.text;
    const ar = ['\u0660', '\u0661', '\u0662', '\u0663', '\u0664', '\u0665', '\u0666', '\u0667', '\u0668', '\u0669'];
    for (var i = 0; i < 10; i++) {
      raw = raw.replaceAll(ar[i], '$i');
    }
    var t = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (maxLength != null && t.length > maxLength!) t = t.substring(0, maxLength!);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

/// (511) منسّق أرقام حيّ: بيجمّع الخانات بفاصل اللغة وأنت بتكتب.
/// (511) قرار مينا: أرقام لاتينية (1,234,567) لأن باقي التطبيق بيكتب لاتيني.
class NumberGroupFormatter extends TextInputFormatter {
  final bool arabic;
  final int decimals;
  const NumberGroupFormatter({this.arabic = false, this.decimals = 2});

  static const _thousandsAr = '\u066C';
  static const _decAr = '\u066B';

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var raw = newValue.text;
    raw = raw
        .replaceAll(_thousandsAr, '')
        .replaceAll(',', '')
        .replaceAll(_decAr, '.')
        .replaceAll('\u0660', '0')
        .replaceAll('\u0661', '1')
        .replaceAll('\u0662', '2')
        .replaceAll('\u0663', '3')
        .replaceAll('\u0664', '4')
        .replaceAll('\u0665', '5')
        .replaceAll('\u0666', '6')
        .replaceAll('\u0667', '7')
        .replaceAll('\u0668', '8')
        .replaceAll('\u0669', '9');
    final neg = raw.startsWith('-');
    raw = raw.replaceAll('-', '');
    final dot = raw.indexOf('.');
    var intPart = dot < 0 ? raw : raw.substring(0, dot);
    var frac = dot < 0 ? '' : raw.substring(dot + 1).replaceAll('.', '');
    if (frac.length > decimals) frac = frac.substring(0, decimals);
    intPart = intPart.replaceAll(RegExp(r'[^0-9]'), '');
    // (512) الفاضي بيفضل فاضي: مش بنحط صفر من عندنا عشان «-» لوحدها
    // ما تبقاش «-0» و«-1» تبقى «-01».
    if (intPart.isEmpty) {
      final head = neg ? '-' : '';
      return TextEditingValue(
        text: dot >= 0 ? '$head${arabic ? _decAr : '.'}$frac' : head,
        selection: TextSelection.collapsed(
            offset: dot >= 0 ? '$head${arabic ? _decAr : '.'}$frac'.length : head.length),
      );
    }
    final buf = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buf.write(arabic ? _thousandsAr : ',');
      }
      buf.write(intPart[i]);
    }
    var out = buf.toString();
    if (dot >= 0) out = '$out${arabic ? _decAr : '.'}$frac';
    if (neg) out = '-$out';
    if (arabic) {
      const ar = ['\u0660', '\u0661', '\u0662', '\u0663', '\u0664', '\u0665', '\u0666', '\u0667', '\u0668', '\u0669'];
      final sb = StringBuffer();
      for (final ch in out.split('')) {
        final d = int.tryParse(ch);
        sb.write(d == null ? ch : ar[d]);
      }
      out = sb.toString();
    }
    return TextEditingValue(
      text: out,
      selection: TextSelection.collapsed(offset: out.length),
    );
  }
}
