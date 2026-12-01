import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'sms_screen.dart';
import 'sms_sheets.dart';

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
            padding: const EdgeInsets.only(left: 44, right: 4),
            child: Text(sub, style: TextStyle(fontSize: 12, color: p.mut)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => first.kind == 'bill'
                      ? showSmsBill(context, first)
                      : showSmsReview(context, first.tx!),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: a.acc),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(t('sms_yes'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () =>
                      ref.read(appProvider.notifier).smsDismiss(first.pid),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.inp,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: p.line),
                    ),
                    child: Text(t('sms_skip'),
                        style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                  ),
                ),
              ),
            ],
          ),
          if (items.length > 1) ...[
            const SizedBox(height: 8),
            Text(t('sms_home_more').replaceFirst('{n}', '${items.length - 1}'),
                style: TextStyle(fontSize: 12, color: p.mut)),
          ],
        ],
      ),
    );
  }
}
