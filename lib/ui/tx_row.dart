import 'package:flutter/material.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/storage/attach.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import '../core/util/spoken.dart';
import 'dup_peel.dart';
import 'tx_actions_menu.dart';
import 'tx_detail.dart';
import '../core/theme/tokens.dart';

/// صف معاملة بدون blur (خفيف للقوايم). الضغط بيفتح صفحة التفاصيل من مكان
/// الصف، والضغط المطوّل بيرفع الصف ويفتح المعاينة والأفعال (٢٤٩).
class TxRow extends StatefulWidget {
  final Tx tx;
  final String cur;
  final VoidCallback? onLongPress;

  /// true = جوّه IosGroup: صف عادي بدون كارت خاص، الفاصل بيجي من الجروب
  final bool inGroup;

  /// (336) الرئيسية بتستخدم مقاسات الموك: سطر 11.5 ووزن المبلغ 700.
  /// الافتراضي زي ما هو عشان السجل المعتمد ما يتغيّرش.
  final double? subSize;
  final FontWeight? amountWeight;
  const TxRow(
      {super.key,
      required this.tx,
      required this.cur,
      this.onLongPress,
      this.inGroup = false,
      this.subSize,
      this.amountWeight});

  @override
  State<TxRow> createState() => _TxRowState();
}

class _TxRowState extends State<TxRow> {
  bool _down = false;

  /// (283) السطر التاني: الملاحظة أو نوع العملية، ومعاها القيمة بالعملة
  /// الأساسية لو العملية بعملة تانية، أو «بدون سعر» لو مفيش سعر متسجل.
  String _subLine(AppScope a, Tx x) {
    final t = a.tr.t;
    final base = x.note.isNotEmpty ? x.note : t('type_${x.type}');
    final b = baseLabel(x, widget.cur);
    if (b != null) return '$base · $b';
    if (x.cur.isNotEmpty && x.amtBase == null) return '$base · ${t('no_rate')}';
    return base;
  }

  /// (251) الضغطة المطوّلة بتقفل الضغطة العادية: لو الأرينا ماحسمتش الأمر
  /// (أو الفتح اتأخر)، الضغط على الزر بيمنع صفحة التفاصيل إنها تفتح مع القايمة.
  bool _long = false;

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final x = widget.tx;
    final sign = signOf(x.type);
    final col = typeColor(x.type);
    final title = x.cat.isNotEmpty ? catLabel(x.cat) : a.tr.t('type_${x.type}');
    final row = Row(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: col.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(Rd.m),
          ),
          child: Text(catIcon(x.cat), style: const TextStyle(fontSize: Fs.titleL)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
              Text(_subLine(a, x),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: widget.subSize ?? Fs.small, color: p.mut)),
            ],
          ),
        ),
        AttachIcons(extra: x.extra, color: p.mut),
        Semantics(
          // (372) «1250 جنيه مصري» مش «١٬٢٥٠٫٠٠ ج.م»
          label: spokenAmount(x.base, widget.cur, ar: AppScope.of(context).tr.isAr),
          excludeSemantics: true,
          child: Text(
          '${sign > 0 ? '+' : '-'}${moneyLabel(x, widget.cur)}',
          style: TextStyle(
              fontWeight: widget.amountWeight ?? FontWeight.w800,
              color: sign > 0 ? incText(p) : expText(p)),
        ),
        ),
      ],
    );
    final body = widget.inGroup
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
            child: row,
          )
        : Container(
            margin: const EdgeInsets.only(bottom: Sp.x8),
            padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x10),
            decoration: BoxDecoration(
              color: (p.text.computeLuminance() > 0.5
                  ? Colors.white.withValues(alpha: .08)
                  : Colors.white),
              borderRadius: BorderRadius.circular(Rd.xl),
              border: Border.all(color: p.line),
            ),
            child: row,
          );

    // (290) الصف بيتقرا كنص عادي من غير ما يقول إنه بيتفتح أو إن فيه ضغطة مطوّلة.
    final tr = a.tr;
    return Builder(
      builder: (rowCtx) => Semantics(
        hint: tr.t('tx_row_hint'),
        child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          _long = false;
          if (!noAnim) setState(() => _down = true);
        },
        onTapUp: (_) {
          if (_long) {
            _long = false;
            if (_down) setState(() => _down = false);
            return;
          }
          if (_down) setState(() => _down = false);
          openTxDetail(rowCtx, x, widget.cur);
        },
        onTapCancel: () {
          if (_down) setState(() => _down = false);
        },
        onLongPress: () {
          _long = true;
          if (_down) setState(() => _down = false);
          // (256) مستطيل السطر — قشرة التكرار بتطلع من هنا
          final box = rowCtx.findRenderObject() as RenderBox?;
          if (box != null && box.hasSize) {
            lastRowRect = box.localToGlobal(Offset.zero) & box.size;
          }
          final f = widget.onLongPress;
          if (f != null) {
            f();
          } else {
            showTxActions(rowCtx, x, widget.cur);
          }
        },
        child: AnimatedScale(
          scale: _down ? 1.03 : 1,
          duration: Duration(milliseconds: noAnim ? 0 : 120),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: Duration(milliseconds: noAnim ? 0 : 120),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Rd.xl),
              boxShadow: _down
                  ? [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: .14),
                          blurRadius: 18,
                          offset: const Offset(0, 7))
                    ]
                  : const [],
            ),
            child: body,
          ),
        ),
      ),
      ),
    );
  }
}
