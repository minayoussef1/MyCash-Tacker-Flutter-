import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'stack_menu.dart';
import 'wheel_pickers.dart';

/// أكشنز صف المعاملة (مرحلة 166): سحب = تعديل/حذف، وضغطة مطوّلة = قائمة
/// تعديل/تكرار/حذف. الحذف دايمًا بتأكيد، والتعديل بيحافظ على باقي حقول العملية
/// (محفظة/تحويل/تقسيم/ديون/مرفقات/أهداف) زي ما هي بالظبط.

/// دايالوج تأكيد الحذف — بيرجع true لو المستخدم وافق.
Future<bool> confirmTxDelete(BuildContext context, Tx x) async {
  final a = AppScope.of(context);
  final t = a.tr.t;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: a.pal.panel,
      content: Text(t('delete_q'), style: TextStyle(color: a.pal.text)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t('cancel'))),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('delete'), style: const TextStyle(color: Sem.exp))),
      ],
    ),
  );
  return ok == true;
}

/// تكرار المعاملة: نسخة جديدة بـ id ووقت تسجيل جداد ونفس باقي البيانات والتاريخ.
void duplicateTx(WidgetRef ref, Tx x) {
  final now = DateTime.now();
  ref.read(appProvider.notifier).addTx(Tx(
        id: '${now.millisecondsSinceEpoch}',
        type: x.type,
        cat: x.cat,
        note: x.note,
        date: x.date,
        amt: x.amt,
        t: now.millisecondsSinceEpoch,
        w: x.w,
        w2: x.w2,
        ref: x.ref,
        bill: x.bill,
        goal: x.goal,
        extra: x.extra,
      ));
}

/// قائمة الضغط المطوّل: تعديل / تكرار / حذف (شيت سفلي على طريقة iOS).
Future<void> showTxActions(BuildContext context, WidgetRef ref, Tx x,
        {required String cur}) =>
    showAppSheet(context, _TxActions(parent: context, ref: ref, x: x, cur: cur));

class _TxActions extends StatelessWidget {
  final BuildContext parent;
  final WidgetRef ref;
  final Tx x;
  final String cur;
  const _TxActions(
      {required this.parent, required this.ref, required this.x, required this.cur});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;

    Widget act(IconData ic, String label, Color col, void Function() onTap) =>
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.line),
            ),
            child: Row(
              children: [
                Icon(ic, color: col, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      style:
                          TextStyle(fontWeight: FontWeight.w700, color: col)),
                ),
              ],
            ),
          ),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        act(CupertinoIcons.pencil, t('edit'), p.text, () {
          Navigator.pop(context);
          showTxEdit(parent, x, cur: cur);
        }),
        act(CupertinoIcons.plus_square_on_square, t('duplicate'), p.text, () {
          Navigator.pop(context);
          duplicateTx(ref, x);
        }),
        act(CupertinoIcons.trash, t('delete'), Sem.exp, () async {
          Navigator.pop(context);
          if (await confirmTxDelete(parent, x)) {
            ref.read(appProvider.notifier).deleteTx(x.id);
          }
        }),
      ],
    );
  }
}

/// شيت التعديل: مبلغ + ملاحظة + فئة (للمصروف/الدخل) + تاريخ. باقي الحقول بتفضل
/// زي ما هي (updateTx بيبني Tx جديد واخد القيم القديمة).
Future<void> showTxEdit(BuildContext context, Tx x, {required String cur}) =>
    showAppSheet(context, _TxEdit(x: x, cur: cur));

class _TxEdit extends ConsumerStatefulWidget {
  final Tx x;
  final String cur;
  const _TxEdit({required this.x, required this.cur});

  @override
  ConsumerState<_TxEdit> createState() => _TxEditState();
}

class _TxEditState extends ConsumerState<_TxEdit> {
  Tx get x => widget.x;
  late final TextEditingController _amt = TextEditingController(
      text: '${x.amt == x.amt.truncate() ? x.amt.toInt() : x.amt}');
  late final TextEditingController _note = TextEditingController(text: x.note);
  late String _cat = x.cat;
  late DateTime _date = DateTime.tryParse(x.date) ?? DateTime.now();

  @override
  void dispose() {
    _amt.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final r = await pickDateWheel(
      context,
      initial: _date,
      first: DateTime(2000),
      last: DateTime(2100),
    );
    if (r != null) setState(() => _date = r);
  }

  void _save() {
    final v = parseAmount(_amt.text);
    if (v == null || v <= 0) return;
    ref.read(appProvider.notifier).updateTx(Tx(
          id: x.id,
          type: x.type,
          cat: _cat,
          amt: v,
          note: _note.text.trim(),
          date: isoDay(_date),
          t: x.t,
          w: x.w,
          w2: x.w2,
          ref: x.ref,
          bill: x.bill,
          goal: x.goal,
          extra: x.extra,
        ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final showCats = x.type == 'expense' || x.type == 'income';
    final cats = x.type == 'income' ? kIncomeCats : kExpenseCats;

    Widget lab(String s) => Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 6),
          child: Text(s,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: p.mut)),
        );
    Widget field(TextEditingController c, {TextInputType? kb}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: p.inp,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.line),
          ),
          child: TextField(
            controller: c,
            keyboardType: kb,
            style: TextStyle(color: p.text, fontSize: 15),
            decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 12)),
          ),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(t('edit'),
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w800, color: p.text)),
        ),
        lab(t('amount')),
        field(_amt, kb: const TextInputType.numberWithOptions(decimal: true)),
        lab(t('note')),
        field(_note),
        if (showCats) ...[
          lab(t('category')),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in cats)
                  GestureDetector(
                    onTap: () => setState(() => _cat = c.$2),
                    child: Container(
                      margin: const EdgeInsetsDirectional.only(end: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: _cat == c.$2
                            ? a.acc[0].withValues(alpha: .16)
                            : p.inp,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: _cat == c.$2 ? a.acc[0] : p.line),
                      ),
                      child: Text('${catIcon(c.$2)} ${catLabel(c.$2)}',
                          style: TextStyle(fontSize: 13, color: p.text)),
                    ),
                  ),
              ],
            ),
          ),
        ],
        lab(t('date')),
        GestureDetector(
          onTap: _pickDate,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.line),
            ),
            child: Text(d2a(isoDay(_date)),
                style: TextStyle(color: p.text, fontSize: 15)),
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _save,
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: a.acc[0],
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(t('save'),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16)),
          ),
        ),
      ],
    );
  }
}
