import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/sms/bank_sms.dart';
import '../core/sms/bill_sms.dart';
import '../core/sms/sms_auto.dart';
import '../core/sms/sms_bridge.dart';
import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'sms_senders_screen.dart';
import 'sms_sheets.dart';
import 'widgets.dart';

void openBankSms(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const BankSmsScreen()));




/// شاشة رسائل البنك: بتوريك اللي وصل في الانتظار وتسألك دي كانت إيه.
/// كل حاجة على الجهاز، مفيش أي بيانات بتطلع منه.
class BankSmsScreen extends ConsumerStatefulWidget {
  const BankSmsScreen({super.key});

  @override
  ConsumerState<BankSmsScreen> createState() => _BankSmsScreenState();
}

class _BankSmsScreenState extends ConsumerState<BankSmsScreen> {
  bool _bridge = false;
  bool _native = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    SmsBridge.available().then((v) {
      if (mounted) setState(() => _bridge = v);
    });
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _paste() async {
    final t = AppScope.of(context).tr.t;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final txt = data?.text ?? '';
    if (txt.trim().isEmpty) {
      _toast(t('sms_clip_empty'));
      return;
    }
    final bill = BillSmsParser.parse(txt);
    if (bill != null) {
      final n = ref.read(appProvider.notifier).smsAddBills([bill]);
      _toast(n > 0 ? t('sms_added') : t('sms_dup'));
      return;
    }
    final found = <BankSms>[];
    final whole = BankSmsParser.parse(txt);
    if (whole != null) {
      found.add(whole);
    } else {
      for (final line in txt.split('\n')) {
        final b = BankSmsParser.parse(line);
        if (b != null) found.add(b);
      }
    }
    if (found.isEmpty) {
      _toast(t('sms_bad'));
      return;
    }
    final n = ref.read(appProvider.notifier).smsAdd(found);
    _toast(n > 0 ? t('sms_added') : t('sms_dup'));
  }

  Future<void> _check() async {
    final t = AppScope.of(context).tr.t;
    setState(() => _busy = true);
    try {
      final n = await SmsAuto.sync(
          ref.read(appProvider), ref.read(appProvider.notifier),
          force: true);
      if (!mounted) return;
      _toast(n > 0 ? t('sms_added') : t('sms_dup'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// بيطلب إذن قراءة الرسائل، وبعدها بيستنى المستخدم يرد ويجيب الرسائل.
  Future<void> _askPerm() async {
    final t = AppScope.of(context).tr.t;
    final sent = await SmsBridge.request();
    if (!sent) {
      // مفيش جانب أندرويدي في النسخة دي
      if (mounted) setState(() => _native = false);
      return;
    }
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      if (await SmsBridge.available()) {
        setState(() => _bridge = true);
        await _check();
        return;
      }
    }
    if (mounted) _toast(t('sms_perm_no'));
  }

  Widget _btn(AppScope a, String label, VoidCallback? f, {bool primary = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GestureDetector(
          onTap: _busy ? null : f,
          child: Opacity(
            opacity: _busy ? 0.5 : 1,
            child: Container(
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: primary ? LinearGradient(colors: a.acc) : null,
                color: primary ? null : a.pal.inp,
                borderRadius: BorderRadius.circular(16),
                border: primary ? null : Border.all(color: a.pal.line),
              ),
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                      color: primary ? Colors.white : a.pal.text)),
            ),
          ),
        ),
      );

  Widget _card(AppScope a, BankSms b, String cur) {
    final t = a.tr.t;
    final p = a.pal;
    final col = b.isIn ? Sem.inc : Sem.exp;
    final head = b.isIn
        ? '${t('sms_in')}${b.party == null ? '' : ' · ${b.party}'}'
        : '${t('sms_out')}${b.terminal == null ? '' : ' · ${b.terminal}'}';
    final sub = b.account == null
        ? smsStamp(b.when)
        : '${smsStamp(b.when)} · ${t('sms_acct')} ${b.account}';
    return IosCard(
      onTap: () => showSmsReview(context, b),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: col.withValues(alpha: .15), borderRadius: BorderRadius.circular(10)),
            child: Icon(
                b.kind == 'atm'
                    ? Icons.local_atm_rounded
                    : (b.isIn ? Icons.south_west_rounded : Icons.north_east_rounded),
                size: 20,
                color: col),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(head,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                const SizedBox(height: 3),
                Text(sub, style: TextStyle(fontSize: 12, color: p.mut)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('${b.isIn ? '+' : '-'}${fmtNum(b.total)} $cur',
              style: TextStyle(fontWeight: FontWeight.w800, color: col)),
        ],
      ),
    );
  }

  /// كارت فاتورة في الانتظار: مش بتتحوّل فاتورة غير لما المستخدم يأكد.
  Widget _billCard(AppScope a, SmsPending it, String cur) {
    final t = a.tr.t;
    final p = a.pal;
    final b = it.bill!;
    return IosCard(
      onTap: () => showSmsBill(context, it),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: Sem.loan.withValues(alpha: .15), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.receipt_long_rounded, size: 20, color: Sem.loan),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${b.title} · ${b.line}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                const SizedBox(height: 3),
                Text('${t('sms_bill_due')} ${smsStamp(b.due)}',
                    style: TextStyle(fontSize: 12, color: p.mut)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('${fmtNum(b.amount)} $cur',
              style: const TextStyle(fontWeight: FontWeight.w800, color: Sem.loan)),
        ],
      ),
    );
  }

  /// صف محفظة: مفتاح متابعة رصيد البنك + الرصيد المتوقع + الفرق لو فيه.
  Widget _walletTile(AppScope a, AppData d, Wallet w) {
    final t = a.tr.t;
    final p = a.pal;
    final cur = d.settings.cur;
    final src = SmsInbox.sourceOf(d, w.id);
    final bal = src == null ? null : SmsInbox.bankBalance(d, w.id);
    final note = src == null ? null : SmsInbox.noteOf(d, w.id);
    final diff = note == null ? null : note['diff'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(w.ico, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(walletLabel(w.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
              ),
              const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 8),
          Seg<String>(
            value: src ?? '',
            onChanged: (v) => ref
                .read(appProvider.notifier)
                .setWalletSource(w.id, v.isEmpty ? null : v),
            items: [
              ('', t('sms_src_none')),
              ('alexbank', 'ALEXBANK'),
              ('vfcash', 'VF Cash'),
            ],
          ),
          if (src != null) ...[
            const SizedBox(height: 6),
            Text(
                bal == null
                    ? t('sms_no_bal')
                    : '${t('sms_bank_bal')} ${fmtNum(bal)} $cur',
                style: TextStyle(fontSize: 12, color: p.mut)),
            if (diff is num)
              Text('${t('sms_diff')} ${fmtNum(diff.abs())} $cur',
                  style: TextStyle(fontSize: 12, color: Sem.exp)),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final pend = SmsInbox.pending(d);
    final srcs = SmsInbox.sources(d);
    final on = SmsInbox.isOn(d);
    final cur = d.settings.cur;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 30),
            children: [
              IosSubHeader(title: t('sms_title')),
              IosCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t('sms_sub'),
                        style: TextStyle(fontSize: 12.5, color: p.mut, height: 1.7)),
                    const SizedBox(height: 6),
                    Text(t('sms_local'),
                        style: TextStyle(fontSize: 12, color: p.mut, height: 1.6)),
                  ],
                ),
              ),
              IosGroup(rows: [
                IosRow(
                  icon: CupertinoIcons.person_2_fill,
                  color: const Color(0xFF8E8E93),
                  label: t('sms_src_title'),
                  value: '${srcs.length}',
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const SmsSendersScreen())),
                ),
              ]),
              IosGroup(rows: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: const Color(0xFF34C759),
                            borderRadius: BorderRadius.circular(7)),
                        child: const Icon(CupertinoIcons.chat_bubble_text_fill,
                            size: 17, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t('sms_on'),
                                style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w500,
                                    color: p.text)),
                            const SizedBox(height: 2),
                            Text(t('sms_on_sub'),
                                style: TextStyle(fontSize: 12, color: p.mut, height: 1.5)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IosSwitch(
                          value: on,
                          onChanged: (v) =>
                              ref.read(appProvider.notifier).setSmsOn(v)),
                    ],
                  ),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
                child: Text(t('sms_wallets'),
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                child: Text(t('sms_wallets_sub'),
                    style: TextStyle(fontSize: 12, color: p.mut, height: 1.5)),
              ),
              if (d.wallets.isEmpty)
                IosCard(
                  child: Text(t('sms_none'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: p.mut)),
                )
              else
                IosGroup(rows: [for (final w in d.wallets) _walletTile(a, d, w)]),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                child: Text('${t('sms_pending')} · ${pend.length}',
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
              ),
              if (pend.isEmpty)
                IosCard(
                  child: Text(t('sms_none'),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: p.mut)),
                )
              else
                for (final it in pend)
                  it.kind == 'bill' ? _billCard(a, it, cur) : _card(a, it.tx!, cur),
              const SizedBox(height: 6),
              if (!_bridge && _native)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  child: Text(t('sms_perm_sub'),
                      style: TextStyle(fontSize: 12, color: p.mut, height: 1.5)),
                ),
              if (!_bridge && _native) _btn(a, t('sms_perm_btn'), _askPerm),
              _btn(a, t('sms_paste'), _paste, primary: true),
              if (_bridge) _btn(a, t('sms_check'), _check),
              if (pend.isNotEmpty)
                _btn(a, t('sms_clear'), () {
                  ref.read(appProvider.notifier).smsClear();
                }),
            ],
          ),
        ),
      ),
    );
  }
}
