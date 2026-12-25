import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/notif/capture_cat.dart';
import '../core/notif/capture_dup.dart';
import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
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
    // (549) اقتراح المصدر خرج من الفيد: بقى صف في آخر كارت «حساباتك»
    // (sms_ask_row.dart). الكارت ده بقى للحركات بس.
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
      sub = b.whenKnown ? smsStamp(b.when) : t('sms_when_unknown');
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

/// (555) شيت رسالة البنك عند فتح التطبيق.
///
/// الكارت خرج من الرئيسية (مينا عايز الرئيسية ملخص فاضي)، والرسالة بقت تفتح
/// لوحدها أول ما التطبيق يفتح — بس لو فيه رسالة لسه ما اتأكدتش. الشيت فيه
/// التلات قرارات اللي كان الكارت بيعرضهم: تأكيد، تعديل، تجاهل.
///
/// الإغلاق بأي طريق (تجاهل، أو سحب الشيت، أو لمسة الحاجز) بيسجّل الرسالة
/// «متشافتة»، فمش بترجع تاني لنفس الرسالة.
class SmsStartSheet extends ConsumerStatefulWidget {
  const SmsStartSheet({super.key, required this.pid});

  /// معرّف الرسالة اللي الشيت فتح عشانها.
  final String pid;

  @override
  ConsumerState<SmsStartSheet> createState() => _SmsStartSheetState();
}

class _SmsStartSheetState extends ConsumerState<SmsStartSheet> {
  bool _handled = false;

  /// (555) أي إغلاق (تجاهل، سحب، لمسة الحاجز) بيسجّل إن الشيت اتفتح للرسالة
  /// دي، فمش بيفتح تاني. الرسالة نفسها بتفضل في الجرس — مش بنشيلها هنا:
  /// اللي بيشيلها هو «تأكيد» أو «تعديل» لما يخلصوا.
  @override
  void dispose() {
    if (!_handled) {
      _handled = true;
      final d = ref.read(appProvider);
      final raw = d.rest['smsSheetShown'];
      final m = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      m[widget.pid] = 1;
      ref.read(appProvider.notifier).setRest('smsSheetShown', m);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final hit = SmsInbox.pending(d).where((x) => x.pid == widget.pid).toList();
    if (hit.isEmpty) return const SizedBox.shrink();
    final first = hit.first;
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
      sub = b.whenKnown ? smsStamp(b.when) : t('sms_when_unknown');
    }

    Widget act(String label, Color bg, Color fg, VoidCallback onTap) => Expanded(
          child: PressDim(
            onTap: onTap,
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: bg, borderRadius: BorderRadius.circular(Rd.l)),
              child: Text(label,
                  style: TextStyle(fontWeight: FontWeight.w800, color: fg)),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        fontSize: Fs.small,
                        fontWeight: FontWeight.w600,
                        color: p.text)),
              ],
              if (dup) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: Sp.x8, vertical: Sp.x3),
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
        const SizedBox(height: 14),
        Row(
          children: [
            act(t('confirm'), dup ? p.inp : a.acc[0],
                dup ? p.text : Colors.white, () {
              _handled = true;
              final n = ref.read(appProvider.notifier);
              Navigator.pop(context);
              if (first.kind == 'bill') {
                showSmsBill(context, first);
                return;
              }
              if (guessCat != null && !dup) {
                n.smsCommit(first.tx!.id, cat: guessCat);
                return;
              }
              showSmsReview(context, first.tx!);
            }),
            const SizedBox(width: 8),
            act(t('edit'), dup ? a.acc[0] : p.inp,
                dup ? Colors.white : p.text, () {
              _handled = true;
              Navigator.pop(context);
              if (first.kind == 'bill') {
                showSmsBill(context, first);
              } else {
                showSmsReview(context, first.tx!);
              }
            }),
            const SizedBox(width: 8),
            act(t('sms_unread_ignore'), p.inp, p.text, () {
              // (555) «تجاهل» بيقفل الشيت وخلاص: الرسالة بتفضل في الجرس.
              _handled = true;
              final d0 = ref.read(appProvider);
              final raw = d0.rest['smsSheetShown'];
              final m = raw is Map
                  ? Map<String, dynamic>.from(raw)
                  : <String, dynamic>{};
              m[widget.pid] = 1;
              ref.read(appProvider.notifier).setRest('smsSheetShown', m);
              Navigator.pop(context);
            }),
          ],
        ),
        if (hit.length > 1) ...[
          const SizedBox(height: 8),
          Text(t('sms_home_more').replaceFirst('{n}', d2a(hit.length - 1)),
              style: TextStyle(fontSize: Fs.small, color: p.mut)),
        ],
      ],
    );
  }
}
