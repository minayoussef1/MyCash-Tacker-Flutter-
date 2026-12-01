import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/finance.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
import 'widgets.dart';

const _quickAr = [('💵', 'كاش'), ('🏦', 'حساب بنكي'), ('📱', 'فودافون كاش'), ('💳', 'بطاقة')];
const _quickEn = [('💵', 'Cash'), ('🏦', 'Bank account'), ('📱', 'Vodafone Cash'), ('💳', 'Card')];
List<(String, String)> _quickFor(bool ar) => ar ? _quickAr : _quickEn;
const _cardKeys = ['blue', 'teal', 'green', 'purple', 'pink', 'orange'];

void _toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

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
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: a.acc),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(label,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
      ),
    );

/// شاشة المحافظ: إجمالي + كروت بالسحب + تحويل + إضافة/تعديل/حذف.
class WalletsScreen extends ConsumerStatefulWidget {
  const WalletsScreen({super.key});

  @override
  ConsumerState<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends ConsumerState<WalletsScreen> {
  final _pc = PageController(viewportFraction: .86);
  int _sel = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  Future<void> _newWallet() async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final c = TextEditingController();
    void add(String ico, String name) {
      final n = name.trim();
      if (n.isEmpty) return;
      final d = ref.read(appProvider);
      if (d.wallets.any((w) => w.name == n)) {
        _toast(context, t('wal_exists'));
        return;
      }
      Navigator.pop(context);
      ref.read(appProvider.notifier).addWallet(
          Wallet(id: 'w${DateTime.now().millisecondsSinceEpoch}', name: n, ico: ico));
    }

    await showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text(t('wal_add'),
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: a.pal.text)),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: c,
            autofocus: true,
            style: TextStyle(color: a.pal.text),
            decoration: _dec(a, t('wal_name')),
            onSubmitted: (v) => add('👛', v),
          ),
          const SizedBox(height: 12),
          Text(t('wal_quick'),
              style: TextStyle(fontWeight: FontWeight.w700, color: a.pal.mut)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final q in _quickFor(a.tr.isAr))
                GestureDetector(
                  onTap: () => add(q.$1, q.$2),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: a.pal.inp,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: a.pal.line),
                    ),
                    child: Text('${q.$1} ${q.$2}',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, color: a.pal.text)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _primaryBtn(a, t('save'), () => add('👛', c.text)),
        ],
      ),
    );
    c.dispose();
  }

  Future<void> _editWallet(Wallet w, num bal) async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final d = ref.read(appProvider);
    final c = TextEditingController(text: '${bal == bal.truncate() ? bal.toInt() : bal}');
    await showAppSheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Text('${w.ico} ${walletLabel(w.name)}',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: a.pal.text)),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: c,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, color: a.pal.text),
            decoration: _dec(a, t('wal_actual')),
          ),
          const SizedBox(height: 14),
          _primaryBtn(a, t('save'), () {
            final v = parseAmount(c.text);
            if (v == null) return;
            Navigator.pop(context);
            ref.read(appProvider.notifier).updateWallet(Wallet(
                  id: w.id,
                  name: w.name,
                  ico: w.ico,
                  open: w.open + (v - bal),
                  extra: w.extra,
                ));
          }),
          if (d.wallets.length > 1) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                ref.read(appProvider.notifier).deleteWallet(w.id);
              },
              child: Container(
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Sem.exp),
                ),
                child: Text('🗑 ${t('wal_delete')}',
                    style: const TextStyle(
                        color: Sem.exp, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ],
      ),
    );
    c.dispose();
  }

  Future<void> _transfer() async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final ws = ref.read(appProvider).wallets;
    if (ws.length < 2) {
      _toast(context, t('need2'));
      return;
    }
    await showAppSheet(context, _TransferSheet(wallets: ws));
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
    final sel = d.wallets.isEmpty ? 0 : (_sel >= d.wallets.length ? 0 : _sel);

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
              const SizedBox(height: 8),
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
              const SizedBox(height: 14),
              if (d.wallets.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(t('wal_empty'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.mut, fontSize: 15)),
                )
              else ...[
                SizedBox(
                  height: 150,
                  child: PageView.builder(
                    controller: _pc,
                    itemCount: d.wallets.length,
                    onPageChanged: (v) => setState(() => _sel = v),
                    itemBuilder: (ctx, i) {
                      final w = d.wallets[i];
                      final g = kAccents[_cardKeys[i % _cardKeys.length]]!;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: GestureDetector(
                          onTap: () => _editWallet(w, bal[w.id] ?? 0),
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              gradient: LinearGradient(
                                begin: Alignment.topRight,
                                end: Alignment.bottomLeft,
                                colors: [hexColor(g[0]), hexColor(g[1])],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Text(w.ico, style: const TextStyle(fontSize: 26)),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(walletLabel(w.name),
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 16)),
                                    ),
                                  ],
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                      '${fmtNum((bal[w.id] ?? 0).round())} $cur'.trim(),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 30)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (d.wallets.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var k = 0; k < d.wallets.length; k++)
                          GestureDetector(
                            onTap: () => _pc.animateToPage(k,
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOut),
                            child: Container(
                              width: k == sel ? 16 : 6,
                              height: 6,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                color: k == sel ? a.acc[0] : p.line,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 16),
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
                  onTap: () => _editWallet(w, bal[w.id] ?? 0),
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
                        Text(w.ico, style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(walletLabel(w.name),
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, color: p.text)),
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

class _TransferSheet extends ConsumerStatefulWidget {
  final List<Wallet> wallets;
  const _TransferSheet({required this.wallets});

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
            final r = await showDatePicker(
              context: context,
              initialDate: _date,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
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
