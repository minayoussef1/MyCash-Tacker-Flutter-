import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'field_dec.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'stack_menu.dart';
import 'wheel_pickers.dart';
import 'digit_roll.dart';
import '../core/theme/tokens.dart';
import '../core/voice/tts.dart';

/// (553) الرد الصوتي بعد أي حفظ صوتي. مكانه هنا — جنب مسار الحفظ المشترك —
/// مش جوّه شاشة، عشان أي مسار صوتي جديد يعدي على نفس البوابة.
///
/// المفتاح `rest['ttsOn']` بيتقرأ هنا: المستدعي ما بيقررش حاجة. مقفول =
/// سكوت تام ومن غير أي نداء للجسر. مفتوح والمحرك مش قادر = بيرجع سطر
/// «الصوت مش متاح» بالسبب عشان اللي حواليه يعرضه.
Future<String?> saySaved(
    BuildContext c, WidgetRef ref, List<TtsItem> items) async {
  if (items.isEmpty) return null;
  final a = AppScope.of(c);
  final t = a.tr.t;
  final d = ref.read(appProvider);
  final reply = ttsReply(items, ar: a.tr.isAr, cur: d.settings.cur);
  return Tts.replyIfOn(
    on: d.rest['ttsOn'] == true,
    text: reply,
    lang: a.tr.isAr ? 'ar' : 'en',
    noLine: t('tts_no'),
    whyLine: t('tts_why'),
    reasons: {
      TtsStatus.missingBridge: t('tts_r_bridge'),
      TtsStatus.noEngine: t('tts_r_engine'),
      TtsStatus.noLanguage: t('tts_r_lang'),
      TtsStatus.failed: t('tts_r_other'),
    },
  );
}

/// أكشنز صف المعاملة (مرحلة 166): سحب = تعديل/حذف، وضغطة مطوّلة = قائمة
/// تعديل/تكرار/حذف. الحذف دايمًا بتأكيد، والتعديل بيحافظ على باقي حقول العملية
/// (محفظة/تحويل/تقسيم/ديون/مرفقات/أهداف) زي ما هي بالظبط.

/// دايالوج تأكيد الحذف — بيرجع true لو المستخدم وافق.
Future<bool> confirmTxDelete(BuildContext context, Tx x) async {
  final a = AppScope.of(context);
  final t = a.tr.t;
  final ok = await showIosAlert<bool>(
    context,
    content: Text(t('delete_q'), style: TextStyle(color: a.pal.text)),
    actions: [
      IosAlertAction(t('cancel'), null),
      IosAlertAction(t('delete'), true, destructive: true),
    ],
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
        payee: x.payee, tags: x.tags, parts: x.parts,
        cur: x.cur, amtBase: x.amtBase,
        extra: x.extra,
      ));
}

/// شيت التعديل: مبلغ + ملاحظة + فئة (للمصروف/الدخل) + تاريخ. باقي الحقول بتفضل
/// زي ما هي (updateTx بيبني Tx جديد واخد القيم القديمة).
Future<void> showTxEdit(BuildContext context, Tx x, {required String cur}) {
  // (284) نفس بوابة شيت الإضافة: تعديل مفتوح ومحدش حفظه ما يتقفلش بالسكوت.
  final k = GlobalKey<_TxEditState>();
  return showAppSheet(context, _TxEdit(key: k, x: x, cur: cur),
      canClose: () => !(k.currentState?.dirty ?? false),
      onBlocked: () => k.currentState?.askLeave());
}

class _TxEdit extends ConsumerStatefulWidget {
  final Tx x;
  final String cur;
  const _TxEdit({super.key, required this.x, required this.cur});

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
  void initState() {
    super.initState();
    _amt.addListener(_onAmt);
  }

  void _onAmt() {
    if (mounted) setState(() {});
  }

  String _sig() => '${_amt.text}|${_note.text}|$_cat|${isoDay(_date)}';
  late final String _snap = _sig();

  bool get dirty => _sig() != _snap;

  Future<void> askLeave() async {
    final t = AppScope.of(context).tr.t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(t('add_leave_t')),
        content: Text(t('add_leave_s')),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('add_stay'))),
          CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('add_leave'))),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop();
  }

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
          padding: const EdgeInsets.only(top: Sp.x10, bottom: Sp.x6),
          child: Text(s,
              style: TextStyle(
                  fontSize: Fs.sub, fontWeight: FontWeight.w600, color: p.mut)),
        );
    Widget field(TextEditingController c, {TextInputType? kb}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
          decoration: BoxDecoration(
            color: p.inp,
            borderRadius: BorderRadius.circular(Rd.m),
          ),
          child: TextField(
            controller: c,
            keyboardType: kb,
            style: TextStyle(color: p.text, fontSize: Fs.body),
            decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: Sp.x12)),
          ),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(t('edit'),
              style: TextStyle(
                  fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
        ),
        lab(t('amount')),
        // (252) المبلغ بقى عدّاد: كل رقم في عمود بيلف لما يتغيّر، والحقل
        // الحقيقي تحته بنص شفاف فالكيبورد والمؤشر شغالين زي ما هما.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
          decoration: BoxDecoration(
            color: p.inp,
            borderRadius: BorderRadius.circular(Rd.m),
          ),
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              TextField(
                controller: _amt,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                // (512) تجميع الأرقام حيّ.
                inputFormatters: const [NumberGroupFormatter()],
                textAlign: TextAlign.right,
                textDirection: TextDirection.ltr,
                cursorColor: a.acc[0],
                style: const TextStyle(
                    color: Colors.transparent,
                    fontSize: Fs.big,
                    fontWeight: FontWeight.w800),
                decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: Sp.x12)),
              ),
              IgnorePointer(
                child: DigitRoll(
                  text: _amt.text.isEmpty ? '0' : _amt.text,
                  style: TextStyle(
                      fontSize: Fs.big,
                      fontWeight: FontWeight.w800,
                      color: p.text),
                ),
              ),
            ],
          ),
        ),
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
                        borderRadius: BorderRadius.circular(Rd.s),
                        border: Border.all(
                            color: _cat == c.$2 ? a.acc[0] : p.line),
                      ),
                      child: Text(catLabel(c.$2),
                          style: TextStyle(fontSize: Fs.sub, color: p.text)),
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
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.m),
            ),
            child: Text(d2a(isoDay(_date)),
                style: TextStyle(color: p.text, fontSize: Fs.body)),
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _save,
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accentFill(a.acc[0]),
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Text(t('save'),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: Fs.bodyL)),
          ),
        ),
      ],
    );
  }
}
