import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/finance.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/theme/display_prefs.dart';
import '../core/util/format.dart';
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

InputDecoration _dec(AppScope a, String label) => InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: a.pal.mut),
      filled: true,
      fillColor: a.pal.inp,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: a.pal.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: a.pal.line),
      ),
    );

Widget _primaryBtn(AppScope a, String label, VoidCallback f) => GestureDetector(
      onTap: f,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: a.acc[0],
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(label,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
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
        center: Offset(r.center.dx, r.top + 36), width: 30, height: 30);
    flyItem(
      context,
      from: at(f),
      to: at(g),
      arc: 46,
      duration: const Duration(milliseconds: 560),
      child: Container(
        width: 30,
        height: 30,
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
                width: 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == on ? a.pal.text : a.pal.mut.withValues(alpha: .4),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
            t('wal_pos')
                .replaceFirst('{i}', d2a(sel + 1))
                .replaceFirst('{n}', d2a(n)),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: a.pal.mut)),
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
    final first = d.wallets.isEmpty ? '' : d.wallets.first.id;
    final bal = {for (final w in d.wallets) w.id: walletBalance(w, d.tx, first)};
    final total = bal.values.fold<num>(0, (x, y) => x + y);

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: BackChevron(color: AppScope.of(context).acc[0]),
                  ),
                  Expanded(
                    child: Text(t('wal_title'),
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: p.text)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Center(
                child: Column(
                  children: [
                    Text(t('wal_total'), style: TextStyle(color: p.mut)),
                    const SizedBox(height: 2),
                    Text('${fmtNum(total.round())} $cur'.trim(),
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: p.text)),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (d.wallets.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(t('wal_empty'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.mut, fontSize: 15)),
                )
              else ...[
                _stack(d.wallets, bal, cur),
                if (d.wallets.length > 1) ...[
                  const SizedBox(height: 6),
                  _pos(d.wallets.length, a),
                ],
                if (d.wallets.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(t('wal_stack_hint'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: p.mut)),
                  ),
              ],
              const SizedBox(height: 18),
              _primaryBtn(a, t('wal_transfer'), _transfer),
              const SizedBox(height: 18),
              Text(t('wal_mine'),
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800, color: p.text)),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: _newWallet,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: p.inp,
                    borderRadius: BorderRadius.circular(14),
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
                    margin: const EdgeInsets.only(bottom: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: iosSurfaceOf(p),
                      borderRadius: BorderRadius.circular(16),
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
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(w.ico, style: const TextStyle(fontSize: 16)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(accLabel(w),
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700, color: p.text)),
                              Text(accKindName(accKind(w), t),
                                  style: TextStyle(fontSize: 11, color: p.mut)),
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
      InputDecorator(
        decoration: _dec(a, label),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: v,
            isDense: true,
            isExpanded: true,
            dropdownColor: a.pal.panel,
            style: TextStyle(color: a.pal.text, fontSize: 15),
            items: [
              for (final w in widget.wallets)
                DropdownMenuItem(value: w.id, child: Text('${w.ico} ${walletLabel(w.name)}')),
            ],
            onChanged: (x) => f(x ?? v),
          ),
        ),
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
        const SizedBox(height: 14),
        _drop(a, t('from'), _from, (v) => setState(() => _from = v)),
        const SizedBox(height: 10),
        _drop(a, t('to'), _to, (v) => setState(() => _to = v)),
        const SizedBox(height: 10),
        TextField(
          controller: _amt,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w800, color: p.text),
          decoration: _dec(a, t('amount')),
        ),
        const SizedBox(height: 10),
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
        const SizedBox(height: 16),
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
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      alignment: Alignment.bottomCenter,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: pal,
        ),
      ),
      child: Row(
        children: [
          Text(w.ico, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(accLabel(w),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13)),
          ),
          TickNum(
              value: bal,
              cur: cur,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13)),
        ],
      ),
    );
  }
}
