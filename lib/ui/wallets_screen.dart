import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/finance.dart';
import '../core/models/cats.dart';
import '../core/i18n/names.dart';
import '../core/i18n/fill.dart';
import '../core/models/models.dart';
import '../core/sms/sms_inbox.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart' show kSepLine, expText;
import '../core/theme/tokens.dart';
import '../core/theme/display_prefs.dart';
import '../core/util/format.dart';
import 'cat_picker.dart';
import 'field_dec.dart';
import 'ios_select.dart';
import 'ios_list.dart';
import 'wealth_screen.dart';
import 'home_screen.dart' show coverFor;
import 'home_skin.dart' show disclosureIcon;
import 'stack_menu.dart';
import 'flight.dart';
import 'tick_num.dart';
import 'wheel_pickers.dart';
import 'wallet_accounts.dart';
import 'kit.dart';
import 'widgets.dart';
import 'ios_feedback.dart';


/// (302) الزرار بيقبل `null` عشان يتقفل لما العملية مستحيلة (محفظة واحدة).
Widget _primaryBtn(AppScope a, String label, VoidCallback? f) => PressDim(
      onTap: f,
      child: Container(
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: f == null ? a.pal.inp : a.acc[0],
          borderRadius: BorderRadius.circular(Rd.l),
        ),
        child: Text(label,
            style: TextStyle(
                color: f == null ? a.pal.mut : Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: Fs.bodyL)),
      ),
    );

/// الحسابات والمحافظ على طريقة Apple Wallet: كروت فوق بعض، اللي قدام
/// بيتفتح بكبر وتفاصيله بتبان، ودوسة تانية تفتح التعديل. والقايمة تحت.
class WalletsScreen extends ConsumerStatefulWidget {
  const WalletsScreen({super.key});

  @override
  ConsumerState<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends ConsumerState<WalletsScreen> {
  int _sel = 0;

  /// (258) مقاسات كروت المحافظ — عملة التحويل بتطير من كارت للتاني.
  final Map<String, GlobalKey> _cardKeys = {};

  Future<void> _newWallet() => openAccountSheet(context);

  Future<void> _editWallet(Wallet w, num bal) =>
      openAccountSheet(context, edit: w, bal: bal);

  Future<void> _transfer() async {
    final ws = ref.read(appProvider).wallets;
    // (417) صف التحويل نفسه بيتعطّل ومعاه سطر "محتاج محفظتين" تحت الأزرار.
    if (ws.length < 2) return;
    _TransferDone? done;
    await showAppSheet(
        context, _TransferSheet(wallets: ws, onDone: (r) => done = r));
    if (!mounted || done == null) return;
    _flyCoin(done!);
  }

  /// (258) عملة بتطلع من كارت المحفظة اللي اتحوّل منها وتنزل في الكارت التاني،
  /// والرصيدين بيعّدوا لوحدهم (TickNum).
  void _flyCoin(_TransferDone res) {
    final fr =
        _cardKeys[res.from]?.currentContext?.findRenderObject() as RenderBox?;
    final tr =
        _cardKeys[res.to]?.currentContext?.findRenderObject() as RenderBox?;
    if (fr == null || tr == null || !fr.hasSize || !tr.hasSize) return;
    final f = fr.localToGlobal(Offset.zero) & fr.size;
    final g = tr.localToGlobal(Offset.zero) & tr.size;
    Rect at(Rect r) => Rect.fromCenter(
        center: Offset(r.center.dx, r.top + 36), width: Sp.x30, height: Sp.x30);
    flyItem(
      context,
      from: at(f),
      to: at(g),
      arc: 46,
      duration: Mot.big,
      child: Container(
        width: Sp.x30,
        height: Sp.x30,
        decoration: BoxDecoration(
          color: const Color(0xFFFFCC4D),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFD6A028), width: 1.4),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: .18),
                blurRadius: 8,
                offset: const Offset(0, 3)),
          ],
        ),
      ),
    );
  }

  /// كروت متراكبة: اللي مختار قدام بالكامل، وتحته لحد 3 شرايط من اللي بعده
  /// (كل كروت الحسابات بتتفرد بالسحب يمين وشمال، فالعدد مش بيكبّر الستاك).
  /// (561) سطر هادي تحت الكارت المفتوح، بيتغيّر مع الكارت في الستاك.
  Widget _bankLine(
      AppScope a, AppData d, Map<String, num> bal, String cur) {
    final p = a.pal;
    if (d.wallets.isEmpty) return const SizedBox.shrink();
    final w = d.wallets[_sel >= d.wallets.length ? 0 : _sel];
    final line = SmsInbox.lineOf(d, w.id, bal[w.id] ?? 0);
    if (line == null) return const SizedBox.shrink();
    final t = a.tr.t;
    final bank = fmtNum(line.bank.round());
    final diff = line.diff.abs() < .5
        ? ''
        : line.diff > 0
            ? '\u200E+${fmtNum(line.diff.round())}'
            : '\u200E-${fmtNum(line.diff.abs().round())}';
    final text = diff.isEmpty
        ? fill(t('bank_line_same'), {'b': bank, 'c': cur})
        : fill(t('bank_line_diff'), {'b': bank, 'c': cur, 'd': diff});
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: Sp.x8, start: Sp.x4),
      child: Text(text, style: TextStyle(fontSize: Fs.small, color: p.mut)),
    );
  }

  Widget _stack(List<Wallet> ws, Map<String, num> bal, String cur) {
    // (391) الكارت بيكبر مع حجم النص بدل ما يقصّه: على ٢٠٠٪ كان بيطلع
    // ٥٧px برّه الكارت في كل تكبير شاشة. ١٧٢ + ٨٠ عند ٢٠٠٪.
    final sc = MediaQuery.textScalerOf(context).scale(1.0);
    final cardH = 172.0 + (sc - 1.0).clamp(0.0, 1.5) * 80.0;
    const step = 34.0;
    final n = ws.length;
    final sel = _sel >= n ? 0 : _sel;
    final strips = n - 1 < 3 ? n - 1 : 3;
    // الأبعد أولاً (تحت)، واللي قدام آخر واحد
    final order = [for (var k = strips; k >= 1; k--) (sel + k) % n, sel];
    // (531ay) ٢٨٠ زي ما هي، بس على سبرينج آبل بدل easeOutCubic.
    final dur = noAnim ? Duration.zero : kStackMotion;
    void go(int to) => setState(() => _sel = (to % n + n) % n);
    return SizedBox(
      height: cardH + step * strips + 10,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final i in order)
            AnimatedPositioned(
              key: ValueKey(ws[i].id),
              duration: dur,
              curve: kAppleSpring(dur),
              top: i == sel ? 0 : step * ((i - sel + n) % n),
              left: 0,
              right: 0,
              height: cardH,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (i == sel) {
                    _editWallet(ws[i], bal[ws[i].id] ?? 0);
                  } else {
                    go(i);
                  }
                },
                onHorizontalDragEnd: i == sel && n > 1
                    ? (e) {
                        final v = e.primaryVelocity ?? 0;
                        if (v < -250) {
                          go(sel + 1);
                        } else if (v > 250) {
                          go(sel - 1);
                        }
                      }
                    : null,
                child: KeyedSubtree(
                  key: _cardKeys.putIfAbsent(ws[i].id, () => GlobalKey()),
                  child: i == sel
                      ? AccountFace(
                          w: ws[i],
                          bal: bal[ws[i].id] ?? 0,
                          cur: cur,
                          idx: i,
                          expanded: true,
                        )
                      : _StripFace(
                          w: ws[i], bal: bal[ws[i].id] ?? 0, cur: cur, idx: i),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// (356) العدّاد البصري: نقط بس. نص «كارت 3 من 20 - اسحب…» كان سطر تعليمات
  /// تحت الكروت واتشال مع اختيار التصميم (أ). فوق 7 محافظ النقط بتتقلّص لـ7
  /// زي الأول، والسحب بيفضل بيلف على الكل.
  /// (491) سطر «غطّي العجز» للكارت المفتوح تحت الصفر — بيختفي لو مفيش
  /// محفظة واحدة تكفي، وبيقول كده بدل ما يسيب فراغ.
  Widget _coverAction(BuildContext c, List<Wallet> ws, Map<String, num> bal,
      String cur) {
    if (ws.isEmpty) return const SizedBox.shrink();
    final a = AppScope.of(c);
    final t = a.tr.t;
    final p = a.pal;
    final sel = _sel >= ws.length ? 0 : _sel;
    final w = ws[sel];
    final deficit = -(bal[w.id] ?? 0);
    if (deficit <= 0) return const SizedBox.shrink();
    final cover = coverFor(ws, bal, w);
    final label = cover == null
        ? t('neg_no_cover')
        : t('neg_cover')
            .replaceFirst('{a}', amtText(deficit, w.cur.isEmpty ? cur : w.cur))
            .replaceFirst('{w}', walletLabel(cover.name));
    return Padding(
      padding: const EdgeInsets.only(top: Sp.x12),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: cover == null
            ? null
            : () => showTransferSheet(c, ws,
                from: cover.id, to: w.id, amt: deficit),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: Sp.x16, vertical: Sp.x12),
          decoration: BoxDecoration(
            color: expText(p).withValues(alpha: .10),
            borderRadius: BorderRadius.circular(Rd.l),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: Fs.sub,
                        fontWeight: FontWeight.w600,
                        color: expText(p))),
              ),
              if (cover != null)
                Icon(disclosureIcon(c), size: 13, color: expText(p)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dots(int n, AppScope a) {
    final sel = _sel >= n ? 0 : _sel;
    final dots = n < 7 ? n : 7;
    final on = n <= 7 ? sel : ((sel * (dots - 1)) / (n - 1)).round();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < dots; i++)
          Container(
            width: Sp.x6,
            height: Sp.x6,
            margin: const EdgeInsets.symmetric(horizontal: Sp.x3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i == on ? a.pal.text : a.pal.mut.withValues(alpha: .4),
            ),
          ),
      ],
    );
  }

  /// (356) التصميم (أ): تلات صفوف إجراءات مكتوبة تحت الكروت بدل الزرار الأزرق
  /// بعرض الشاشة، وبدل عنوان «محافظك» + قايمة بتكرر نفس المحافظ.
  Widget _actions(AppScope a, bool canTransfer) {
    final t = a.tr.t;
    final p = a.pal;
    Widget row(IconData icon, String label, VoidCallback? onTap) =>
        PressDim(
          onTap: onTap,
          child: SizedBox(
            height: 50,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: onTap == null ? p.mut : a.acc[0]),
                  const SizedBox(width: Sp.x12),
                  Expanded(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: Fs.body,
                            color: onTap == null ? p.mut : p.text)),
                  ),
                  if (onTap != null) chev(context, size: 13),
                ],
              ),
            ),
          ),
        );
    return Container(
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(Rd.l),
      ),
      child: Column(
        children: [
          row(CupertinoIcons.plus, t('wal_add'), _newWallet),
          // (302) التحويل محتاج محفظتين — الصف بيفضل مكانه ويتقفل.
          row(CupertinoIcons.arrow_left_right, t('wal_transfer'),
              canTransfer ? _transfer : null),
          row(CupertinoIcons.money_dollar_circle, t('fx_title'),
              () => showAppSheet(context, const FxSheet())),
          // (529l) مدخل شاشة الثروة من نفس مكان إجراءات المحافظ.
          row(CupertinoIcons.chart_pie, t('wealth_open'),
              () => openWealth(context)),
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
    final cur = d.settings.cur;
    final bal = {for (final w in d.wallets) w.id: walletBalance(w, d.tx)};
    // (271) الإجمالي بالعملة الأساسية: كل محفظة بعملتها وبسعرها
    num convOf(Wallet w) {
      final b = bal[w.id] ?? 0;
      if (w.cur.isEmpty) return b;
      final r = rateOf(d, w.cur);
      return r > 0 ? b * r : 0;
    }

    // (505) الإجمالي = فلوس تقدر تصرفها. القرض والالتزام «مستحق عليّا»
    // موجب، فلو دخلوا هنا كانوا زوّدوا المتاح بدل ما يقللوه.
    final total = d.wallets.fold<num>(0, (x, w) => x + (w.isOwed ? 0 : convOf(w)));
    final owed = d.wallets.fold<num>(0, (x, w) => x + (w.isOwed ? convOf(w) : 0));
    final foreign = foreignBalances(d);
    // (529k) عملة أجنبية من غير سعر: بتتساب برة الإجمالي (مش ١:١)، والشاشة
    // بتقول كده بدل ما الرقم يبقى ناقص من غير تفسير.
    final noRate = <String>{
      for (final w in d.wallets)
        if (w.cur.isNotEmpty && rateOf(d, w.cur) <= 0) w.cur
    }.toList();
    final two = d.wallets.length > 1;

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            // (310) P2-01: حشو الصفحة 14 زي باقي الشاشات
            padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x8, Sp.x14, Sp.x30),
            children: [
              Row(
                children: [
                  // (377) CupertinoButton كان بيعمل عقدة ٣٦٥×٤٤ من غير اسم
                  // جواها زرار الرجوع المسمّى — عنصر مكرر. IosBackButton هو
                  // نفسه اللي في كل الشاشات: ٤٤×٤٤ واسمه «رجوع».
                  const IosBackButton(),
                ],
              ),
              // (356) التصميم (أ): العنوان الكبير في سطر لوحده، والإجمالي فوق
              // الكروت، والإجراءات في مجموعة تحتها.
              Semantics(
                header: true,
                child: Text(t('wal_title'),
                  style: TextStyle(
                      fontSize: Fs.largeTitle,
                      fontWeight: FontWeight.w800,
                      color: p.text)),
              ),
              const SizedBox(height: Sp.x24),
              Text(t('wal_total'),
                  style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
              const SizedBox(height: 5),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  // (378) الرقم بيلين بدل ما يزقّ العملة برّه الصف: على خط
                  // ١٣٠٪ وزوم ١١٥٪ بمبلغ ١٫٣ مليون الصف كان واقف على صفر
                  // مساحة، وأي رقم أطول كان بيكسر السطر.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(fmtNum(total.round()),
                          style: TextStyle(
                              fontSize: Fs.p36,
                              fontWeight: FontWeight.w800,
                              color: p.text)),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(cur,
                      style: TextStyle(
                          fontSize: Fs.bodyL,
                          fontWeight: FontWeight.w600,
                          color: p.text)),
                ],
              ),
              // (505) القرض والالتزام مش داخلين في «إجمالي المحافظ» (مش
              // فلوس معاك)، فالسطر ده بيقولهم لوحدهم عشان الرقم ما يبقاش
              // ناقص من غير تفسير.
              if (owed > 0)
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 6),
                  child: Text('${t('acc_owed')} ${fmtNum(owed.round())} $cur',
                      style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
                ),
              // (529k) الصافي = اللي معاك ناقص اللي عليك. بيظهر بس لما يبقى
              // فيه مستحق، عشان الشاشة تفضل زي ما هي للي ماعندوش قروض.
              if (owed > 0)
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 3),
                  child: Text('${t('wal_net')} ${fmtNum((total - owed).round())} $cur',
                      style: TextStyle(
                          fontSize: Fs.bodyS,
                          fontWeight: FontWeight.w700,
                          color: p.text)),
                ),
              // (271) أرصدة العملات التانية بعملاتها — مش متجمّعة على الجنيه
              if (noRate.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: Sp.x2),
                  child: Text(
                      t('wal_no_rate').replaceFirst('{c}', noRate.join(' · ')),
                      style: const TextStyle(
                          fontSize: Fs.p12_5, color: Color(0xFFB07A00))),
                ),
              if (foreign.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: Sp.x2),
                  child: Text(
                      foreign.entries
                          .map((e) => '${fmtNum(e.value)} ${e.key}')
                          .join(' · '),
                      style: TextStyle(fontSize: Fs.p12_5, color: p.mut)),
                ),
              const SizedBox(height: Sp.x18),
              if (d.wallets.isEmpty)
                // (276) نفس مكوّن الحالة الفاضية الموحّد
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Sp.x18),
                  // (376) الحالة الفاضية بقت هي نفسها مكان الإضافة: قبل كده
                  // كان النص بيقول «من تحت» و`_actions` مش بتتبني أصلًا وهي
                  // فاضية، فماكانش فيه أي طريقة تعمل محفظة أولى.
                  child: EmptyState(
                    a: a,
                    icon: CupertinoIcons.creditcard,
                    title: t('wal_empty'),
                    sub: t('wal_empty_sub'),
                    btnLabel: t('wal_empty_btn'),
                    onBtn: _newWallet,
                  ),
                )
              else ...[
                _stack(d.wallets, bal, cur),
                // (561) سطر البنك تحت الكارت المفتوح: آخر رصيد من رسالة
                // البنك وفرقه عن رصيد المحفظة. مفيش رسالة رصيد = مفيش سطر.
                _bankLine(a, d, bal, cur),
                if (two) ...[
                  const SizedBox(height: Sp.x12),
                  _dots(d.wallets.length, a),
                ],
                // (491) إجراء تغطية العجز مكانه هنا كمان: الكارت المفتوح
                // لو تحت الصفر، بندوّر على أول محفظة تكفي وبنفتح شيت
                // التحويل بنفس أرقامه. سطر المحفظة على الرئيسية بيدوس
                // على نفس الشيت، والاتنين بيقروا نفس الحساب (coverFor).
                _coverAction(context, d.wallets, bal, cur),
              ],
              if (d.wallets.isNotEmpty) ...[
                const SizedBox(height: Sp.x24),
                _actions(a, two),
                if (!two)
                  Padding(
                    padding: const EdgeInsets.only(top: Sp.x8),
                    child: Text(t('wal_transfer_need2'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: Fs.small, color: p.mut)),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// (258) اللي اتحوّل: من محفظة، لمحفظة، بكام.
class _TransferDone {
  final String from, to;
  final num amt;
  const _TransferDone(this.from, this.to, this.amt);
}

class _TransferSheet extends ConsumerStatefulWidget {
  final List<Wallet> wallets;
  final ValueChanged<_TransferDone>? onDone;
  /// (435) تحويل مُعبّى من برّه: من محفظة تغطي، إلى المحفظة السالبة، بالمبلغ
  /// الناقص بالظبط. القيم دي بتتغيّر بس، والتأكيد لسه على الزرار.
  final String? prefillFrom, prefillTo;
  final num? prefillAmt;
  const _TransferSheet({
    required this.wallets,
    this.onDone,
    this.prefillFrom,
    this.prefillTo,
    this.prefillAmt,
  });

  @override
  ConsumerState<_TransferSheet> createState() => _TransferSheetState();
}

/// (435) نفس الشيت من أي شاشة: المحافظ، أو كارت المحافظ في الرئيسية لما
/// محفظة تبقى سالبة.
Future<void> showTransferSheet(
  BuildContext context,
  List<Wallet> wallets, {
  String? from,
  String? to,
  num? amt,
}) =>
    showAppSheet(
      context,
      _TransferSheet(
        wallets: wallets,
        prefillFrom: from,
        prefillTo: to,
        prefillAmt: amt,
      ),
    );

class _TransferSheetState extends ConsumerState<_TransferSheet> {
  late String _from = widget.prefillFrom ?? widget.wallets[0].id;
  late String _to = widget.prefillTo ??
      widget.wallets.firstWhere((w) => w.id != _from).id;
  DateTime _date = DateTime.now();
  late final _amt = TextEditingController(
      text: widget.prefillAmt == null
          ? ''
          : fmtNum(widget.prefillAmt!.abs()));

  @override
  void dispose() {
    _amt.dispose();
    super.dispose();
  }

  Widget _row(String label, Widget value, {bool last = false}) {
    final p = AppScope.of(context).pal;
    return Column(
      children: [
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
          child: Row(
            children: [
              Text(label, style: TextStyle(fontSize: Fs.body, color: p.mut)),
              const SizedBox(width: Sp.x10),
              // (435) القيمة بتقصر بدل ما تفيض على شاشة ضيقة.
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: value,
                ),
              ),
            ],
          ),
        ),
        // (435) الفاصل من حرف النص لآخر الكارت، زي باقي التطبيق.
        if (!last) Divider(height: .6, thickness: .6, indent: 56, color: kSepLine),
      ],
    );
  }

  Widget _pick(String label, String v, ValueChanged<String> f) {
    final a = AppScope.of(context);
    final p = a.pal;
    final name = walletLabel(widget.wallets.firstWhere((w) => w.id == v).name);
    return _row(
      label,
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          final r = await showIosSelect<String>(
            context,
            title: label,
            current: v,
            items: [
              for (final w in widget.wallets)
                IosSelectItem(w.id, walletLabel(w.name)),
            ],
          );
          if (r != null) f(r.$1);
        },
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
              child: Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: Fs.body,
                      fontWeight: FontWeight.w600,
                      color: p.text))),
          const SizedBox(width: 4),
          Icon(CupertinoIcons.chevron_down, size: 13, color: p.mut),
        ]),
      ),
    );
  }

  /// (435) التحويل محتاج مبلغ أكبر من صفر ومحفظتين مختلفتين.
  bool get _canSave {
    final v = parseAmount(_amt.text);
    return v != null && v > 0 && _from != _to;
  }

  void _save() {
    final v = parseAmount(_amt.text);
    if (v == null || v <= 0) return;
    if (_from == _to) return;
    final now = DateTime.now();
    final ds =
        '${_date.year.toString().padLeft(4, '0')}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';
    ref.read(appProvider.notifier).addTx(Tx(
          id: '${now.millisecondsSinceEpoch}',
          type: 'transfer',
          amt: v,
          date: ds,
          t: now.millisecondsSinceEpoch,
          w: _from,
          w2: _to,
        ));
    widget.onDone?.call(_TransferDone(_from, _to, v));
    Navigator.pop(context);
  }

  String _dateLabel(AppScope a) {
    final lang = a.tr.lang;
    return '${wdNames(lang)[_date.weekday - 1]}${a.tr.isAr ? '، ' : ', '}'
        '${d2a(_date.day)} ${monthNames(lang)[_date.month - 1]} ${d2a(_date.year)}';
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final dark = p.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(t('wal_transfer'),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: Fs.title, fontWeight: FontWeight.w800, color: p.text)),
        const SizedBox(height: Sp.x14),
        // (435) كارت واحد مجمّع على الخلفية المجمّعة، زي باقي التطبيق.
        Container(
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1C1C1E) : Colors.white,
            borderRadius: BorderRadius.circular(cardRadiusOf(p)),
          ),
          child: Column(
            children: [
              _pick(t('from'), _from, (v) => setState(() => _from = v)),
              _pick(t('to'), _to, (v) => setState(() => _to = v)),
              // المبلغ: أهم حاجة في الشيت — خانة حقيقية بخط كبير.
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Sp.x14, vertical: Sp.x10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t('amount'),
                            style:
                                TextStyle(fontSize: Fs.small, color: p.mut)),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _amt,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                                // (511) الرقم بيتجمّع وهو بيتكتب.
                                inputFormatters: const [NumberGroupFormatter()],
                                onChanged: (_) => setState(() {}),
                                style: TextStyle(
                                    fontSize: Fs.largeTitle,
                                    fontWeight: FontWeight.w800,
                                    color: p.text,
                                    height: 1.1),
                                decoration: const InputDecoration.collapsed(
                                    hintText: ''),
                              ),
                            ),
                            Text(ref.watch(appProvider).settings.cur,
                                style: TextStyle(
                                    fontSize: Fs.title,
                                    fontWeight: FontWeight.w700,
                                    color: p.mut)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Divider(
                      height: .6, thickness: .6, indent: 56, color: kSepLine),
                ],
              ),
              _row(
                t('date'),
                GestureDetector(
                  onTap: () async {
                    final r = await pickDateWheel(context,
                        initial: _date,
                        first: DateTime(2000),
                        last: DateTime(2100));
                    if (r != null) setState(() => _date = r);
                  },
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Flexible(child: Text(_dateLabel(a),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w600,
                            color: p.text))),
                    const SizedBox(width: 4),
                    Icon(CupertinoIcons.chevron_down, size: 13, color: p.mut),
                  ]),
                ),
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: Sp.x18),
        _primaryBtn(a, t('transfer'), _canSave ? _save : null),
        if (_from == _to)
          Padding(
            padding: const EdgeInsets.only(top: Sp.x8),
            child: Text(t('diff'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: Fs.small, color: a.pal.mut)),
          ),
      ],
    );
  }
}

/// شريط كارت ورا الكارت اللي قدام: الاسم والرصيد في الحتة اللي بتبان
class _StripFace extends StatelessWidget {
  final Wallet w;
  final num bal;
  final String cur;
  final int idx;
  const _StripFace(
      {required this.w, required this.bal, required this.cur, required this.idx});

  @override
  Widget build(BuildContext context) {
    final pal = accFace(w, idx);
    return Container(
      padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, Sp.x8),
      alignment: Alignment.bottomCenter,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Rd.xxl),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: pal,
        ),
      ),
      child: Row(
        children: [
          Icon(walletGlyph(w.ico), size: Fs.bodyS, color: Colors.white),
          const SizedBox(width: Sp.x8),
          Expanded(
            child: Text(accLabel(w),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: Fs.sub)),
          ),
          TickNum(
              // (505) نفس قاعدة الكارت: «مستحق عليّا» بيتعرض بالسالب.
              value: w.isOwed ? -bal : bal,
              cur: cur,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: Fs.sub)),
        ],
      ),
    );
  }
}

/// (271) شيت العملات: عملة لكل حساب + سعر كل عملة أجنبية بالعملة الأساسية.
/// الأسعار بتتحفظ في rest['rates'] كـ {كود: كام جنيه للوحدة}، وبتتقرا وقت
/// تسجيل العملية، فالعمليات القديمة ما بتتغيرش لو السعر اتعدّل بعدين.
class FxSheet extends ConsumerStatefulWidget {
  const FxSheet({super.key});

  @override
  ConsumerState<FxSheet> createState() => _FxSheetState();
}

class _FxSheetState extends ConsumerState<FxSheet> {
  static const _codes = ['', 'USD', 'EUR', 'GBP', 'SAR', 'AED'];
  late Map<String, String> _wcur;
  late Map<String, TextEditingController> _rates;

  @override
  void initState() {
    super.initState();
    final d = ref.read(appProvider);
    _wcur = {for (final w in d.wallets) w.id: w.cur};
    final r = ratesOf(d);
    _rates = {
      for (final c in _codes)
        if (c.isNotEmpty)
          c: TextEditingController(
              text: r[c] == null ? '' : '${r[c] == r[c]!.truncate() ? r[c]!.toInt() : r[c]}')
    };
  }

  String _curLabel(String c, String base) => c.isNotEmpty
      ? c
      : AppScope.of(context).tr.t('fx_base').replaceFirst('{c}', base);

  /// منتقي العملة: نفس قايمة iOS المستخدمة في المحافظ والبنود.
  void _pickCur(Wallet w, String base) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final codes = <String>['', ..._codes.where((c) => c.isNotEmpty)];
    if (!codes.contains(w.cur)) codes.add(w.cur);
    showAppSheet(
      context,
      IosPickerSheet(
        title: t('fx_wallet_cur'),
        searchHint: '',
        resultsHeader: '',
        emptyText: '',
        current: _wcur[w.id] ?? '',
        onPick: (v) {
          Navigator.pop(context);
          setState(() => _wcur[w.id] = v);
        },
        sections: [
          PickerSection('', [
            for (final c in codes)
              PickerItem(
                  id: c,
                  label: c.isEmpty
                      ? t('fx_base').replaceFirst('{c}', base)
                      : c,
                  icon: c.isEmpty ? '💵' : '💱',
                  color: a.acc[0]),
          ]),
        ],
      ),
    );
  }

  /// كونترولر السعر لعملة، بيتعمل أول مرة تظهر (عشان لو الملف فيه عملة
  /// مش من القايمة المقترحة).
  TextEditingController _ctl(String c) {
    final have = _rates[c];
    if (have != null) return have;
    final r = ratesOf(ref.read(appProvider))[c];
    final txt = r == null
        ? ''
        : '${r == r.truncate() ? r.toInt() : r}';
    final made = TextEditingController(text: txt);
    _rates[c] = made;
    return made;
  }

  @override
  void dispose() {
    for (final c in _rates.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final n = ref.read(appProvider.notifier);
    final d = ref.read(appProvider);
    for (final w in d.wallets) {
      final c = _wcur[w.id] ?? '';
      if (c == w.cur) continue;
      n.updateWallet(Wallet(
          id: w.id, name: w.name, ico: w.ico, open: w.open, cur: c, extra: w.extra));
    }
    final out = <String, dynamic>{};
    _rates.forEach((k, c) {
      final v = parseAmount(c.text);
      if (v != null && v > 0) out[k] = v;
    });
    n.setRest('rates', out);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final base = d.settings.cur;
    // بنعرض سعر العملات المستخدمة بس (في محفظة أو مختارة دلوقتي) عشان الشيت
    // يفضل قصير؛ أول ما تختار عملة لمحفظة بيظهر سطر سعرها.
    final used = <String>{
      ...foreignCurs(d),
      ..._wcur.values.where((c) => c.isNotEmpty),
    }.toList()
      ..sort();
    return GlassSheetSurface(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x10, Sp.x18, Sp.x24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 5,
                decoration: BoxDecoration(
                    color: p.mut.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(3)),
              ),
            ),
            const SizedBox(height: Sp.x14),
            Text(t('fx_title'),
                style: TextStyle(
                    fontSize: Fs.titleL, fontWeight: FontWeight.w800, color: p.text)),
            const SizedBox(height: Sp.x6),
            if (d.wallets.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Sp.x12),
                child: Text(t('fx_none'),
                    style: TextStyle(color: p.mut, fontSize: Fs.sub)),
              ),
            for (final w in d.wallets) ...[
              const SizedBox(height: Sp.x10),
              Row(children: [
                Expanded(
                  child: Text(walletLabel(w.name),
                      style: TextStyle(
                          fontSize: Fs.body,
                          fontWeight: FontWeight.w600,
                          color: p.text)),
                ),
                GestureDetector(
                  onTap: () => _pickCur(w, base),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(_curLabel(_wcur[w.id] ?? '', base),
                        style: TextStyle(
                            color: a.acc[0],
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w700)),
                    Icon(CupertinoIcons.chevron_down, size: 18, color: a.acc[0]),
                  ]),
                ),
              ]),
            ],
            const SizedBox(height: Sp.x16),
            if (used.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Sp.x6),
                child: Text(t('fx_none'),
                    style: TextStyle(color: p.mut, fontSize: Fs.sub)),
              ),
            for (final c in used) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Sp.x6),
                child: Row(children: [
                  Expanded(
                    child: Text(t('fx_rate')
                        .replaceFirst('{c}', c)
                        .replaceFirst('{base}', base),
                        style: TextStyle(fontSize: Fs.bodyS, color: p.text)),
                  ),
                  SizedBox(
                    width: 110,
                    child: IosField(
                      controller: _ctl(c),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.end,
                      style: TextStyle(color: p.text, fontSize: Fs.body),
                      decoration: InputDecoration(
                        hintText: base,
                        hintStyle: TextStyle(color: p.mut, fontSize: Fs.sub),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(Rd.s),
                            borderSide: BorderSide.none),
                        filled: true,
                        fillColor: p.text.withValues(alpha: .07),
                      ),
                    ),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: Sp.x14),
            GestureDetector(
              onTap: _save,
              child: Container(
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: a.acc[0], borderRadius: BorderRadius.circular(Rd.l)),
                child: Text(t('save'),
                    style: const TextStyle(
                        fontSize: Fs.body,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
