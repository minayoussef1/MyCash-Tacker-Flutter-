import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/notif/capture_cat.dart';
import '../core/notif/capture_dup.dart';
import '../core/sms/sms_ask.dart';
import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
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
    if (items.isEmpty) {
      // (526) مفيش اقتراح حركة، بس فيه رقم مش متسجل بيبعت رسايل فلوس:
      // بنسأله يضيفه بدل ما نتجاهله.
      final asks = SmsAsk.all(d);
      if (asks.isEmpty) return const SizedBox.shrink();
      return _AskCard(ask: asks.first, more: asks.length - 1);
    }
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
          .replaceFirst('{a}', amtText(b.amount, cur));
      sub = '${t('sms_bill_due')} ${smsStamp(b.due)}';
    } else {
      final b = first.tx!;
      final amt = amtText(b.total, cur);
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
                    borderRadius: BorderRadius.circular(Rd.s)),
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
                child: PressDim(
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
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: dup ? p.inp : a.acc[0],
                      borderRadius: BorderRadius.circular(Rd.l),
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
                child: PressDim(
                  onTap: () => first.kind == 'bill'
                      ? showSmsBill(context, first)
                      : showSmsReview(context, first.tx!),
                  child: Container(
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: dup ? a.acc[0] : p.inp,
                      borderRadius: BorderRadius.circular(Rd.l),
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

/// (526) كارت «رقم مش متسجل بيبعتلك رسايل فلوس». بيظهر في نفس مكان تنبيه
/// رسايل البنك، بنفس لغته البصرية، وبضغطة واحدة الرقم بيتضاف كمصدر.
class _AskCard extends ConsumerWidget {
  final Map<String, dynamic> ask;
  final int more;
  const _AskCard({required this.ask, required this.more});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final who = '${ask['s'] ?? ''}';
    final body = '${ask['b'] ?? ''}';

    return IosCard(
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
                    borderRadius: BorderRadius.circular(Rd.s)),
                child: Icon(CupertinoIcons.person_crop_circle_badge_plus,
                    size: 18, color: a.acc[0]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(t('sms_ask_head').replaceFirst('{s}', who),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: p.text, height: 1.4)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 44, end: Sp.x4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t('sms_ask_sub'),
                    style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.5)),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: Fs.cap, color: p.mut)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: PressDim(
                  onTap: () async {
                    // (527) النوع مش بيتفترض: بنسأل قبل الإضافة، لأن النوع
                    // بيغيّر طريقة قراءة الرسالة (فاتورة مقابل حركة).
                    final type = await _pickType(context, a);
                    if (type == null) return;
                    final n = ref.read(appProvider.notifier);
                    final list = [
                      for (final src in SmsInbox.sources(d)) src.toJson(),
                      {'name': who, 'type': type},
                    ];
                    n.setRest('smsSenders', list);
                    SmsAsk.drop(n, d, who);
                  },
                  child: Container(
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: a.acc[0],
                      borderRadius: BorderRadius.circular(Rd.l),
                    ),
                    child: Text(t('sms_ask_add'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PressDim(
                  onTap: () => SmsAsk.drop(ref.read(appProvider.notifier), d, who),
                  child: Container(
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.inp,
                      borderRadius: BorderRadius.circular(Rd.l),
                    ),
                    child: Text(t('sms_ask_skip'),
                        style: TextStyle(
                            fontWeight: FontWeight.w700, color: p.text)),
                  ),
                ),
              ),
            ],
          ),
          if (more > 0) ...[
            const SizedBox(height: 8),
            Text(t('sms_ask_more').replaceFirst('{n}', d2a(more)),
                style: TextStyle(fontSize: Fs.small, color: p.mut)),
          ],
        ],
      ),
    );
  }
}

/// (527) شيت صغير بتلات اختيارات — مش صف تالت في الكارت.
Future<String?> _pickType(BuildContext context, AppScope a) {
  final t = a.tr.t;
  return showAppSheet<String>(
    context,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t('sms_ask_pick'),
            style: TextStyle(fontSize: Fs.navTitle, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        IosGroup(rows: [
          for (final e in const [
            ('bank', 'sms_ask_bank'),
            ('wallet', 'sms_ask_wallet'),
            ('bills', 'sms_ask_bills'),
          ])
            PressHighlight(
              onTap: () => Navigator.of(context).pop(e.$1),
              child: ConstrainedBox(
                key: ValueKey('smsAskType-${e.$1}'),
                constraints: const BoxConstraints(minHeight: 44),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Sp.x14, vertical: Sp.x10),
                    child: Text(t(e.$2),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
        ]),
      ],
    ),
    fitContent: true,
  );
}
