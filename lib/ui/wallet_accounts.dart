import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/data/accounts_data.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import 'tick_num.dart';
import '../core/util/format.dart';
import 'stack_menu.dart';
import 'ios_feedback.dart';

/// أنواع الحسابات (نفس ترتيب النسخة القديمة: محفظة / بنك / كاش / فيزا)
const kAccKinds = <(String, String, String)>[
  ('wallet', '📱', 'acc_kind_wallet'),
  ('bank', '🏦', 'acc_kind_bank'),
  ('cash', '💵', 'acc_kind_cash'),
  ('visa', '💳', 'acc_kind_visa'),
];

const _facePal = <(String, String)>[
  ('#4f7cff', '#7c5cff'),
  ('#10b981', '#06b6d4'),
  ('#f59e0b', '#ef4444'),
  ('#ec4899', '#8b5cf6'),
];

String accKind(Wallet w) {
  final k = '${w.extra['kind'] ?? ''}';
  if (k.isNotEmpty) return k;
  final n = w.name;
  if (n == 'كاش' || w.ico == '💵') return 'cash';
  if (n == 'حساب بنكي' || w.ico == '🏦') return 'bank';
  if (n == 'بطاقة' || w.ico == '💳') return 'visa';
  if (n.contains('كاش') || w.ico == '📱') return 'wallet';
  return '';
}

/// بلد الحساب (مصر لو مش محدد — كل الحسابات القديمة)
String accCc(Wallet w) {
  final c = '${w.extra['cc'] ?? ''}';
  return c.isEmpty ? 'eg' : c;
}

AccCountry accCountryOf(Wallet w) => accCountry(accCc(w));

String accIcon(String kind) {
  for (final k in kAccKinds) {
    if (k.$1 == kind) return k.$2;
  }
  return '👛';
}

String accKindName(String kind, String Function(String) t) {
  for (final k in kAccKinds) {
    if (k.$1 == kind) return t(k.$3);
  }
  return t('acc_kind_wallet');
}

String accBrand(Wallet w) {
  final b = '${w.extra['brand'] ?? ''}';
  if (b.isNotEmpty) return b;
  final c = accCountryOf(w);
  return c.brands.isEmpty ? 'visa' : c.brands.first.id;
}

String accBrandName(Wallet w, bool ar) {
  final b = accItemOf(accCountryOf(w).brands, accBrand(w));
  return b == null ? 'Visa' : b.name(ar);
}

String accBankName(Wallet w, bool ar) {
  final b = accItemOf(accCountryOf(w).banks, '${w.extra['bank'] ?? ''}');
  return b == null ? '' : b.name(ar);
}

/// اسم الحساب المعروض: الاسم المخصص لو موجود، وإلا اسم المحفظة/المزوّد
String accLabel(Wallet w) {
  final l = '${w.extra['label'] ?? ''}'.trim();
  if (l.isNotEmpty) return l;
  final c = accCountryOf(w);
  if (accKind(w) == 'wallet') {
    final p = accItemOf(c.wallets, '${w.extra['sub'] ?? ''}');
    if (p != null) return p.name(displayLang != 'en');
  }
  return walletLabel(w.name);
}

/// ألوان وشكل كارت الحساب حسب نوعه (ومن البلد بتاعه)
List<Color> accFace(Wallet w, int idx) {
  final k = accKind(w);
  final c = accCountryOf(w);
  if (k == 'visa' || k == 'bank') {
    final b = accItemOf(c.brands, accBrand(w));
    if (b != null && k == 'visa') return [hexColor(b.c1), hexColor(b.c2)];
    if (k == 'bank') {
      final bank = accItemOf(c.banks, '${w.extra['bank'] ?? ''}');
      if (bank != null) return [hexColor(bank.c1), hexColor(bank.c2)];
      if (b != null) return [hexColor(b.c1), hexColor(b.c2)];
      return [hexColor('#475569'), hexColor('#64748b')];
    }
    if (b != null) return [hexColor(b.c1), hexColor(b.c2)];
    return [hexColor('#1b4fd0'), hexColor('#2f86f0')];
  }
  if (k == 'cash') return [hexColor('#14532d'), hexColor('#15803d')];
  if (k == 'wallet') {
    final p = accItemOf(c.wallets, '${w.extra['sub'] ?? ''}');
    if (p != null) return [hexColor(p.c1), hexColor(p.c2)];
  }
  final pal = _facePal[idx % _facePal.length];
  return [hexColor(pal.$1), hexColor(pal.$2)];
}

/// السطر اللي تحت في الكارت: رصيد الكاش/المحفظة أو البنك وآخر 4 أرقام
String accFoot(Wallet w, String Function(String) t) {
  final k = accKind(w);
  if (k == 'cash') return t('acc_cash_bal');
  if (k == 'wallet') return t('acc_wallet_bal');
  final l4 = '${w.extra['last4'] ?? ''}'.trim();
  final dots = '•••• ${l4.isEmpty ? '••••' : l4}';
  if (k == 'bank') {
    final bn = accBankName(w, displayLang != 'en');
    return bn.isEmpty ? dots : '$bn · $dots';
  }
  return dots;
}

/// كارت الحساب على طريقة Apple Wallet: لما يكون قدام بيبان منه تفاصيل أكتر
class AccountFace extends StatelessWidget {
  final Wallet w;
  final num bal;
  final String cur;
  final int idx;
  final bool expanded;
  const AccountFace({
    super.key,
    required this.w,
    required this.bal,
    required this.cur,
    this.idx = 0,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final k = accKind(w);
    final card = k == 'visa' || k == 'bank';
    final pal = accFace(w, idx);
    final bankN = accBankName(w, a.tr.isAr);
    final kindLine =
        accKindName(k, t) + ((k == 'wallet' || bankN.isEmpty) ? '' : ' · $bankN');
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: pal,
        ),
        boxShadow: expanded
            ? [
                BoxShadow(
                  color: pal.last.withValues(alpha: .35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                )
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(w.ico, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(accLabel(w),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 16)),
                    if (expanded)
                      Text(kindLine,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: .8),
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              if (card)
                Text(accBrandName(w, a.tr.isAr),
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: .9),
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        fontStyle: FontStyle.italic))
              else if (expanded)
                Text('✏️',
                    style: TextStyle(
                        fontSize: 13, color: Colors.white.withValues(alpha: .9))),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: TickNum(
                value: bal,
                cur: cur,
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: expanded ? 30 : 26)),
          ),
          Text(accFoot(w, t),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: .8),
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// شيت إضافة/تعديل حساب: النوع بيغيّر الخيارات الظاهرة
Future<void> openAccountSheet(BuildContext context, {Wallet? edit, num? bal}) =>
    showAppSheet(context, _AccountSheet(edit: edit, bal: bal ?? 0));

class _AccountSheet extends ConsumerStatefulWidget {
  final Wallet? edit;
  final num bal;
  const _AccountSheet({this.edit, required this.bal});

  @override
  ConsumerState<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends ConsumerState<_AccountSheet> {
  late String _kind;
  late String _brand;
  late String _sub;
  late String _bank;
  late AccCountry _c;
  late final TextEditingController _label;
  late final TextEditingController _last4;
  late final TextEditingController _balC;
  late final TextEditingController _name;

  /// (283) خطوة تانية جوه نفس الشيت: لو المحفظة عليها عمليات بنسأل تنقلها فين
  /// بدل ما نحذفها بالسكوت ونعمل عمليات معلّقة في الهوا.
  int _delStep = 0;

  @override
  void initState() {
    super.initState();
    final w = widget.edit;
    final d = ref.read(appProvider);
    _c = w != null
        ? accCountryOf(w)
        : accCountryForCur(d.settings.cur);
    _kind = w == null ? 'wallet' : accKind(w);
    if (_kind.isEmpty) _kind = 'wallet';
    _brand = w == null
        ? (_c.brands.isEmpty ? 'visa' : _c.brands.first.id)
        : accBrand(w);
    _sub = '${w?.extra['sub'] ?? (_c.wallets.isEmpty ? 'other' : _c.wallets.first.id)}';
    _bank = '${w?.extra['bank'] ?? ''}';
    _label = TextEditingController(text: '${w?.extra['label'] ?? ''}');
    _last4 = TextEditingController(text: '${w?.extra['last4'] ?? ''}');
    _balC = TextEditingController(
        text: '${widget.bal == widget.bal.truncate() ? widget.bal.toInt() : widget.bal}');
    _name = TextEditingController(text: _sub == 'other' ? (w?.name ?? '') : '');
  }

  @override
  void dispose() {
    _label.dispose();
    _last4.dispose();
    _balC.dispose();
    _name.dispose();
    super.dispose();
  }

  InputDecoration _dec(AppScope a, String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: a.pal.mut),
        filled: true,
        fillColor: a.pal.inp,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: a.pal.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: a.pal.line),
        ),
      );

  Widget _chip(AppScope a, String label, bool on, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: on ? a.acc[0].withValues(alpha: .16) : a.pal.inp,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? a.acc[0] : a.pal.line),
          ),
          child: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: on ? a.acc[0] : a.pal.text)),
        ),
      );

  /// (283) الخطوة التانية: المحفظة عليها عمليات. اختار محفظة تتنقل لها،
  /// أو سيبها في السجل من غير محفظة. الاتنين قابلين للتراجع من الشريط.
  Widget _delPanel(AppScope a, String Function(String) t, Pal p, Wallet edit) {
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier).walletTxCount(edit.id);
    final others = [for (final w in d.wallets) if (w.id != edit.id) w];
    void go(String to) {
      Navigator.pop(context);
      final nt = ref.read(appProvider.notifier);
      if (to.isEmpty) {
        nt.deleteWalletKeep(edit.id);
      } else {
        nt.deleteWalletMove(edit.id, to);
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Sem.exp),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t('wal_del_has').replaceFirst('{n}', d2a(n)),
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, color: p.text),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final w in others)
                _chip(a, '${w.ico} ${walletLabel(w.name)}', false, () => go(w.id)),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => go(''),
            child: Text(t('wal_del_keep'),
                style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Sem.exp)),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _delStep = 0),
            child: Text(t('cancel'),
                style: TextStyle(fontSize: 13.5, color: p.mut)),
          ),
        ],
      ),
    );
  }

  String _defName() {
    switch (_kind) {
      case 'bank':
        return 'حساب بنكي';
      case 'visa':
        return 'بطاقة';
      case 'cash':
        return 'كاش';
      default:
        if (_sub == 'other') {
          final n = _name.text.trim();
          return n.isEmpty ? 'محفظة' : n;
        }
        final p = accItemOf(_c.wallets, _sub);
        return p == null ? 'محفظة' : p.nameAr;
    }
  }

  void _save() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final sm = Overlay.of(context, rootOverlay: true);
    final n = ref.read(appProvider.notifier);
    final label = _label.text.trim();
    // التعديل ما يغيّرش اسم الحساب القديم غير لو كتب اسم مخصص
    final name = label.isNotEmpty ? label : (widget.edit?.name ?? _defName());
    final v = parseAmount(_balC.text) ?? 0;
    final ex = <String, dynamic>{...(widget.edit?.extra ?? const <String, dynamic>{})};
    ex['kind'] = _kind;
    ex['cc'] = _c.code;
    if (_kind == 'visa' || _kind == 'bank') {
      ex['brand'] = _brand;
    } else {
      ex.remove('brand');
    }
    if ((_kind == 'bank' || _kind == 'visa') && _bank.isNotEmpty) {
      ex['bank'] = _bank;
    } else {
      ex.remove('bank');
    }
    if (_kind == 'wallet') {
      ex['sub'] = _sub;
    } else {
      ex.remove('sub');
    }
    final l4 = _last4.text.replaceAll(RegExp(r'\D'), '');
    if ((_kind == 'bank' || _kind == 'visa') && l4.isNotEmpty) {
      ex['last4'] = l4;
    } else {
      ex.remove('last4');
    }
    if (label.isEmpty) {
      ex.remove('label');
    } else {
      ex['label'] = label;
    }

    if (widget.edit == null) {
      if (ref.read(appProvider).wallets.any((w) => w.name == name)) {
        toastOv(sm, t('wal_exists'));
        return;
      }
      n.addWallet(Wallet(
        id: 'w${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        ico: accIcon(_kind),
        open: v,
        extra: ex,
      ));
    } else {
      final w = widget.edit!;
      n.updateWallet(Wallet(
        id: w.id,
        name: name,
        ico: accIcon(_kind),
        open: w.open + (v - widget.bal),
        extra: ex,
      ));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final edit = widget.edit;
    final card = _kind == 'visa' || _kind == 'bank';
    // (283) خطوة الحذف بتحل محل الفورم كله: الشيت مش طويل كفاية إن اللوحة
    // تبان تحته، وكانت بتتقص.
    if (_delStep == 1 && edit != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
        child: _delPanel(a, t, p, edit),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(edit == null ? t('acc_new') : t('acc_edit'),
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        ),
        const SizedBox(height: 4),
        Center(
          child: Text(t('acc_kind_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: p.mut)),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final k in kAccKinds)
              _chip(a, '${k.$2} ${t(k.$3)}', _kind == k.$1,
                  () => setState(() => _kind = k.$1)),
          ],
        ),
        const SizedBox(height: 12),
        InputDecorator(
          decoration: _dec(a, t('acc_country')),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _c.code,
              isDense: true,
              isExpanded: true,
              dropdownColor: p.panel,
              style: TextStyle(color: p.text, fontSize: 15),
              items: [
                for (final c in kAccCountries)
                  DropdownMenuItem(
                      value: c.code,
                      child: Text('${c.flag} ${c.name(a.tr.isAr)} · ${c.cur}')),
              ],
              onChanged: (v) {
                final c = accCountry(v);
                setState(() {
                  _c = c;
                  if (!c.brands.any((b) => b.id == _brand)) {
                    _brand = c.brands.isEmpty ? '' : c.brands.first.id;
                  }
                  if (!c.wallets.any((x) => x.id == _sub)) {
                    _sub = c.wallets.isEmpty ? 'other' : c.wallets.first.id;
                  }
                  if (!c.banks.any((b) => b.id == _bank)) _bank = '';
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_kind == 'wallet') ...[
          Text(t('acc_provider'),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final pr in _c.wallets)
                _chip(a, pr.name(a.tr.isAr), _sub == pr.id,
                    () => setState(() => _sub = pr.id)),
              _chip(a, t('acc_provider_other'), _sub == 'other',
                  () => setState(() => _sub = 'other')),
            ],
          ),
          if (_sub == 'other') ...[
            const SizedBox(height: 10),
            TextField(
              controller: _name,
              style: TextStyle(color: p.text),
              decoration: _dec(a, t('acc_name')),
            ),
          ],
        ],
        if (card) ...[
          Text(t('acc_brand'),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final b in _c.brands)
                _chip(a, b.name(a.tr.isAr), _brand == b.id,
                    () => setState(() => _brand = b.id)),
            ],
          ),
          const SizedBox(height: 10),
          InputDecorator(
            decoration: _dec(a, t('acc_bank')),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _bank,
                isDense: true,
                isExpanded: true,
                dropdownColor: p.panel,
                style: TextStyle(color: p.text, fontSize: 15),
                items: [
                  DropdownMenuItem(value: '', child: Text(t('acc_bank_none'))),
                  for (final b in _c.banks)
                    DropdownMenuItem(value: b.id, child: Text(b.name(a.tr.isAr))),
                ],
                onChanged: (v) => setState(() => _bank = v ?? ''),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _last4,
            keyboardType: TextInputType.number,
            maxLength: 4,
            style: TextStyle(color: p.text),
            decoration: _dec(a, t('acc_last4'), hint: '••••'),
          ),
        ],
        TextField(
          controller: _label,
          style: TextStyle(color: p.text),
          decoration: _dec(a, t('acc_label')),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _balC,
          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          style: TextStyle(color: p.text, fontWeight: FontWeight.w800, fontSize: 18),
          decoration: _dec(a, t('acc_balance')),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _save,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: a.acc[0],
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(edit == null ? t('acc_add') : t('save'),
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ),
        if (edit != null && ref.watch(appProvider).wallets.length > 1) ...[
          const SizedBox(height: 10),
          if (_delStep == 0)
            GestureDetector(
              // (275) الحذف بقى بسؤال زي باقي الحاجات، وبعدها شريط تراجع —
              // قبل كده كان بيمسح المحفظة على طول من غير أي سؤال.
              // (283) ولو عليها عمليات، بنسأل الأول تتنقل فين.
              onTap: () async {
                final n = ref.read(appProvider.notifier).walletTxCount(edit.id);
                if (n > 0) {
                  setState(() => _delStep = 1);
                  return;
                }
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => CupertinoAlertDialog(
                    content: Text(t('wal_del_q').replaceFirst('{n}', edit.name),
                        style: TextStyle(color: a.pal.text)),
                    actions: [
                      CupertinoDialogAction(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(t('cancel'))),
                      CupertinoDialogAction(
                          isDestructiveAction: true,
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(t('delete'))),
                    ],
                  ),
                );
                if (ok != true) return;
                if (!context.mounted) return;
                Navigator.pop(context);
                ref.read(appProvider.notifier).deleteWallet(edit.id);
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
            )
          else
            _delPanel(a, t, p, edit),
        ],
      ],
    );
  }
}
