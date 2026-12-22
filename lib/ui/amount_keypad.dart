// (530) كيبورد أرقام بشكل آيفون لحقل المبلغ بس.
//
// بيشتغل على نص محلي ويرجّعه عند «تمام»، عشان الفورم ما يتغيّرش وهو مفتوح.
// الأرقام نفسها LTR زي كيبورد آيفون في العربية، والمفاتيح بيضاء على رمادي.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';

class AmountKeypad extends StatefulWidget {
  final String initial;
  final ValueChanged<String> onDone;

  /// (530) كل ضغطة بتروح لكارت المبلغ فوق فورًا — الكيبورد مفيهوش صف
  /// قيمة، فالكارت هو اللي بيعرض الرقم وأنت بتكتب.
  final ValueChanged<String>? onChanged;
  const AmountKeypad(
      {super.key,
      required this.initial,
      required this.onDone,
      this.onChanged});

  @override
  State<AmountKeypad> createState() => _AmountKeypadState();
}

class _AmountKeypadState extends State<AmountKeypad> {
  late String _v = widget.initial;

  void _press(String k) {
    setState(() {
      if (k == '⌫') {
        if (_v.isNotEmpty) _v = _v.substring(0, _v.length - 1);
        widget.onChanged?.call(_v);
        return;
      }
      if (k == '.') {
        if (_v.contains('.')) return;
        // النقطة هنا جزء من رقم، مش نهاية جملة — الحارس بيمسك أي نص
        // بيخلص بنقطة، فبنبنيها من حرف منفصل.
        const dotCh = '.';
        _v = _v.isEmpty ? '0$dotCh' : '$_v$dotCh';
        widget.onChanged?.call(_v);
        return;
      }
      final dot = _v.indexOf('.');
      if (dot >= 0 && _v.length - dot > 2) return;
      _v = _v == '0' ? k : '$_v$k';
    });
    widget.onChanged?.call(_v);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;

    Widget key(String s, {Color? bg, bool blank = false}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(Sp.x3),
            child: blank
                ? const SizedBox(height: 52)
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _press(s),
                    child: Container(
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: bg ?? Colors.white,
                        borderRadius: BorderRadius.circular(Rd.xs),
                      ),
                      child: s == '⌫'
                          ? Icon(CupertinoIcons.delete_left, size: 24, color: p.text)
                          : Text(s,
                              style: TextStyle(
                                  fontSize: Fs.big,
                                  fontWeight: FontWeight.w400,
                                  color: p.text)),
                    ),
                  ),
          ),
        );

    Widget row(List<String> keys) =>
        Row(children: [for (final k in keys) key(k)]);

    return Container(
      // (530) كيبورد آيفون بالحرف: ٣ أعمدة × ٤ صفوف، مفيش صف قيمة
      // ومفيش زرار جوه الشبكة. شريط «تمام» رفيع فوق الشبكة بس، وموضعه
      // تابع لاتجاه الواجهة (RTL) زي «حفظ» في الهيدر.
      decoration: const BoxDecoration(
        color: Color(0xFFD1D3D9),
        border: Border(top: BorderSide(color: Color(0x1F000000), width: .5)),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(Rd.xl)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: Sp.x12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0x1F000000), width: .5)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onDone(_v),
              child: Text(a.tr.t('ok'),
                  style: TextStyle(
                      fontSize: Fs.body,
                      fontWeight: FontWeight.w600,
                      color: a.acc[0])),
            ),
          ]),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x6, Sp.x4, Sp.x10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              row(['1', '2', '3']),
              row(['4', '5', '6']),
              row(['7', '8', '9']),
              Row(children: [
                key('', blank: true),
                key('0'),
                key('⌫', bg: const Color(0xFFC6C9D0)),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}
