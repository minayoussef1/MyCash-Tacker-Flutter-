// (530) كارت الرد على سؤال بالصوت: الإيصال هو المحتوى، والنوع والمبلغ
// والتاريخ تحته، وسطر «افتح أو نزّل». لو الشهر فيه أكتر من إيصال، كلهم
// كروت صغيرة — مش بنطلب من المستخدم يضيّق السؤال.
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/logic/ask_logic.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/sys.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'stack_menu.dart' show showAppSheet;

/// سطر الرد + الكروت. بيتنادى من شيت الصوت لما الجملة تبقى سؤال.
class AskAnswer extends StatelessWidget {
  final AskQuery q;
  final List<Tx> hits;
  final void Function(Tx) onOpen;
  final void Function(Tx) onSave;

  const AskAnswer({
    super.key,
    required this.q,
    required this.hits,
    required this.onOpen,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final inMonth = q.month == null
        ? ''
        : t('ask_in_month').replaceFirst('{m}', monthName(q.month!));
    final year = q.year == null ? '' : ' ${fmtNum(q.year!)}';
    if (hits.isEmpty) {
      return _bubble(
        context,
        '${t('ask_none')}${q.bill.isEmpty ? '' : ' ${billLabel(q.bill)}'}$inMonth$year',
        mine: false,
      );
    }
    final one = hits.length == 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _bubble(
          context,
          one
              ? '${t('ask_one')}$inMonth:'
              : '${t('ask_many').replaceFirst('{n}', fmtNum(hits.length))}$inMonth:',
          mine: false,
        ),
        if (one)
          _Card(tx: hits.first, q: q, onOpen: onOpen, onSave: onSave)
        else
          for (final t in hits)
            _Card(tx: t, q: q, small: true, onOpen: onOpen, onSave: onSave),
        Padding(
          padding: const EdgeInsets.only(top: Sp.x4),
          child: Text('${fmtNum(hits.length)} ${a.tr.t('ask_of')} ${fmtNum(hits.length)}',
              style: TextStyle(fontSize: Fs.cap, color: p.mut)),
        ),
      ],
    );
  }

  Widget _bubble(BuildContext c, String text, {required bool mine}) {
    final a = AppScope.of(c);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: Sp.x4),
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
        decoration: BoxDecoration(
          color: mine ? a.acc[0] : Colors.white,
          borderRadius: BorderRadius.circular(Rd.xl),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: Fs.body,
                height: 1.4,
                color: mine ? Colors.white : a.pal.text)),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Tx tx;
  final AskQuery q;
  final bool small;
  final void Function(Tx) onOpen;
  final void Function(Tx) onSave;

  const _Card({
    required this.tx,
    required this.q,
    required this.onOpen,
    required this.onSave,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final img = '${tx.extra['img'] ?? ''}';
    final bill = '${tx.extra['bill'] ?? ''}';
    final file = File(img);
    final has = img.isNotEmpty && file.existsSync();

    Widget photo() => has
        ? Image.file(file, fit: BoxFit.cover)
        : Container(
            color: const Color(0xFFE9E9EE),
            child: Center(
                child: Icon(CupertinoIcons.doc_text, size: 28, color: p.mut)),
          );

    return GestureDetector(
      onTap: () => onOpen(tx),
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: Sp.x6),
        padding: const EdgeInsets.all(Sp.x12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(Rd.xl),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: small ? 30 : 36,
              height: small ? 30 : 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: Sys.incomeLight.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(Rd.s)),
              child: Icon(_billIcon(bill),
                  size: small ? 16 : 18, color: Sys.incomeLight),
            ),
            const SizedBox(width: Sp.x10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${a.tr.t('ask_bill')} ${billLabel(bill)}'
                        ' — ${monthName(_monthOf(tx))}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: small ? Fs.body : Fs.bodyL,
                            fontWeight: FontWeight.w700,
                            color: p.text)),
                    const SizedBox(height: 2),
                    Text('${_dayLabel(tx)} · ${fmtNum(tx.amt)} ${tx.cur.isEmpty ? '' : tx.cur}',
                        style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                  ]),
            ),
          ]),
          const SizedBox(height: Sp.x10),
          ClipRRect(
            borderRadius: BorderRadius.circular(Rd.l),
            child: SizedBox(
                height: small ? 90 : 150,
                width: double.infinity,
                child: photo()),
          ),
          if (!small) ...[
            const SizedBox(height: Sp.x10),
            Row(children: [
              GestureDetector(
                // (530) السطر بيفتح الإيصال كامل، والتنزيل جوه الشاشة اللي
                // بتفتح — مش تنزيل على طول من غير ما يشوف الصورة.
                onTap: () => onOpen(tx),
                child: Row(children: [
                  Icon(CupertinoIcons.arrow_down_to_line,
                      size: 16, color: a.acc[0]),
                  const SizedBox(width: 6),
                  Text(a.tr.t('ask_open_save'),
                      style: TextStyle(
                          fontSize: Fs.sub,
                          fontWeight: FontWeight.w600,
                          color: a.acc[0])),
                ]),
              ),
            ]),
          ],
        ]),
      ),
    );
  }

  static int _monthOf(Tx tx) {
    final d = tx.date;
    return d.length >= 7 ? (int.tryParse(d.substring(5, 7)) ?? 1) : 1;
  }

  static String _dayLabel(Tx tx) {
    final d = tx.date;
    if (d.length < 10) return d;
    return '${fmtNum(int.parse(d.substring(8, 10)))} ${monthName(_monthOf(tx))} ${fmtNum(int.parse(d.substring(0, 4)))}';
  }

  static IconData _billIcon(String bill) => switch (bill) {
        kBillGas => CupertinoIcons.flame_fill,
        kBillElec => CupertinoIcons.bolt_fill,
        kBillWater => CupertinoIcons.drop_fill,
        kBillNet => CupertinoIcons.wifi,
        kBillPhone => CupertinoIcons.phone_fill,
        _ => CupertinoIcons.doc_text,
      };
}

/// شاشة عرض الإيصال كامل + تنزيل للجاليري.
Future<void> openReceipt(BuildContext c, Tx tx, {required Future<bool> Function(String) save}) async {
  final img = '${tx.extra['img'] ?? ''}';
  final file = File(img);
  await showAppSheet(
    c,
    Column(mainAxisSize: MainAxisSize.min, children: [
      if (file.existsSync())
        ClipRRect(
            borderRadius: BorderRadius.circular(Rd.xl),
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 520),
                child: Image.file(file, fit: BoxFit.contain)))
      else
        Padding(
          padding: const EdgeInsets.all(Sp.x24),
          child: Text(AppScope.of(c).tr.t('ask_img_missing')),
        ),
      const SizedBox(height: Sp.x12),
      CupertinoButton(
        color: const Color(0xFF0A84FF),
        borderRadius: BorderRadius.circular(Rd.l),
        onPressed: () async {
          final ok = await save(img);
          if (c.mounted && ok) Navigator.pop(c);
        },
        child: Text(AppScope.of(c).tr.t('ask_save_gallery')),
      ),
    ]),
  );
}
