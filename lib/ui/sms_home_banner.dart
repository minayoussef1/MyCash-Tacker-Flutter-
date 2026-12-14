import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/notif/capture_cat.dart';
import '../core/notif/capture_dup.dart';
import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'sms_screen.dart';
import 'sms_sheets.dart';
import '../core/theme/tokens.dart';

/// كارت على الرئيسية: "وصلت رسالة من البنك، صرفت المبلغ ده؟" مع نعم / تجاهل.
class SmsHomeBanner extends ConsumerWidget {
  const SmsHomeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final items = SmsInbox.pending(d);
    if (items.isEmpty) return const SizedBox.shrink();
    final cur = d.settings.cur;
    final first = items.first;

    final firstTx = first.kind == 'tx' ? first.tx! : null;
    final dup = firstTx == null
        ? false
        : CaptureDup.inLedger(d.tx,
            amount: firstTx.total, isIn: firstTx.isIn, when: firstTx.when);
    final guessCat = firstTx == null ? null : CaptureCat.guess(d.tx, firstTx);
    final who = firstTx == null
        ? ''
        : ((firstTx.party ?? '').isNotEmpty
            ? firstTx.party!
            : ((firstTx.terminal ?? '').isNotEmpty ? firstTx.terminal! : ''));

    String head;
    String sub;
    if (first.kind == 'bill') {
      final b = first.bill!;
      head = t('sms_home_bill')
          .replaceFirst('{n}', '${b.title} · ${b.line}')
          .replaceFirst('{a}', '${fmtNum(b.amount)} $cur');
      sub = '${t('sms_bill_due')} ${smsStamp(b.due)}';
    } else {
      final b = first.tx!;
      final amt = '${fmtNum(b.total)} $cur';
      head = b.isIn
          ? t('sms_home_in').replaceFirst('{a}', amt)
          : (b.kind == 'atm'
              ? t('sms_home_atm').replaceFirst('{a}', amt)
              : t('sms_home_out').replaceFirst('{a}', amt));
      sub = smsStamp(b.when);
    }

    return IosCard(
      onTap: () => openBankSms(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: a.acc[0].withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(9)),
                child: Icon(CupertinoIcons.chat_bubble_text_fill,
                    size: 18, color: a.acc[0]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(head,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: p.text, height: 1.4)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            // (310) P2-19: start/end بدل left/right عشان RTL
            padding: const EdgeInsetsDirectional.only(start: 44, end: Sp.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sub, style: TextStyle(fontSize: Fs.small, color: p.mut)),
                if (who.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(who,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: Fs.small, fontWeight: FontWeight.w600, color: p.text)),
                ],
                if (dup) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: Sp.x8, vertical: Sp.x3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2B01E).withValues(alpha: .18),
                      borderRadius: BorderRadius.circular(Rd.xs),
                    ),
                    child: Text(t('cap_dup'),
                        style: const TextStyle(
                            fontSize: Fs.cap,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB07A00))),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    final n = ref.read(appProvider.notifier);
                    if (first.kind == 'bill') {
                      showSmsBill(context, first);
                      return;
                    }
                    // تأكيد بضغطة واحدة بس لما نعرف البند من تاريخ المستخدم.
                    // غير كده بيفتح المراجعة بدل ما نخترع بند.
                    if (guessCat != null && !dup) {
                      n.smsCommit(first.tx!.id, cat: guessCat);
                      return;
                    }
                    showSmsReview(context, first.tx!);
                  },
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: dup ? p.inp : a.acc[0],
                      borderRadius: BorderRadius.circular(13),
                      border: dup ? Border.all(color: p.line) : null,
                    ),
                    child: Text(t('confirm'),
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: dup ? p.text : Colors.white)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () => first.kind == 'bill'
                      ? showSmsBill(context, first)
                      : showSmsReview(context, first.tx!),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: dup ? a.acc[0] : p.inp,
                      borderRadius: BorderRadius.circular(13),
                      border: dup ? null : Border.all(color: p.line),
                    ),
                    child: Text(t('edit'),
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: dup ? Colors.white : p.text)),
                  ),
                ),
              ),
            ],
          ),
          if (items.length > 1) ...[
            const SizedBox(height: 8),
            Text(t('sms_home_more').replaceFirst('{n}', d2a(items.length - 1)),
                style: TextStyle(fontSize: Fs.small, color: p.mut)),
          ],
        ],
      ),
    );
  }
}
