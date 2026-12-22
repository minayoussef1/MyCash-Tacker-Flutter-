import 'package:flutter/material.dart';
import '../core/models/cats.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/names.dart';
import '../core/logic/commit_logic.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'kit.dart';
import 'field_dec.dart';
import 'ios_list.dart';
import 'ios_nav_bar.dart';
import 'wheel_pickers.dart';
import 'widgets.dart';
import '../core/theme/tokens.dart';

void openSalary(BuildContext c) => Navigator.of(c)
    .push(MaterialPageRoute<void>(builder: (_) => const SalaryScreen()));

/// المرتب: بيتسجل تلقائيًا كل شهر كدخل متكرر في اليوم اللي تحدده
class SalaryScreen extends ConsumerStatefulWidget {
  const SalaryScreen({super.key});

  @override
  ConsumerState<SalaryScreen> createState() => _SalaryScreenState();
}

class _SalaryScreenState extends ConsumerState<SalaryScreen> {
  late final TextEditingController _amt;
  late final TextEditingController _day;
  late bool _on;
  String _freq = 'm'; // m شهري، b كل أسبوعين، w أسبوعي
  int _wd = 5; // 1 = الاتنين ... 7 = الحد (الافتراضي الجمعة)
  late DateTime _first; // أول/أقرب يوم قبض للأسبوعين
  String _firstInit = '';

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  static DateTime _nextWd(int wd, DateTime from) {
    var d = DateTime(from.year, from.month, from.day);
    while (d.weekday != wd) {
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return d;
  }

  /// بيرجع التاريخ لأول يوم قبض مش قبل النهارده، بنفس إيقاع الأسبوعين
  static DateTime _align(DateTime d) {
    final t = _today();
    var x = DateTime(d.year, d.month, d.day);
    while (x.isBefore(t)) {
      x = DateTime(x.year, x.month, x.day + 14);
    }
    return x;
  }

  static String freqOf(RecItem? r) {
    final f = r?.extra['freq'];
    return f == 'w' || f == 'b' ? '$f' : 'm';
  }

  RecItem? _existing() {
    for (final r in CommitData.from(ref.read(appProvider).rest).recs) {
      if (r.id == 'salary') return r;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final s = _existing();
    _on = s != null;
    _amt = TextEditingController(
        text: s == null ? '' : '${s.amt == s.amt.truncate() ? s.amt.toInt() : s.amt}');
    _day = TextEditingController(
        text: s == null || freqOf(s) != 'm' ? '' : '${s.day}');
    _freq = freqOf(s);
    _first = _nextWd(_wd, _today());
    if (s != null && _freq != 'm') {
      _wd = s.day >= 1 && s.day <= 7 ? s.day : _wd;
      if (_freq == 'b') {
        final last = DateTime.tryParse('${s.extra['lastDay'] ?? ''}');
        final from = DateTime.tryParse('${s.extra['from'] ?? ''}');
        final base = last != null
            ? DateTime(last.year, last.month, last.day + 14)
            : from;
        _first = base == null ? _first : _align(base);
        _wd = _first.weekday;
      }
    }
    _firstInit = isoDay(_first);
  }

  @override
  void dispose() {
    _amt.dispose();
    _day.dispose();
    super.dispose();
  }

  /// (417) زرار الحفظ بيتقفل لو المبلغ أو يوم الشهر ناقص، والسبب تحت الزرار.
  bool get _canSave {
    if (!_on) return true;
    final amt = parseAmount(_amt.text);
    if (amt == null || amt <= 0) return false;
    if (_freq == 'm') {
      final day = parseAmount(_day.text)?.toInt() ?? 0;
      return day >= 1 && day <= 31;
    }
    return true;
  }

  void _save() {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final n = ref.read(appProvider.notifier);
    final ex = _existing();
    if (!_on) {
      if (ex != null) n.delRec('salary');
      Navigator.of(context).pop();
      return;
    }
    final amt = parseAmount(_amt.text);
    // (417) الزر متعطّل أصلًا؛ شبكة أمان.
    if (amt == null || amt <= 0) return;
    if (_freq == 'm') {
      final day = parseAmount(_day.text)?.toInt() ?? 0;
      if (day < 1 || day > 31) return;
      if (ex != null && freqOf(ex) == 'm') {
        n.updateRec('salary', amt, day, false);
      } else {
        if (ex != null) n.delRec('salary');
        final now = DateTime.now();
        final nx = day > now.day ? now : DateTime(now.year, now.month + 1, 1);
        n.addRec(RecItem('salary', 'income', kCatSalary, t('salary_name'), amt, day, ymOf(nx)));
      }
    } else {
      final same = ex != null && freqOf(ex) == _freq;
      final lastKept = same ? '${ex.extra['lastDay'] ?? ''}' : '';
      final Map<String, dynamic> extra;
      if (_freq == 'w') {
        final keep = same && ex.day == _wd && lastKept.isNotEmpty;
        extra = {
          'freq': 'w',
          'days': [_wd],
          'from': keep ? '${ex.extra['from'] ?? isoDay(_today())}' : isoDay(_today()),
          'lastDay': keep ? lastKept : '',
        };
      } else {
        final keep = same && isoDay(_first) == _firstInit && lastKept.isNotEmpty;
        extra = {
          'freq': 'b',
          'every': 14,
          'wd': _first.weekday,
          'from': keep ? '${ex.extra['from'] ?? isoDay(_first)}' : isoDay(_first),
          'lastDay': keep ? lastKept : '',
        };
      }
      if (ex != null) n.delRec('salary');
      n.addRec(RecItem('salary', 'income', kCatSalary, t('salary_name'), amt,
          _freq == 'w' ? _wd : _first.weekday, ymOf(DateTime.now()),
          extra: extra));
    }
    Navigator.of(context).pop();
  }

  Widget _freqSwitch(AppScope a) {
    final t = a.tr.t;
    final p = a.pal;
    Widget seg(String label, String v) {
      final sel = _freq == v;
      return Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _freq = v),
          child: Container(
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: sel ? iosSurfaceOf(p) : Colors.transparent,
              borderRadius: BorderRadius.circular(Rd.xs),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: Fs.sub,
                    fontWeight: sel ? FontWeight.w800 : FontWeight.w600,
                    color: p.text)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(Sp.x2),
      decoration: BoxDecoration(color: p.inp, borderRadius: BorderRadius.circular(Rd.s)),
      // (378) زي أي segmented control في iOS: الأجزاء متساوية. قبل كده كان
      // كل جزء على قد كلامه، فعند خط ٢٠٠٪ الصف كان بيعدّي بعرضه.
      child: Row(children: [
        Expanded(child: seg(t('sal_f_m'), 'm')),
        Expanded(child: seg(t('sal_f_b'), 'b')),
        Expanded(child: seg(t('sal_f_w'), 'w')),
      ]),
    );
  }

  Widget _wdChips(AppScope a) {
    final p = a.pal;
    final names = wdNames(a.tr.lang, short: true);
    const order = [6, 7, 1, 2, 3, 4, 5];
    final cur = _freq == 'w' ? _wd : _first.weekday;
    return Row(
      children: [
        for (final wd in order)
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _wd = wd;
                _first = _nextWd(wd, _today());
              }),
              child: Container(
                height: 38,
                margin: const EdgeInsets.symmetric(horizontal: Sp.x2),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cur == wd ? a.acc[0] : p.inp,
                  borderRadius: BorderRadius.circular(Rd.s),
                ),
                child: Text(names[wd - 1],
                    maxLines: 1,
                    style: TextStyle(
                        fontSize: Fs.cap,
                        fontWeight: FontWeight.w700,
                        color: cur == wd ? Colors.white : p.text)),
              ),
            ),
          ),
      ],
    );
  }

  /// تاريخ الدفعة الجاية حسب الاختيار الحالي (null لو لسه ناقص بيان)
  DateTime? _nextDate() {
    if (_freq == 'w') return _nextWd(_wd, _today());
    if (_freq == 'b') return _first;
    final day = parseAmount(_day.text)?.toInt() ?? 0;
    if (day < 1 || day > 31) return null;
    final n = _today();
    DateTime at(int yy, int mm) {
      final dim = DateTime(yy, mm + 1, 0).day;
      return DateTime(yy, mm, day < dim ? day : dim);
    }
    var d = at(n.year, n.month);
    if (d.isBefore(n)) {
      final nx = DateTime(n.year, n.month + 1, 1);
      d = at(nx.year, nx.month);
    }
    return d;
  }

  /// كارت الملخص: "الدفعة الجاية" بتاريخها الكبير وكام يوم باقي
  Widget _summary(AppScope a) {
    final t = a.tr.t;
    final p = a.pal;
    final d = _nextDate();
    final days = d == null ? 0 : d.difference(_today()).inDays;
    var sub = '';
    if (d != null) {
      sub = days == 0 ? t('sal_today') : t('sal_in_days').replaceFirst('{n}', d2a(days));
      if (_freq == 'b') sub = '$sub - ${t('sal_then_b')}';
      if (_freq == 'w') sub = '$sub - ${t('sal_then_w')}';
    }
    return Container(
      margin: const EdgeInsets.only(bottom: Sp.x14),
      padding: const EdgeInsets.fromLTRB(Sp.x18, Sp.x16, Sp.x18, Sp.x16),
      decoration: BoxDecoration(
        color: iosSurfaceOf(p),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t('sal_next_h'),
              style: TextStyle(fontSize: Fs.sub, fontWeight: FontWeight.w600, color: p.mut)),
          const SizedBox(height: 4),
          Text(
              d == null
                  ? t('sal_set_hint')
                  : '${wdNames(a.tr.lang)[d.weekday - 1]} ${d2a(isoDay(d))}',
              style: TextStyle(fontSize: Fs.p26, fontWeight: FontWeight.w800, color: p.text)),
          if (sub.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(sub,
                style: TextStyle(fontSize: Fs.sub, fontWeight: FontWeight.w600, color: a.acc[0])),
          ],
        ],
      ),
    );
  }

  /// صف إعدادات: العنوان على الجنب وقيمة على نفس السطر (ويدخل في الضغط لو في onTap)
  Widget _kv(AppScope a, String label, Widget value, {VoidCallback? onTap, bool chevron = false}) {
    final p = a.pal;
    return PressHighlight(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: 13),
        child: Row(
          children: [
            // (391) التسمية بتلين: على ٢٠٠٪ + تكبير ١٣٠٪ كانت بتزقّ السطر
            // ٤٢px برّه الشاشة.
            Flexible(
              child: Text(label,
                  style: TextStyle(
                      fontSize: Fs.title,
                      fontWeight: FontWeight.w500,
                      color: p.text)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Align(alignment: AlignmentDirectional.centerEnd, child: value),
            ),
            if (chevron) ...[
              const SizedBox(width: 6),
              Icon(chevIconOf(context, start: false), size: 15, color: p.mut),
            ],
          ],
        ),
      ),
    );
  }

  Widget _field(AppScope a, TextEditingController c, String suffix, {bool decimal = false}) {
    final p = a.pal;
    return TextField(
      controller: c,
      onChanged: (_) => setState(() {}),
      // (511) الرقم بيتجمّع وهو بيتكتب: 1,234,567
      inputFormatters: const [NumberGroupFormatter()],
      textAlign: TextAlign.end,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      style: TextStyle(fontSize: Fs.title, fontWeight: FontWeight.w700, color: p.text),
      decoration: InputDecoration(
        border: InputBorder.none,
        isCollapsed: true,
        hintText: '0',
        hintStyle: TextStyle(color: p.mut),
        suffixText: suffix.isEmpty ? null : ' $suffix',
        suffixStyle: TextStyle(fontSize: Fs.body, color: p.mut),
      ),
    );
  }

  Future<void> _pickFirst() async {
    final x = await pickDateWheel(context,
        initial: _first, first: _today(), last: DateTime(_today().year + 2));
    if (x != null) {
      setState(() {
        _first = _align(x);
        _wd = _first.weekday;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final lang = a.tr.lang;
    final cur = ref.read(appProvider).settings.cur;
    final amt = parseAmount(_amt.text) ?? 0;
    Widget lbl(String x) => Padding(
          padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x6),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(x,
                style: TextStyle(fontSize: Fs.sub, fontWeight: FontWeight.w600, color: p.mut)),
          ),
        );
    final rows = <Widget>[
      // (373) الصف والمفتاح عقدة واحدة.
      MergeSemantics(
        child: _kv(
          a,
          t('salary_enable'),
          // (393) رجّعنا الاسم هنا: شيله خلّى السويتش هدف دوسة من غير اسم،
          // وده أسوأ من العقدة الصغيرة اللي كان بيعملها. العقدة لسه مفتوحة.
          IosSwitch(
              label: t('salary_enable'),
              value: _on,
              onChanged: (v) => setState(() => _on = v)),
        ),
      ),
    ];
    if (_on) {
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: Sp.x12),
        child: Column(children: [
          lbl(t('sal_freq')),
          Padding(padding: const EdgeInsets.symmetric(horizontal: Sp.x14), child: _freqSwitch(a)),
        ]),
      ));
      rows.add(_kv(a, t(_freq == 'm' ? 'salary_amount' : 'sal_amt_pay'),
          SizedBox(width: 150, child: _field(a, _amt, cur, decimal: true))));
      if (_freq == 'm') {
        rows.add(_kv(a, t('salary_day'), SizedBox(width: 90, child: _field(a, _day, ''))));
      } else if (_freq == 'w') {
        rows.add(Padding(
          padding: const EdgeInsets.only(bottom: Sp.x12),
          child: Column(children: [
            lbl(t('sal_wd')),
            Padding(padding: const EdgeInsets.symmetric(horizontal: Sp.x10), child: _wdChips(a)),
          ]),
        ));
      } else {
        rows.add(_kv(
          a,
          t('sal_wd'),
          Text(wdNames(lang)[_first.weekday - 1],
              style: TextStyle(fontSize: Fs.title, color: p.mut)),
          onTap: _pickFirst,
          chevron: true,
        ));
        rows.add(_kv(
          a,
          t('sal_first'),
          Text(d2a(isoDay(_first)), style: TextStyle(fontSize: Fs.title, color: p.mut)),
          onTap: _pickFirst,
          chevron: true,
        ));
      }
    }
    final foot = !_on
        ? ''
        : _freq == 'm'
            ? t('sal_m_note')
            : '${amt > 0 ? '${t('sal_equiv').replaceFirst('{a}', amtText((amt * (_freq == 'w' ? 52 : 26) / 12).round(), cur).trim())}. ' : ''}${t('sal_rule')}';
    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            Expanded(
              child: IosNavPage(
                title: t('salary_title'),
                padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x10, Sp.x14, Sp.x20),
                children: [
                  // (310) P2-07: سطر بيقول المرتب بيعمل إيه، تحت المفتاح على طول
                  if (!_on)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Sp.x4, 0, Sp.x4, Sp.x10),
                      child: Text(t('salary_off_hint'),
                          style: TextStyle(fontSize: Fs.small, height: 1.6, color: p.mut)),
                    ),
                  if (_on) _summary(a),
                  IosGroup(rows: rows, dividerIndent: 14),
                  if (foot.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Sp.x16, 0, Sp.x16, 0),
                      child: Text(foot, style: TextStyle(fontSize: Fs.small, color: p.mut)),
                    ),
                  // (310) P2-07: زرار الحفظ جنب المحتوى بدل ما يكون ملزوق في آخر الشاشة
                  const SizedBox(height: Sp.x16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Sp.x4),
                    child: PressDim(
                      onTap: _canSave ? _save : null,
                      child: Container(
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _canSave
                              ? accentFill(a.acc[0])
                              : accentFill(a.acc[0]).withValues(alpha: .35),
                          borderRadius: BorderRadius.circular(Rd.l),
                        ),
                        child: Text(t('save'),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: Fs.bodyL)),
                      ),
                    ),
                  ),
                  if (!_canSave)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x8, Sp.x4, 0),
                      // (524) نص التحقق بيتحاذى مع حرف الحقل، مش في النص.
                      child: Text(t('fill_all'),
                          style: TextStyle(fontSize: Fs.small, color: p.mut)),
                    ),
                  const SizedBox(height: Sp.x8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
