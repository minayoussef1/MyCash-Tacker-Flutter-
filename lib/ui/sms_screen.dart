import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/sms/bank_sms.dart';
import '../core/sms/bill_sms.dart';
import '../core/sms/sms_auto.dart';
import '../core/sms/sms_bridge.dart';
import '../core/sms/sms_detect.dart';
import '../core/sms/sms_inbox.dart';
import '../core/sms/sms_unread.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import 'kit.dart';
import 'wallet_accounts.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'sms_review_screen.dart';
import 'sms_senders_screen.dart';
import 'sms_unread_screen.dart';
import 'sms_sheets.dart';
import 'stack_menu.dart';
import 'widgets.dart';
import 'ios_feedback.dart';
import '../core/theme/sys.dart';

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
  /// (417) سبب فشل اللزق، بيتشال أول ما اللزق ينجح.
  String? _clipErr;

  @override
  void initState() {
    super.initState();
    SmsBridge.available().then((v) {
      if (mounted) setState(() => _bridge = v);
    });
  }

  /// (192) نص الرسالة: القوالب المعروفة الأول، وبعدها المفكّك العام. اللي مش
  /// واضح بنسأل عنه (المصدر أو الاتجاه)، واللي اتقرى بالتخمين بيدخل الانتظار
  /// بعلامة "محتاجة مراجعة".
  Future<void> _paste() async {
    final t = AppScope.of(context).tr.t;
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final txt = data?.text ?? '';
    // (417) مفيش حاجة في الحافظة: سطر تحت زرار اللزق، مش رسالة بتختفي.
    if (txt.trim().isEmpty) {
      setState(() => _clipErr = t('sms_clip_empty'));
      return;
    }
    if (_clipErr != null) setState(() => _clipErr = null);
    final d = ref.read(appProvider);
    var r = SmsRoute.parseText(txt, d);
    if (!r.ok && txt.contains('\n')) {
      final txs = <BankSms>[];
      final bills = <BillSms>[];
      for (final line in txt.split('\n')) {
        if (line.trim().isEmpty) continue;
        final x = SmsRoute.parseText(line, d, strict: true);
        if (x.tx != null) txs.add(x.tx!);
        if (x.bill != null) bills.add(x.bill!);
      }
      if (txs.isNotEmpty || bills.isNotEmpty) {
        _commit(txs, bills);
        return;
      }
    }
    String? dir;
    if (!r.ok && r.why == 'direction') {
      dir = await _askDir();
      if (dir == null || !mounted) return;
      r = SmsRoute.parseText(txt, d,
          forceKey: r.key.isEmpty ? null : r.key, forceType: r.type, forceDir: dir);
    }
    if (!r.ok) {
      // (417) فشل القراءة: تنبيه واحد، والزرار اللي جرب تاني هو نفسه.
      final msg = t(r.why == 'amount' ? 'sms_bad_amount' : 'sms_bad');
      showFailureAlert(context,
          title: msg, message: msg, actionLabel: t('ok'), onAction: () {});
      return;
    }
    if (r.tx != null && r.tx!.guess && r.key == 'other') {
      final c = await _askSource(d);
      if (!mounted) return;
      if (c != null) {
        final r2 = SmsRoute.parseText(txt, d,
            forceKey: SmsRoute.keyFor(c.name), forceType: c.type, forceDir: dir);
        if (r2.ok) r = r2;
      }
    }
    _commit([if (r.tx != null) r.tx!], [if (r.bill != null) r.bill!]);
  }

  void _commit(List<BankSms> txs, List<BillSms> bills) {
    final n = ref.read(appProvider.notifier);
    // (415) مفيش رسالة تأكيد: القايمة بتتغيّر قدامه على طول.
    if (bills.isNotEmpty) n.smsAddBills(bills);
    if (txs.isNotEmpty) n.smsAdd(txs);
  }

  Future<String?> _askDir() {
    final t = AppScope.of(context).tr.t;
    final c = Completer<String?>();
    showAppSheet(
      context,
      _PickSheet(
        title: t('sms_pick_dir_title'),
        sub: t('sms_pick_dir_sub'),
        rows: [
          (CupertinoIcons.arrow_down_left, Sem.inc, t('sms_in'), 'in'),
          (CupertinoIcons.arrow_up_right, Sem.exp, t('sms_out'), 'out'),
        ],
        onPick: (v) {
          if (!c.isCompleted) c.complete(v);
        },
      ),
      compact: true,
    );
    return c.future;
  }

  Future<SmsSource?> _askSource(AppData d) {
    final t = AppScope.of(context).tr.t;
    final c = Completer<SmsSource?>();
    final list = SmsRoute.choices(d);
    showAppSheet(
      context,
      _PickSheet(
        title: t('sms_pick_title'),
        sub: t('sms_pick_sub'),
        rows: [
          for (var i = 0; i < list.length; i++)
            (
              list[i].type == 'wallet' ? CupertinoIcons.money_dollar_circle : CupertinoIcons.creditcard,
              Sys.blueLight,
              list[i].name,
              '$i'
            ),
        ],
        onPick: (v) {
          if (!c.isCompleted) c.complete(list[int.parse(v)]);
        },
      ),
      compact: true,
    );
    return c.future;
  }

  Future<void> _check() async {
    setState(() => _busy = true);
    try {
      await SmsAuto.sync(
          ref.read(appProvider), ref.read(appProvider.notifier),
          force: true);
      if (!mounted) return;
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
    if (mounted) {
      // (417) الإذن مرفوض: تنبيه بزر بيفتح إعدادات النظام.
      showFailureAlert(context,
          title: t('sms_perm_no'),
          message: t('sms_perm_no'),
          actionLabel: t('open_settings'),
          cancelLabel: t('cancel'),
          onAction: () => openAppSettings());
    }
  }

  Widget _btn(AppScope a, String label, VoidCallback? f, {bool primary = false}) => Padding(
        padding: const EdgeInsets.only(bottom: Sp.x10),
        child: PressDim(
          onTap: _busy ? null : f,
          child: Opacity(
            opacity: _busy ? 0.5 : 1,
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: primary ? a.acc[0] : a.pal.inp,
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: Fs.bodyL,
                      color: primary ? Colors.white : a.pal.text)),
            ),
          ),
        ),
      );

  /// (562) باب واحد للإجراءات: «+» في شريط العنوان بيفتح شيت آبل.
  Widget _addAction(AppScope a, List<SmsPending> pend) => Semantics(
        button: true,
        label: a.tr.t('sms_actions'),
        // القارئ يقرا اسم الزرار مرة واحدة، مش الأيقونة مع الاسم.
        excludeSemantics: true,
        onTap: _busy ? null : () => _openActions(a, pend),
        child: PressHighlight(
          onTap: _busy ? null : () => _openActions(a, pend),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(CupertinoIcons.add, size: 22, color: a.acc[0]),
          ),
        ),
      );

  Future<void> _openActions(AppScope a, List<SmsPending> pend) async {
    await showAppSheet<void>(
      context,
      _SmsActions(
        onPaste: _paste,
        onCheck: _bridge ? _check : null,
        onClear:
            pend.isEmpty ? null : () => ref.read(appProvider.notifier).smsClear(),
      ),
      compact: true,
      fitContent: true,
    );
  }

  Widget _card(AppScope a, BankSms b, String cur) {
    final t = a.tr.t;
    final p = a.pal;
    final col = b.isIn ? incText(p) : expText(p);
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
                color: col.withValues(alpha: .15), borderRadius: BorderRadius.circular(Rd.s)),
            child: Icon(
                b.kind == 'atm'
                    ? CupertinoIcons.creditcard
                    : (b.isIn ? CupertinoIcons.arrow_down_left : CupertinoIcons.arrow_up_right),
                size: 20,
                color: col),
          ),
          const SizedBox(width: Sp.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(head,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                const SizedBox(height: Sp.x3),
                Text(sub, style: TextStyle(fontSize: Fs.small, color: p.mut)),
                if (b.guess)
                  Padding(
                    padding: const EdgeInsets.only(top: Sp.x3),
                    child: Text(t('sms_look'),
                        style: const TextStyle(
                            fontSize: Fs.p11_5,
                            fontWeight: FontWeight.w700,
                            color: Sys.warningLight)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: Sp.x8),
          Text('${b.isIn ? '+' : '-'}${fmtNum(b.total)} ${_curOf(b, cur)}',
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
                color: Sem.loan.withValues(alpha: .15), borderRadius: BorderRadius.circular(Rd.s)),
            child: const Icon(CupertinoIcons.doc_text, size: 20, color: Sem.loan),
          ),
          const SizedBox(width: Sp.x12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${b.title} · ${b.line}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                const SizedBox(height: Sp.x3),
                Text('${t('sms_bill_due')} ${smsStamp(b.due)}',
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
              ],
            ),
          ),
          const SizedBox(width: Sp.x8),
          Text(amtText(b.amount, cur),
              style: TextStyle(fontWeight: FontWeight.w800, color: expText(p))),
        ],
      ),
    );
  }

  /// (489) صف محفظة واحد: ٤٤، اسم المحفظة والبنك المربوط جنبها، والسهم
  /// بيفتح ليستة البنوك. الاختيار واحد لكل محفظة (مش مفتاح لكل بنك)، ومفيش
  /// خيار «مش متابعة» في الشاشة — المحفظة اللي مش مربوطة بتقول «من غير بنك».
  Widget _walletRow(BuildContext context, AppScope a, AppData d, Wallet w) {
    final t = a.tr.t;
    final p = a.pal;
    final src = SmsInbox.sourceOf(d, w.id);
    final bank = src == null ? null : _sourceName(d, src);
    return PressHighlight(
      onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => SmsBanksScreen(walletId: w.id))),
      child: ConstrainedBox(
        key: ValueKey('smsWallet-${w.id}'),
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: Sp.x14, end: Sp.x10),
          child: Row(children: [
            Icon(walletGlyph(w.ico), size: Fs.p18, color: p.text),
            const SizedBox(width: Sp.x8),
            Expanded(
              child: Text(walletLabel(w.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
            ),
            const SizedBox(width: Sp.x8),
            Text(bank ?? t('sms_no_bank'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
            const SizedBox(width: 6),
            chev(context, size: 13),
          ]),
        ),
      ),
    );
  }

  /// اسم المصدر من مفتاحه (ALEXBANK / VF-Cash).
  String? _sourceName(AppData d, String key) {
    for (final c in SmsRoute.choices(d)) {
      if (SmsRoute.keyFor(c.name) == key) return c.name;
    }
    return key.isEmpty ? null : key;
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final pend = SmsInbox.pending(d);
    final srcs = SmsInbox.sources(d);
    final unread = SmsUnread.all(d);
    final on = SmsInbox.isOn(d);
    final cur = d.settings.cur;
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: CustomScrollView(
          slivers: [
            IosNavBar(title: t('sms_title'), actions: [_addAction(a, pend)]),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x30),
              sliver: SliverList.list(children: [
            IosCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('sms_sub'),
                      style: TextStyle(fontSize: Fs.p12_5, color: p.mut, height: 1.7)),
                  const SizedBox(height: Sp.x6),
                  Text(t('sms_local'),
                      style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.6)),
                ],
              ),
            ),
            IosGroup(rows: [
              IosRow(
                icon: CupertinoIcons.person_2_fill,
                color: a.acc[0],
                label: t('sms_src_title'),
                value: d2a(srcs.length),
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const SmsSendersScreen())),
              ),
              // (288) رسائل من مصدر متابع مقدرناش نقراها: مش بتختفي، بتتعد هنا.
              if (unread.isNotEmpty)
                IosRow(
                  icon: CupertinoIcons.question_diamond,
                  color: Sys.warningLight,
                  label: t('sms_unread_row'),
                  value: d2a(unread.length),
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const SmsUnreadScreen())),
                ),
            ]),
            IosGroup(rows: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x10),
                child: Row(
                  children: [
                    Container(
                      width: Sp.x30,
                      height: Sp.x30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: Sys.incomeLight,
                          borderRadius: BorderRadius.circular(Rd.xs)),
                      child: const Icon(CupertinoIcons.chat_bubble_text_fill,
                          size: 17, color: Colors.white),
                    ),
                    const SizedBox(width: Sp.x12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('sms_on'),
                              style: TextStyle(
                                  fontSize: Fs.title,
                                  fontWeight: FontWeight.w500,
                                  color: p.text)),
                          const SizedBox(height: Sp.x2),
                          Text(t('sms_on_sub'),
                              style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.5)),
                        ],
                      ),
                    ),
                    const SizedBox(width: Sp.x8),
                    IosSwitch(
                        value: on,
                        onChanged: (v) =>
                            ref.read(appProvider.notifier).setSmsOn(v)),
                  ],
                ),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x4, Sp.x4, Sp.x2),
              child: Text(t('sms_wallets'),
                  style: TextStyle(fontWeight: FontWeight.w700, color: p.mut)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x8),
              child: Text(t('sms_wallets_sub'),
                  style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.5)),
            ),
            if (d.wallets.isEmpty)
              // (302) رسالة عن المحافظ مش عن الرسائل: قبل كده كان نفس نص
              // «مفيش رسائل في الانتظار» بيتكرر تحت القسمين.
              IosCard(
                child: Text(t('sms_wallets_none'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: Fs.sub, color: p.mut)),
              )
            else
              IosGroup(rows: [
                for (final w in d.wallets) _walletRow(context, a, d, w)
              ]),
            // (508) عنوان «في الانتظار» بقى IosGroupHeader زي كل عنوان مجموعة
            // في التطبيق. العنوان اللي فوق «المصادر» اتشال بقرار مينا: الصف
            // نفسه اسمه «المصادر»، فمش محتاج عنوان يقول نفس الكلمة.
            IosGroupHeader(
                title: '${t('sms_pending')} · ${d2a(pend.length)}', tight: true),
            if (pend.isEmpty)
              // (276) مفيش رسائل مستنية: أيقونة + سطرين بدل سطر صغير
              IosCard(
                child: EmptyState(
                  a: a,
                  icon: CupertinoIcons.tray,
                  title: t('sms_none'),
                  sub: t('sms_none_sub'),
                ),
              )
              ]),
            ),
            // (307) الرسائل المعلّقة بقت builder: بتتبني بس اللي على الشاشة
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
              sliver: SliverList.builder(
                itemCount: pend.length,
                itemBuilder: (c, i) {
                  final it = pend[i];
                  return it.kind == 'bill'
                      ? _billCard(a, it, cur)
                      : _card(a, it.tx!, cur);
                },
              ),
            ),
            SliverPadding(
              // (369) الحافة السفلية هنا بدل SafeArea — القايمة بتمتد لآخر
              // الشاشة وآخر زرار بيقدر يطلع فوق مؤشر الهوم.
              padding: EdgeInsets.fromLTRB(
                  Sp.x14, 0, Sp.x14, Sp.x30 + MediaQuery.paddingOf(context).bottom),
              sliver: SliverList.list(children: [
            const SizedBox(height: Sp.x6),
            if (!_bridge && _native)
              Padding(
                padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x8),
                child: Text(t('sms_perm_sub'),
                    style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.5)),
              ),
            if (!_bridge && _native) _btn(a, t('sms_perm_btn'), _askPerm),
            if (_clipErr != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x10),
                child: Text(_clipErr!,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
              ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// عملة المبلغ للعرض: عملة الرسالة لو مختلفة عن عملة التطبيق (من غير تحويل).
String _curOf(BankSms b, String appCur) =>
    SmsRoute.sameCur(b.currency, appCur) ? appCur : b.currency!;

/// شيت اختيار قصير (مصدر الرسالة أو اتجاهها).
class _PickSheet extends StatelessWidget {
  final String title, sub;
  final List<(IconData, Color, String, String)> rows;
  final ValueChanged<String> onPick;
  const _PickSheet({required this.title, required this.sub, required this.rows, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).pal;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(title,
              style: TextStyle(fontSize: Fs.p18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: Sp.x4),
        Center(child: Text(sub, style: TextStyle(fontSize: Fs.p12_5, color: p.mut))),
        const SizedBox(height: Sp.x12),
        Flexible(
          child: SingleChildScrollView(
            child: IosGroup(
              rows: [
                for (final r in rows)
                  IosRow(
                    icon: r.$1,
                    color: r.$2,
                    label: r.$3,
                    onTap: () {
                      Navigator.of(context).pop();
                      onPick(r.$4);
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// (489) ليستة البنوك لمحفظة واحدة: اختيار واحد بس، ✓ على المختار، والرجوع
/// بيحفظ (الاختيار بيتحفظ على طول، فمفيش زرار حفظ). آخر صف بيضيف بنك مش في
/// القائمة من نفس شاشة إضافة المحفظة والنوع «بنك» مقدّم.
class SmsBanksScreen extends ConsumerWidget {
  final String walletId;
  const SmsBanksScreen({super.key, required this.walletId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    Wallet? w;
    for (final x in d.wallets) {
      if (x.id == walletId) w = x;
    }
    final src = SmsInbox.sourceOf(d, walletId);
    final bal = src == null ? null : SmsInbox.bankBalance(d, walletId);
    final note = src == null ? null : SmsInbox.noteOf(d, walletId);
    final diff = note == null ? null : note['diff'];
    final banks = [for (final c in SmsRoute.choices(d)) if (c.type != 'bills') c];
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: w == null ? t('sms_wallets') : walletLabel(w.name),
          children: [
            if (src != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        bal == null
                            ? t('sms_no_bal')
                            : '${t('sms_bank_bal')} ${fmtNum(bal)} $cur',
                        style: TextStyle(fontSize: Fs.small, color: p.mut)),
                    if (diff is num)
                      Text('${t('sms_diff')} ${fmtNum(diff.abs())} $cur',
                          style: TextStyle(fontSize: Fs.small, color: Sem.exp)),
                  ],
                ),
              ),
            IosGroup(rows: [
              // (527) باب مراجعة الرسايل القديمة — مرة واحدة، بموافقة.
              PressHighlight(
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const SmsReviewScreen())),
                child: ConstrainedBox(
                  key: const ValueKey('smsReviewOpen'),
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Padding(
                    padding:
                        const EdgeInsetsDirectional.only(start: Sp.x14, end: Sp.x12),
                    child: Row(children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: a.acc[0].withValues(alpha: .15),
                          borderRadius: BorderRadius.circular(Rd.s),
                        ),
                        child: Icon(CupertinoIcons.time, size: 18, color: a.acc[0]),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(t('sms_review_open'),
                            style: TextStyle(
                                fontWeight: FontWeight.w600, color: p.text)),
                      ),
                      Icon(CupertinoIcons.chevron_left, size: 14, color: p.mut),
                    ]),
                  ),
                ),
              ),
              for (final b in banks)
                _bankRow(context, a, p, b,
                    src == SmsRoute.keyFor(b.name), () {
                  ref
                      .read(appProvider.notifier)
                      .setWalletSource(walletId, SmsRoute.keyFor(b.name));
                }),
              _newBankRow(context, a, p, ref),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _bankRow(BuildContext context, AppScope a, Pal p, SmsSource b, bool on,
      VoidCallback onTap) {
    return PressHighlight(
      onTap: onTap,
      child: ConstrainedBox(
        key: ValueKey('smsBank-${b.name}'),
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: Sp.x14, end: Sp.x12),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: a.acc[0].withValues(alpha: .15),
                borderRadius: BorderRadius.circular(Rd.s),
              ),
              child: Icon(
                  b.type == 'wallet'
                      ? CupertinoIcons.creditcard
                      : CupertinoIcons.building_2_fill,
                  size: 18,
                  color: a.acc[0]),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(b.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
            ),
            if (on)
              Icon(CupertinoIcons.checkmark, size: 18, color: a.acc[0]),
          ]),
        ),
      ),
    );
  }

  Widget _newBankRow(BuildContext context, AppScope a, Pal p, WidgetRef ref) {
    final t = a.tr.t;
    return PressHighlight(
      onTap: () => _addBank(context, ref),
      child: ConstrainedBox(
        key: const ValueKey('smsBankNew'),
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: Sp.x14, end: Sp.x10),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.inp,
                borderRadius: BorderRadius.circular(Rd.s),
              ),
              child: Icon(CupertinoIcons.plus, size: 18, color: p.mut),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(t('sms_bank_new'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w600, color: p.text)),
            ),
            const SizedBox(width: 6),
            chev(context, size: 13),
          ]),
        ),
      ),
    );
  }

  /// (489) «بنك مش في القائمة»: نفس شيت إضافة المحفظة والنوع «بنك» مقدّم.
  /// بعد الحفظ البنك بيتسجل مصدر، وبيتحدد للمحفظة، فبيرجع في القايمة معلّم ✓.
  Future<void> _addBank(BuildContext context, WidgetRef ref) async {
    final before = {for (final x in ref.read(appProvider).wallets) x.id};
    await openAccountSheet(context, kind: 'bank');
    if (!context.mounted) return;
    final d = ref.read(appProvider);
    final fresh = [for (final x in d.wallets) if (!before.contains(x.id)) x];
    if (fresh.isEmpty) return;
    final name = fresh.first.name.trim();
    if (name.isEmpty) return;
    final n = ref.read(appProvider.notifier);
    final exists = SmsInbox.sources(d)
        .any((s) => s.name.toLowerCase() == name.toLowerCase());
    if (!exists) n.addSmsSource(SmsSource(name, 'bank'));
    n.setWalletSource(walletId, SmsRoute.keyFor(name));
  }
}

/// (562) شيت إجراءات آبل: مجموعة واحدة، كل الصفوف بنفس الشكل والوزن، واللون
/// في نص الإجراء الأساسي بس. «إلغاء» في مجموعة لوحدها تحته.
class _SmsActions extends StatelessWidget {
  final VoidCallback onPaste;
  final VoidCallback? onCheck;
  final VoidCallback? onClear;
  const _SmsActions({required this.onPaste, this.onCheck, this.onClear});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;

    Widget row(String label, VoidCallback? f,
        {bool accent = false, bool bold = false}) {
      // كل صف بيقفل الشيت الأول وبعدين بينفّذ، زي شيتات iOS.
      final act = f == null
          ? null
          : () {
              Navigator.of(context).pop();
              f();
            };
      return Semantics(
        button: true,
        enabled: act != null,
        label: label,
        excludeSemantics: true,
        onTap: act,
        child: PressHighlight(
          onTap: act,
          child: SizedBox(
            height: 50,
            child: Center(
              child: Text(label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                      fontSize: Fs.bodyL,
                      color: act == null
                          ? p.mut
                          : (accent ? a.acc[0] : p.text))),
            ),
          ),
        ),
      );
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      scopesRoute: true,
      namesRoute: true,
      label: t('sms_actions'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Sp.x8, 0, Sp.x8, Sp.x8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IosGroup(dividerIndent: 0, marginBottom: Sp.x8, rows: [
              row(t('sms_paste'), onPaste, accent: true),
              if (onCheck != null) row(t('sms_check'), onCheck),
              if (onClear != null) row(t('sms_clear'), onClear),
            ]),
            IosGroup(dividerIndent: 0, marginBottom: 0, rows: [
              row(t('cancel'), () {}, bold: true),
            ]),
          ],
        ),
      ),
    );
  }
}
