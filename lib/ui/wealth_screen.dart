import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/finance.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/tokens.dart';
import '../core/util/format.dart';
import '../core/wealth/assets.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'stack_menu.dart';
import 'widgets.dart';

void openWealth(BuildContext c) => Navigator.of(c).push(
    MaterialPageRoute<void>(builder: (_) => const WealthScreen()));

/// (529l) شاشة الثروة: صافي = حسابات + أصول − مستحق عليّا، وحلقة توزيع،
/// وقايمة الحسابات وقايمة الأصول (كل أصل بيتحدّث من صفه).
class WealthScreen extends ConsumerStatefulWidget {
  const WealthScreen({super.key});

  @override
  ConsumerState<WealthScreen> createState() => _WealthScreenState();
}

class _WealthScreenState extends ConsumerState<WealthScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final d = ref.read(appProvider);
      WealthAssets.snap(ref.read(appProvider.notifier), d, DateTime.now(),
          _calc(d).net);
    });
  }

  _Wealth _calc(AppData d) {
    num convOf(Wallet w) {
      final b = walletBalance(w, d.tx);
      if (w.cur.isEmpty) return b;
      final r = rateOf(d, w.cur);
      return r > 0 ? b * r : 0;
    }

    final accounts = d.wallets.fold<num>(0, (x, w) => x + (w.isOwed ? 0 : convOf(w)));
    final owed = d.wallets.fold<num>(0, (x, w) => x + (w.isOwed ? convOf(w) : 0));
    final noRate = <String>{
      for (final w in d.wallets)
        if (w.cur.isNotEmpty && rateOf(d, w.cur) <= 0) w.cur
    }.toList();
    final assets = WealthAssets.total(d);
    return _Wealth(
      accounts: accounts,
      owed: owed,
      assets: assets,
      net: accounts + assets - owed,
      noRate: noRate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final cur = d.settings.cur;
    final w = _calc(d);
    final am = WealthAssets.all(d);

    // (529l) شرائح الحلقة زي الشكل اللي اتوافق عليه: الحسابات، وذهب وفضة،
    // وأسهم وصناديق، وعقار، وبضاعة وأصول.
    final slices = <_Slice>[
      _Slice(t('wealth_accounts'), w.accounts, const Color(0xFF34C759)),
      _Slice(t('w_slice_metals'),
          (am['gold'] ?? 0) + (am['silver'] ?? 0), const Color(0xFFF5A623)),
      _Slice(t('w_slice_markets'),
          (am['stocks'] ?? 0) + (am['fund'] ?? 0), const Color(0xFF4F7CFF)),
      _Slice(t('a_property'), am['property'] ?? 0, const Color(0xFF9B59F6)),
      _Slice(t('w_slice_other'),
          (am['goods'] ?? 0) + (am['lent'] ?? 0) + (am['personal'] ?? 0),
          const Color(0xFF00C7BE)),
    ];
    final shares = _shares(slices);

    final lastNet = WealthAssets.lastMonthNet(d, DateTime.now());

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IosNavPage(
          title: t('wealth_title'),
          children: [
            IosCard(
              child: Column(children: [
                // (529l) آبل مابتقسمش الإجمالي بحلقة: الإعدادات › مساحة
                // الآيفون ووقت الشاشة والصحة كلهم شريط أفقي مكدّس. الرقم
                // فوق، الشريط تحته، واللجند تحتهم.
                Padding(
                  padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x2, Sp.x14, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t('wealth_net'),
                          style: TextStyle(fontSize: Fs.small, color: p.mut)),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(fmtNum(w.net.round()),
                              style: TextStyle(
                                  fontSize: Fs.big,
                                  fontWeight: FontWeight.w800,
                                  color: p.text)),
                          const SizedBox(width: Sp.x6),
                          Text(cur,
                              style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
                        ],
                      ),
                      const SizedBox(height: Sp.x12),
                      _StackBar(slices: slices, shares: shares),
                      const SizedBox(height: Sp.x12),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
                  child: Column(children: [
                    for (var i = 0; i < slices.length; i++)
                      if (slices[i].v > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(children: [
                            Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                    color: slices[i].c, shape: BoxShape.circle)),
                            const SizedBox(width: Sp.x8),
                            Expanded(
                              child: Text(slices[i].name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      TextStyle(fontSize: Fs.small, color: p.text)),
                            ),
                            Text('${shares[i]}%',
                                style: TextStyle(fontSize: Fs.small, color: p.mut)),
                            const SizedBox(width: Sp.x10),
                            Text('${fmtNum(slices[i].v.round())} $cur',
                                style: TextStyle(
                                    fontSize: Fs.small,
                                    fontWeight: FontWeight.w600,
                                    color: p.text)),
                          ]),
                        ),
                    if (w.owed > 0) ...[
                      const SizedBox(height: Sp.x6),
                      Divider(height: 1, color: p.line),
                      const SizedBox(height: Sp.x8),
                      Row(children: [
                        Text(t('wealth_owed'),
                            style: TextStyle(fontSize: Fs.small, color: p.mut)),
                        const Spacer(),
                        Text('−${fmtNum(w.owed.round())} $cur',
                            style: const TextStyle(
                                fontSize: Fs.small,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFD93025))),
                      ]),
                    ],
                    if (w.noRate.isNotEmpty) ...[
                      const SizedBox(height: Sp.x6),
                      Row(children: [
                        Expanded(
                          child: Text(
                              t('wal_no_rate')
                                  .replaceFirst('{c}', w.noRate.join(' · ')),
                              style: const TextStyle(
                                  fontSize: Fs.p12_5,
                                  color: Color(0xFFB07A00))),
                        ),
                      ]),
                    ],
                    const SizedBox(height: Sp.x8),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: Sp.x18),
            IosGroup(header: t('wealth_accounts'), rows: [
              for (final x in d.wallets)
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: Sp.x14, vertical: Sp.x10),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                          x.name.isEmpty ? t('acc_kind_wallet') : x.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: Fs.body,
                              fontWeight: FontWeight.w600,
                              color: p.text)),
                    ),
                    Text(
                        '${x.isOwed ? '−' : ''}${fmtNum(walletBalance(x, d.tx).abs().round())} '
                        '${x.cur.isEmpty ? cur : x.cur}',
                        style: TextStyle(
                            fontSize: Fs.body,
                            fontWeight: FontWeight.w700,
                            color: x.isOwed ? const Color(0xFFD93025) : p.text)),
                  ]),
                ),
            ]),
            IosGroup(
              header: t('wealth_assets'),
              footer: t('wealth_update_hint'),
              rows: [
                for (final k in WealthAssets.kinds)
                  PressDim(
                    onTap: () => _edit(context, n, d, k.$1, t(k.$2), cur),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: Sp.x14, vertical: Sp.x10),
                      child: Row(children: [
                        Icon(_glyph(k.$1), size: 18, color: p.mut),
                        const SizedBox(width: Sp.x10),
                        Expanded(
                          child: Text(t(k.$2),
                              style: TextStyle(
                                  fontSize: Fs.body,
                                  fontWeight: FontWeight.w600,
                                  color: p.text)),
                        ),
                        Text('${fmtNum((am[k.$1] ?? 0).round())} $cur',
                            style: TextStyle(
                                fontSize: Fs.body,
                                fontWeight: FontWeight.w700,
                                color: p.text)),
                        const SizedBox(width: Sp.x6),
                        Icon(CupertinoIcons.chevron_left, size: 13, color: p.mut),
                      ]),
                    ),
                  ),
              ],
            ),
            // (529l) تنبيه الشهر: من نفس الرقم، مش حساب تاني. بيظهر بس لما
            // يبقى فيه شهر سابق مسجل — مفيش رقم بيتخترع.
            IosCard(
              child: Row(children: [
                Icon(CupertinoIcons.sparkles, size: 18, color: a.acc[0]),
                const SizedBox(width: Sp.x10),
                Expanded(
                  child: Text(
                      lastNet == null
                          ? t('wealth_nudge_first')
                          : _nudge(t, w.net, lastNet, cur),
                      style: TextStyle(
                          fontSize: Fs.small, color: p.text, height: 1.5)),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  String _nudge(String Function(String) t, num net, num last, String cur) {
    final diff = net - last;
    if (diff.abs() < 1) return t('wealth_nudge_flat');
    return t(diff > 0 ? 'wealth_nudge_up' : 'wealth_nudge_down')
        .replaceFirst('{a}', '${fmtNum(diff.abs().round())} $cur');
  }

  void _edit(BuildContext c, AppNotifier n, AppData d, String kind, String label,
      String cur) {
    showAppSheet<void>(
      c,
      _AssetSheet(
        label: label,
        cur: cur,
        initial: WealthAssets.valueOf(d, kind),
        onSave: (v) => WealthAssets.set(n, d, kind, v),
      ),
      sheetTitle: label,
      fitContent: true,
    );
  }
}

IconData _glyph(String kind) {
  switch (kind) {
    case 'gold':
      return CupertinoIcons.circle_grid_hex;
    case 'silver':
      return CupertinoIcons.rosette;
    case 'stocks':
      return CupertinoIcons.chart_bar;
    case 'fund':
      return CupertinoIcons.chart_pie;
    case 'lent':
      return CupertinoIcons.person_crop_circle;
    case 'goods':
      return CupertinoIcons.cube_box;
    case 'property':
      return CupertinoIcons.house;
    default:
      return CupertinoIcons.device_phone_portrait;
  }
}

class _Wealth {
  final num accounts, owed, assets, net;
  final List<String> noRate;
  const _Wealth({
    required this.accounts,
    required this.owed,
    required this.assets,
    required this.net,
    required this.noRate,
  });
}

class _Slice {
  final String name;
  final num v;
  final Color c;
  const _Slice(this.name, this.v, this.c);
}

/// النسب بأكبر باقي: مجموعها ١٠٠ بالظبط، وكل واحدة تقريب أمين لقيمتها.
List<int> _shares(List<_Slice> s) {
  final total = s.fold<num>(0, (a, x) => a + x.v);
  if (total <= 0) return [for (final _ in s) 0];
  final exact = [for (final x in s) x.v / total * 100];
  final out = [for (final e in exact) e.floor()];
  var left = 100 - out.fold<int>(0, (a, b) => a + b);
  final order = List<int>.generate(s.length, (i) => i)
    ..sort((a, b) =>
        (exact[b] - exact[b].floor()).compareTo(exact[a] - exact[a].floor()));
  for (var i = 0; left > 0; i++, left--) {
    out[order[i % order.length]] += 1;
  }
  return out;
}

/// (529l) شريط أفقي مكدّس زي آبل: شريط واحد سميك، أطرافه مدوّرة، وأجزاء
/// بعرض نسبتها بالظبط مع فاصل رفيع متساوي بين كل جزء والتاني.
class _StackBar extends StatelessWidget {
  final List<_Slice> slices;
  final List<int> shares;
  const _StackBar({required this.slices, required this.shares});

  static const _h = 16.0;
  static const _gap = 3.0;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < slices.length; i++) {
      if (slices[i].v <= 0 || shares[i] <= 0) continue;
      if (rows.isNotEmpty) rows.add(const SizedBox(width: _gap));
      rows.add(Expanded(
        flex: shares[i],
        child: Container(height: _h, color: slices[i].c),
      ));
    }
    if (rows.isEmpty) return const SizedBox(height: _h);
    return ClipRRect(
      borderRadius: BorderRadius.circular(_h / 2),
      child: Row(children: rows),
    );
  }
}

/// شيت تحديث قيمة أصل: رقم واحد، والحفظ بيرجّع القيمة للمخزن.
class _AssetSheet extends StatefulWidget {
  final String label;
  final String cur;
  final num initial;
  final ValueChanged<num> onSave;
  const _AssetSheet({
    required this.label,
    required this.cur,
    required this.initial,
    required this.onSave,
  });

  @override
  State<_AssetSheet> createState() => _AssetSheetState();
}

class _AssetSheetState extends State<_AssetSheet> {
  late final TextEditingController _c = TextEditingController(
      text: widget.initial == 0 ? '' : fmtNum(widget.initial.round()));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  num get _v {
    final raw = _c.text.replaceAll(',', '').replaceAll(' ', '').trim();
    return num.tryParse(raw) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x8, Sp.x16, Sp.x16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          controller: _c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          onChanged: (_) => setState(() {}),
          style: TextStyle(
              fontSize: Fs.titleL, fontWeight: FontWeight.w700, color: p.text),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: '0',
            suffixText: widget.cur,
            suffixStyle: TextStyle(fontSize: Fs.body, color: p.mut),
          ),
        ),
        const SizedBox(height: Sp.x8),
        PressDim(
          onTap: () {
            widget.onSave(_v);
            Navigator.pop(context);
          },
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: a.acc[0],
              borderRadius: BorderRadius.circular(Rd.m),
            ),
            child: Text(t('save'),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: Fs.bodyL)),
          ),
        ),
      ]),
    );
  }
}
