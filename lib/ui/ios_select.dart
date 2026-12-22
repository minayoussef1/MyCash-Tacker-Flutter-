import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import 'ios_list.dart' show PressHighlight;
import 'kit.dart' show chev;
import 'stack_menu.dart' show showAppSheet, SheetStepScope;

/// (317) الاختيار من قايمة بشكل iOS: بديل `DropdownButton` (المادة) في كل
/// التطبيق. الحقل نفسه بيبان زي أي حقل تاني (نفس `fieldDec`)، والدوس عليه
/// بيفتح شيت من تحت فيه الستة، والمختار عليه علامة صح بلون الأكسنت.
///
/// السلوك زي الدروب داون بالحرف: لمسة واحدة على الصف = القيمة اتغيّرت وقفل
/// الشيت، مفيش زرار تأكيد زيادة. السحب لتحت أو لمسة بره = مفيش تغيير.
///
/// مفيش هابتيك جديد (قاعدة مينا): الصفوف بتستخدم PressHighlight بـhaptic:false.
class IosSelectItem<T> {
  final T value;
  final String label;
  const IosSelectItem(this.value, this.label);
}

/// بيفتح شيت الاختيار ويرجع `(القيمة,)` لو اتختار حاجة، وnull لو اتقفل.
/// الريكورد مش القيمة نفسها عشان القيمة ممكن تكون null أو فاضية وتبقى اختيار.
Future<(T,)?> showIosSelect<T>(
  BuildContext context, {
  String? title,
  required List<IosSelectItem<T>> items,
  T? current,
}) async {
  (T,)? picked;
  final head = (title ?? '').trim();
  // (506) جوّه شيت: الشيت بيبدّل محتواه لخطوة بدل ما يفتح شيت تاني فوقه
  // (HIG Sheets: شيت واحد في المرة). العنوان بيبقى عنوان المنتقي، والرجوع
  // بيرجّع الفورم زي ما كان.
  final step = SheetStepScope.maybeOf(context);
  if (step != null) {
    final done = Completer<dynamic>();
    step.push(
      head,
      _SelectBody<T>(
        title: null,
        items: items,
        current: current,
        onPick: (v) => picked = (v,),
        close: () => step.pop(picked),
      ),
      done,
    );
    await done.future;
    return picked;
  }
  await showAppSheet(
    context,
    _SelectBody<T>(
      title: title,
      items: items,
      current: current,
      onPick: (v) => picked = (v,),
    ),
    compact: true,
  );
  return picked;
}

class _SelectBody<T> extends StatelessWidget {
  final String? title;
  final List<IosSelectItem<T>> items;
  final T? current;
  final ValueChanged<T> onPick;

  /// (506) إزاي الخطوة بتتقفل: شيت لوحدها بـNavigator.pop، أو خطوة جوّه شيت
  /// بترجّع الشيت لمحتواه الأصلي.
  final VoidCallback? close;

  const _SelectBody({
    required this.title,
    required this.items,
    required this.current,
    required this.onPick,
    this.close,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final head = (title ?? '').trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (head.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x4, Sp.x4, Sp.x10),
            child: Text(head,
                style: TextStyle(
                    fontSize: Fs.sub, fontWeight: FontWeight.w700, color: p.mut)),
          ),
        for (final it in items)
          PressHighlight(
            haptic: false,
            onTap: () {
              onPick(it.value);
              if (close != null) {
                close!();
              } else {
                Navigator.pop(context);
              }
            },
            child: SizedBox(
              height: 50,
              child: Row(
                children: [
                  Expanded(
                    child: Text(it.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: Fs.body, color: p.text)),
                  ),
                  if (it.value == current)
                    Icon(CupertinoIcons.checkmark_alt, size: 18, color: a.acc[0])
                  else
                    const SizedBox(width: 18),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// الحقل اللي بيفتح شيت الاختيار.
///
/// `decoration` = صندوق الحقل زي باقي الحقول (بيتبني بـ`fieldDec`). لو `null`
/// بيبقى صف عادي من غير صندوق (زي فلاتر السجل اللي التسمية فيها فوقه).
class IosSelectField<T> extends StatelessWidget {
  final InputDecoration? decoration;
  final List<IosSelectItem<T>> items;
  final T? current;
  final ValueChanged<T> onChanged;
  final String? title;
  final String? placeholder;
  final TextStyle? style;
  final bool enabled;

  const IosSelectField({
    super.key,
    this.decoration,
    required this.items,
    required this.current,
    required this.onChanged,
    this.title,
    this.placeholder,
    this.style,
    this.enabled = true,
  });

  String? _labelOf(T? v) {
    for (final it in items) {
      if (it.value == v) return it.label;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    final label = _labelOf(current);
    final empty = label == null || label.isEmpty;
    final shown = empty ? (placeholder ?? '') : label;
    final base = style ?? TextStyle(fontSize: Fs.body, color: p.text);
    final valueStyle = empty ? base.copyWith(color: p.mut) : base;
    // (529n) سهم الصف هو نفسه اللي في صفوف السجل (chev): سهم اتجاهي على
    // الطرف. الـcaret لتحت كان شكل أندرويد ومناقض لباقي التطبيق.
    final chevron = chev(context, size: 12);

    final dec = decoration;
    // (317) لو الحقل جواه صندوق وله تسمية: التسمية بتقعد في أول الصف (يمين في
    // العربي) والقيمة وآخرها السهم في آخره — شكل صف الاختيار في iOS. من غير
    // كده التسمية كانت بتختفي خالص بعد ما القيمة تتحدد (نفس اللي بيحصل في
    // حقل النص بعد الكتابة)، وحقلين زي «من» و«إلى» كانوا بيبقوا متطابقين.
    final caption = (dec?.hintText ?? '').trim();

    Widget content;
    if (caption.isEmpty) {
      content = Row(
        children: [
          Expanded(
            child: Text(shown,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: valueStyle),
          ),
          const SizedBox(width: Sp.x8),
          chevron,
        ],
      );
    } else {
      content = Row(
        children: [
          Text(caption,
              maxLines: 1,
              style: TextStyle(fontSize: Fs.body, color: p.mut)),
          const SizedBox(width: Sp.x10),
          Expanded(
            child: Text(shown,
                maxLines: 1,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: valueStyle),
          ),
          const SizedBox(width: Sp.x8),
          chevron,
        ],
      );
    }

    final tap = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: !enabled
          ? null
          : () async {
              final r = await showIosSelect<T>(context,
                  title: title, items: items, current: current);
              if (r != null) onChanged(r.$1);
            },
      child: content,
    );
    if (dec == null) return SizedBox(height: 44, child: Center(child: tap));
    // 24 = نفس ارتفاع DropdownButton(isDense: true) اللي كان هنا، عشان
    // الصندوق ما يطولش ولا يقصر مع التغيير.
    // (529n) التسمية بتترسم مرة واحدة: في الصف (caption) مش كمان كـhint جوه
    // الـInputDecorator — قبل كده كانت بتطلع مرتين.
    return InputDecorator(
      decoration: caption.isEmpty ? dec : dec.copyWith(hintText: null),
      child: SizedBox(height: 24, child: Center(child: tap)),
    );
  }
}
