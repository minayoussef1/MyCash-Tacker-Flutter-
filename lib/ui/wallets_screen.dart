import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/finance.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/tokens.dart';
import '../core/theme/display_prefs.dart';
import '../core/util/format.dart';
import 'cat_picker.dart';
import 'field_dec.dart';
import 'ios_select.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
import 'flight.dart';
import 'tick_num.dart';
import 'wheel_pickers.dart';
import 'wallet_accounts.dart';
import 'widgets.dart';
import 'ios_feedback.dart';

void _toast(BuildContext c, String m) =>
    toast(c, m);

InputDecoration _dec(AppScope a, String label) => fieldDec(a, label);

/// (302) الزرار بيقبل `null` عشان يتقفل لما العملية مستحيلة (محفظة واحدة).
Widget _primaryBtn(AppScope a, String label, VoidCallback? f) => GestureDetector(
      onTap: f,
      child: Container(
        height: 52,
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
    final a = AppScope.of(context);
    final t = a.tr.t;
    final ws = ref.read(appProvider).wallets;
    if (ws.length < 2) {
      _toast(context, t('need2'));
      return;
    }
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
      duration: const Duration(milliseconds: 560),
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
  Widget _stack(List<Wallet> ws, Map<String, num> bal, String cur) {
    const cardH = 172.0;
    const step = 34.0;
    final n = ws.length;
    final sel = _sel >= n ? 0 : _sel;
    final strips = n - 1 < 3 ? n - 1 : 3;
    // الأبعد أولاً (تحت)، واللي قدام آخر واحد
    final order = [for (var k = strips; k >= 1; k--) (sel + k) % n, sel];
    final dur = noAnim ? Duration.zero : const Duration(milliseconds: 280);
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
              curve: Curves.easeOutCubic,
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

  /// نقط + "كارت 3 من 20"
  Widget _pos(int n, AppScope a) {
    final t = a.tr.t;
    final sel = _sel >= n ? 0 : _sel;
    final dots = n < 7 ? n : 7;
    final on = n <= 7 ? sel : ((sel * (dots - 1)) / (n - 1)).round();
    return Column(
      children: [
        Row(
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
        ),
        const SizedBox(height: Sp.x6),
        Text(
            t('wal_pos')
                .replaceFirst('{i}', d2a(sel + 1))
                .replaceFirst('{n}', d2a(n)),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: Fs.small, color: a.pal.mut)),
      ],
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

    final total = d.wallets.fold<num>(0, (x, w) => x + convOf(w));
    final foreign = foreignBalances(d);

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
                  // (322) CupertinoButton بدل IconButton
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 44),
                    onPressed: () => Navigator.of(context).pop(),
                    child: BackChevron(color: AppScope.of(context).acc[0]),
                  ),
                  Expanded(
                    child: Text(t('wal_title'),
                        // (323) ٣٤ زي iOS — الرصيد الكبير تحت لسه على huge
                        style: TextStyle(
                            fontSize: Fs.largeTitle,
                            fontWeight: FontWeight.w800,
                            color: p.text)),
                  ),
                ],
              ),
              const SizedBox(height: Sp.x4),
              Center(
                child: Column(
                  children: [
                    Text(t('wal_total'), style: TextStyle(color: p.mut)),
                    const SizedBox(height: Sp.x2),
                    Text('${fmtNum(total.round())} $cur'.trim(),
                        style: TextStyle(
                            fontSize: Fs.huge,
                            fontWeight: FontWeight.w800,
                            color: p.text)),
                    // (271) أرصدة العملات التانية بعملاتها — مش متجمّعة على الجنيه
                    if (foreign.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: Sp.x2),
                        child: Text(
                            foreign.entries
                                .map((e) => '${fmtNum(e.value)} ${e.key}')
                                .join(' · '),
                            style: TextStyle(fontSize: 12.5, color: p.mut)),
                      ),
                    const SizedBox(height: Sp.x6),
                    GestureDetector(
                      onTap: () => showAppSheet(context, const FxSheet()),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: p.text.withValues(alpha: .07),
                          borderRadius: BorderRadius.circular(Rd.l),
                        ),
                        child: Text(t('fx_title'),
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: a.acc[0])),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Sp.x18),
              if (d.wallets.isEmpty)
                // (276) نفس مكوّن الحالة الفاضية الموحّد
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Sp.x18),
                  child: EmptyState(
                    a: a,
                    icon: CupertinoIcons.creditcard,
                    title: t('wal_empty'),
                    sub: t('wal_empty_sub'),
                  ),
                )
              else ...[
                _stack(d.wallets, bal, cur),
                if (d.wallets.length > 1) ...[
                  const SizedBox(height: Sp.x6),
                  _pos(d.wallets.length, a),
                ],
                if (d.wallets.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: Sp.x8),
                    child: Text(t('wal_stack_hint'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: Fs.small, color: p.mut)),
                  ),
              ],
              // (302) التحويل محتاج محفظتين: صفر محافظ = الزرار مش موجود،
              // محفظة واحدة = الزرار مقفول وتحته سطر بيقول إيه الناقص.
              if (d.wallets.isNotEmpty) ...[
                const SizedBox(height: Sp.x18),
                _primaryBtn(a, t('wal_transfer'),
                    d.wallets.length > 1 ? _transfer : null),
                if (d.wallets.length == 1)
                  Padding(
                    padding: const EdgeInsets.only(top: Sp.x8),
                    child: Text(t('wal_transfer_need2'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: Fs.small, color: p.mut)),
                  ),
              ],
              const SizedBox(height: Sp.x18),
              Text(t('wal_mine'),
                  style: TextStyle(
                      fontSize: Fs.bodyL, fontWeight: FontWeight.w800, color: p.text)),
              const SizedBox(height: Sp.x10),
              GestureDetector(
                onTap: _newWallet,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(bottom: Sp.x10),
                  decoration: BoxDecoration(
                    color: p.inp,
                    borderRadius: BorderRadius.circular(Rd.l),
                    border: Border.all(color: p.line),
                  ),
                  child: Text('➕ ${t('wal_add')}',
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                ),
              ),
              for (final w in d.wallets)
                GestureDetector(
                  onTap: () {
                    final k = d.wallets.indexOf(w);
                    final cur0 = _sel >= d.wallets.length ? 0 : _sel;
                    if (k == cur0) {
                      _editWallet(w, bal[w.id] ?? 0);
                    } else {
                      setState(() => _sel = k);
                    }
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: Sp.x8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
                    decoration: BoxDecoration(
                      color: iosSurfaceOf(p),
                      borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
                      border: Border.all(color: p.line),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                                colors: accFace(w, d.wallets.indexOf(w))),
                            borderRadius: BorderRadius.circular(Rd.s),
                          ),
                          child: Text(w.ico, style: const TextStyle(fontSize: Fs.bodyL)),
                        ),
                        const SizedBox(width: Sp.x12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(accLabel(w),
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700, color: p.text)),
                              // (311) P3-13: النوع بيظهر بس لو مش «محفظة» الافتراضي
                              if (accKind(w) != 'wallet')
                                Text(accKindName(accKind(w), t),
                                    style: TextStyle(fontSize: Fs.cap, color: p.mut)),
                            ],
                          ),
                        ),
                        Text('${fmtNum((bal[w.id] ?? 0).round())} $cur'.trim(),
                            style: TextStyle(
                                fontWeight: FontWeight.w800, color: p.text)),
                      ],
                    ),
                  ),
                ),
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
  const _TransferSheet({required this.wallets, this.onDone});

  @override
  ConsumerState<_TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends ConsumerState<_TransferSheet> {
  late String _from = widget.wallets[0].id;
  late String _to = widget.wallets[1].id;
  DateTime _date = DateTime.now();
  final _amt = TextEditingController();

  @override
  void dispose() {
    _amt.dispose();
    super.dispose();
  }

  Widget _drop(AppScope a, String label, String v, ValueChanged<String> f) =>
      IosSelectField<String>(
        decoration: _dec(a, label),
        title: label,
        items: [
          for (final w in widget.wallets)
            IosSelectItem(w.id, '${w.ico} ${walletLabel(w.name)}'),
        ],
        current: v,
        onChanged: f,
      );

  void _save() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final v = parseAmount(_amt.text);
    if (v == null || v <= 0) return;
    if (_from == _to) {
      _toast(context, t('diff'));
      return;
    }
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
    _toast(context, t('done_transfer'));
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(t('wal_transfer'),
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: Sp.x14),
        _drop(a, t('from'), _from, (v) => setState(() => _from = v)),
        const SizedBox(height: Sp.x10),
        _drop(a, t('to'), _to, (v) => setState(() => _to = v)),
        const SizedBox(height: Sp.x10),
        IosField(
          controller: _amt,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(
              fontSize: Fs.titleL, fontWeight: FontWeight.w800, color: p.text),
          decoration: _dec(a, t('amount')),
        ),
        const SizedBox(height: Sp.x10),
        GestureDetector(
          onTap: () async {
            final r = await pickDateWheel(
              context,
              initial: _date,
              first: DateTime(2000),
              last: DateTime(2100),
            );
            if (r != null) setState(() => _date = r);
          },
          child: InputDecorator(
            decoration: _dec(a, t('date')),
            child: Text(
                '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
                style: TextStyle(color: p.text)),
          ),
        ),
        const SizedBox(height: Sp.x16),
        _primaryBtn(a, t('transfer'), _save),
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
          Text(w.ico, style: const TextStyle(fontSize: Fs.bodyS)),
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
              value: bal,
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
    final a = AppScope.of(context);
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
    toastOv(Overlay.of(context, rootOverlay: true), a.tr.t('fx_saved'));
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
                  child: Text('${w.ico} ${walletLabel(w.name)}',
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
