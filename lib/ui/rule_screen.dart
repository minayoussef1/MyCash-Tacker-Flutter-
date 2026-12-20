import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/logic/commit_logic.dart';
import '../core/logic/finance.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'field_dec.dart';
import 'ios_list.dart';
import 'stack_menu.dart';
import '../core/theme/tokens.dart';
import '../core/theme/sys.dart';

const _defWants = [kCatShopping, kCatFun, kCatOther];

/// قاعدة تقسيم الدخل 50/30/20: احتياجات / رغبات / ادخار،
/// وبتقدر تحوّلها لميزانيات البنود بضغطة.
class RulePage extends ConsumerStatefulWidget {
  const RulePage({super.key});

  @override
  ConsumerState<RulePage> createState() => _RulePageState();
}

class _RulePageState extends ConsumerState<RulePage> {
  bool _on = false;
  int _n = 50, _w = 30, _s = 20;
  List<String> _wants = [..._defWants];
  late final TextEditingController _nC;
  late final TextEditingController _wC;
  late final TextEditingController _sC;

  Map<String, dynamic> _stored() {
    final v = ref.read(appProvider).rest['rule'];
    return v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
  }

  int _intOf(dynamic v, int def) => v is num ? v.toInt() : (int.tryParse('$v') ?? def);

  @override
  void initState() {
    super.initState();
    final m = _stored();
    _on = m['on'] == true;
    _n = _intOf(m['n'], 50);
    _w = _intOf(m['w'], 30);
    _s = _intOf(m['s'], 20);
    final wl = m['wants'];
    if (wl is List) _wants = [for (final x in wl) '$x'];
    _nC = TextEditingController(text: '$_n');
    _wC = TextEditingController(text: '$_w');
    _sC = TextEditingController(text: '$_s');
  }

  @override
  void dispose() {
    _nC.dispose();
    _wC.dispose();
    _sC.dispose();
    super.dispose();
  }

  void _persist() => ref.read(appProvider.notifier).setRest('rule', {
        'on': _on,
        'n': _n,
        'w': _w,
        's': _s,
        'wants': _wants,
      });

  void _setPct(String k, String v) {
    final x = (int.tryParse(v.trim()) ?? 0).clamp(0, 100).toInt();
    setState(() {
      if (k == 'n') {
        _n = x;
      } else if (k == 'w') {
        _w = x;
      } else {
        _s = x;
      }
    });
    _persist();
  }

  num _base(AppData d) {
    final per = periodOf(d.settings.startDay, DateTime.now());
    final month = [
      for (final x in d.tx)
        if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
    ];
    final inc = sumsOf(month).income;
    final sal = CommitData.from(d.rest).recs.where((r) => r.id == 'salary').toList();
    final salAmt = sal.isEmpty ? 0 : monthlyOf(sal.first);
    return salAmt > inc ? salAmt : inc;
  }

  Future<void> _apply(num base) async {
    final a = AppScope.of(context);
    final t = a.tr.t;
    // (417) الزر متعطّل والسطر التحتاني بيقول ليه؛ شبكة أمان.
    if (base <= 0) return;
    final ok = await showIosAlert<bool>(
      context,
      title: Text(t('rule_apply'), style: TextStyle(color: a.pal.text)),
      content: Text(t('rule_confirm'), style: TextStyle(color: a.pal.mut)),
      actions: [
        IosAlertAction(t('cancel'), null),
        IosAlertAction(t('confirm'), true, bold: true),
      ],
    );
    if (ok != true || !mounted) return;
    final d = ref.read(appProvider);
    final n = ref.read(appProvider.notifier);
    final sd = d.settings.startDay;
    final now = DateTime.now();
    num hist(String cat) {
      num s = 0;
      for (var o = -3; o <= -1; o++) {
        final per = periodOf(sd, now, o);
        for (final x in d.tx) {
          if (x.type != 'expense' || x.cat != cat) continue;
          if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) {
            final b = baseOrNull(x);
            if (b != null) s += b;
          }
        }
      }
      return s;
    }

    void grp(List<String> cats, num total) {
      if (cats.isEmpty || total <= 0) return;
      final w = [for (final c in cats) hist(c)];
      final sw = w.fold<num>(0, (x, y) => x + y);
      for (var i = 0; i < cats.length; i++) {
        final share = sw > 0
            ? (w[i] / sw) * 0.9 + 0.1 / cats.length
            : 1 / cats.length;
        final v = (total * share / 10).round() * 10;
        n.setBudget(cats[i], v > 0 ? v : null);
      }
    }

    final all = [for (final c in kExpenseCats) c.$2];
    grp([for (final c in all) if (!_wants.contains(c)) c], base * _n / 100);
    grp([for (final c in all) if (_wants.contains(c)) c], base * _w / 100);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;
    final per = periodOf(d.settings.startDay, DateTime.now());
    final month = [
      for (final x in d.tx)
        if (x.date.compareTo(per.si) >= 0 && x.date.compareTo(per.ei) <= 0) x
    ];
    final sums = sumsOf(month);
    final base = _base(d);
    num needsSp = 0, wantsSp = 0;
    for (final x in month) {
      if (x.type != 'expense') continue;
      final b = baseOrNull(x);
      if (b == null) continue;
      if (_wants.contains(x.cat)) {
        wantsSp += b;
      } else {
        needsSp += b;
      }
    }
    final sv = sums.save - sums.unsave;
    final total = _n + _w + _s;

    Widget barBlock(String label, num spent, num pct, bool isSave) {
      final tg = base * pct / 100;
      final ratio = tg > 0 ? (spent / tg).toDouble() : 0.0;
      final col = isSave
          ? (ratio >= 1 ? Sys.incomeLight : Sys.warningLight)
          : (ratio >= 1
              ? Sys.expenseLight
              : (ratio >= .8 ? Sys.warningLight : Sys.incomeLight));
      return Padding(
        padding: const EdgeInsets.only(bottom: Sp.x14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(label,
                      style: TextStyle(
                          fontSize: Fs.bodyS, fontWeight: FontWeight.w700, color: p.text)),
                ),
                Text('${fmtNum(spent.round())} / ${fmtNum(tg.round())} $cur'.trim(),
                    style: TextStyle(fontSize: Fs.small, color: p.mut)),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                children: [
                  Container(height: 7, color: p.line),
                  FractionallySizedBox(
                    widthFactor: ratio.clamp(0.0, 1.0).toDouble(),
                    child: Container(height: 7, color: col),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    Widget pctField(String label, String k, TextEditingController c) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(fontSize: Fs.cap, fontWeight: FontWeight.w700, color: p.mut)),
              const SizedBox(height: 4),
              TextField(
                controller: c,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                // (512) تجميع الأرقام حيّ.
                inputFormatters: const [NumberGroupFormatter()],
                onChanged: (v) => _setPct(k, v),
                style: TextStyle(color: p.text, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: p.inp,
                  contentPadding: const EdgeInsets.symmetric(vertical: Sp.x10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Rd.m),
                    borderSide: BorderSide(color: p.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Rd.m),
                    borderSide: BorderSide(color: p.line),
                  ),
                ),
              ),
            ],
          ),
        );

    Widget chip(String label, bool on, VoidCallback f) => GestureDetector(
          onTap: f,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: Sp.x8),
            decoration: BoxDecoration(
              color: on ? a.acc[0].withValues(alpha: .16) : p.inp,
              borderRadius: BorderRadius.circular(Rd.l),
              border: Border.all(color: on ? a.acc[0] : p.line),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: Fs.sub,
                    fontWeight: FontWeight.w700,
                    color: on ? a.acc[0] : p.text)),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x6),
          decoration: BoxDecoration(
            color: iosSurfaceOf(p),
            borderRadius: BorderRadius.circular(cardRadiusLgOf(p)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(CupertinoIcons.scope, size: Fs.body, color: p.text),
                        const SizedBox(width: 6),
                        Text(t('rule_title').replaceFirst('{r}', ruleRatio()),
                            style: TextStyle(
                                fontSize: Fs.body,
                                fontWeight: FontWeight.w800,
                                color: p.text)),
                      ],
                    ),
                    Text(t('rule_sub'),
                        style: TextStyle(fontSize: Fs.cap, color: p.mut)),
                  ],
                ),
              ),
              IosSwitch(
                value: _on,
                onChanged: (v) {
                  setState(() => _on = v);
                  _persist();
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (!_on)
          Padding(
            padding: const EdgeInsets.all(Sp.x18),
            child: Text(t('rule_off'),
                textAlign: TextAlign.center,
                style: TextStyle(color: p.mut, fontSize: Fs.bodyS)),
          )
        else ...[
          if (base > 0) ...[
            Text('${t('rule_base')}: ${fmtNum(base.round())} $cur'.trim(),
                style: TextStyle(fontSize: Fs.small, fontWeight: FontWeight.w700, color: p.mut)),
            const SizedBox(height: 10),
            barBlock(t('rule_needs'), needsSp, _n.toDouble(), false),
            barBlock(t('rule_wants'), wantsSp, _w.toDouble(), false),
            barBlock(t('rule_save'), sv, _s.toDouble(), true),
          ] else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.x14),
              child: Text(t('rule_no_income'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.mut, fontSize: Fs.sub)),
            ),
          Row(
            children: [
              pctField('${t('rule_needs')} %', 'n', _nC),
              const SizedBox(width: 8),
              pctField('${t('rule_wants')} %', 'w', _wC),
              const SizedBox(width: 8),
              pctField('${t('rule_save')} %', 's', _sC),
            ],
          ),
          if (total != 100)
            Padding(
              padding: const EdgeInsets.only(top: Sp.x8),
              child: Text('${t('rule_sum_err')} (${fmtNum(total)})',
                  style: const TextStyle(
                      fontSize: Fs.small,
                      fontWeight: FontWeight.w700,
                      color: Sys.warningLight)),
            ),
          const SizedBox(height: 14),
          Text(t('rule_pick_wants'),
              style: TextStyle(fontSize: Fs.small, fontWeight: FontWeight.w700, color: p.mut)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in kExpenseCats)
                chip(catLabel(c.$2), _wants.contains(c.$2), () {
                  setState(() {
                    if (_wants.contains(c.$2)) {
                      _wants = [for (final x in _wants) if (x != c.$2) x];
                    } else {
                      _wants = [..._wants, c.$2];
                    }
                  });
                  _persist();
                }),
            ],
          ),
          const SizedBox(height: 16),
          PressDim(
            // (417) مفيش دخل ⇒ الزرار باهت ومش بيتداس.
            onTap: base > 0 ? () => _apply(base) : null,
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: base > 0
                    ? accentFill(a.acc[0])
                    : accentFill(a.acc[0]).withValues(alpha: .35),
                borderRadius: BorderRadius.circular(Rd.l),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(CupertinoIcons.scope,
                      size: 17,
                      color: base > 0 ? Colors.white : Colors.white.withValues(alpha: .7)),
                  const SizedBox(width: 7),
                  Text(t('rule_apply'),
                      style: TextStyle(
                          color: base > 0
                              ? Colors.white
                              : Colors.white.withValues(alpha: .7),
                          fontWeight: FontWeight.w800,
                          fontSize: Fs.bodyL)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
