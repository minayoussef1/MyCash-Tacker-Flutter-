import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/util/format.dart';
import 'cat_picker.dart';
import 'app_icons.dart';
import 'stack_menu.dart';
import '../core/theme/tokens.dart';
import 'field_dec.dart';
import 'ios_list.dart';
import '../core/theme/sys.dart';

/// (268) تقسيم العملية على أكتر من بند: كل سطر بند ومبلغ، والمجموع هو مبلغ
/// العملية. الشيت بيرجّع الأجزاء لصاحب الشاشة عن طريق onDone (شيتات التطبيق
/// مرجعتهاش void).
class SplitSheet extends ConsumerStatefulWidget {
  final List<TxPart> initial;
  final num total;
  final bool income;
  final void Function(List<TxPart>) onDone;

  const SplitSheet({
    super.key,
    this.initial = const [],
    this.total = 0,
    this.income = false,
    required this.onDone,
  });

  @override
  ConsumerState<SplitSheet> createState() => _SplitSheetState();
}

/// أحمر iOS للحركات الهدّامة.
const Color _kRed = Sys.expenseLight;

class _SplitSheetState extends ConsumerState<SplitSheet> {
  late List<String> _cats;
  late List<TextEditingController> _amts;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _cats = [
      for (final p in init) p.cat,
    ];
    _amts = [
      for (final p in init) TextEditingController(text: _fmt(p.amt)),
    ];
    while (_cats.length < 2) {
      _cats.add('');
      _amts.add(TextEditingController());
    }
  }

  @override
  void dispose() {
    for (final c in _amts) {
      c.dispose();
    }
    super.dispose();
  }

  static String _fmt(num v) =>
      v == v.truncate() ? '${v.toInt()}' : '$v';

  num _amtOf(int i) => parseAmount(_amts[i].text) ?? 0;

  num get _sum {
    num s = 0;
    for (var i = 0; i < _amts.length; i++) {
      s += _amtOf(i);
    }
    return s;
  }

  void _addRow() {
    setState(() {
      _cats.add('');
      _amts.add(TextEditingController());
    });
  }

  void _delRow(int i) {
    if (_amts.length <= 2) return;
    setState(() {
      _amts.removeAt(i).dispose();
      _cats.removeAt(i);
    });
  }

  /// (283) مفتاح رسالة الخطأ اللي بتتعرض تحت المجموع، فاضية = مفيش خطأ.
  String _err = '';

  /// (283) «تمام» ما بقاش بيقفل الشيت لو الأجزاء مش مطابقة للمبلغ: قبل كده
  /// كان بيرمي السطور الناقصة، وشاشة الإضافة بعدها بتخلي مبلغ العملية مجموع
  /// الأجزاء، فالـ 500 بتتحول 400 من غير ما حد يقول حاجة.
  void _done() {
    final out = <TxPart>[];
    var needCat = false;
    for (var i = 0; i < _amts.length; i++) {
      final v = _amtOf(i);
      if (v <= 0) continue; // سطر فاضي = مش مستخدم
      if (_cats[i].isEmpty) {
        needCat = true;
        continue;
      }
      out.add(TxPart(cat: _cats[i], amt: v));
    }
    if (needCat) {
      setState(() => _err = 'split_need_cat');
      return;
    }
    final sum = out.fold<num>(0, (a, p) => a + p.amt);
    if (widget.total > 0 && (widget.total - sum).abs() > 0.009) {
      setState(() => _err = 'split_not_total');
      return;
    }
    widget.onDone(out);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final cur = ref.watch(appProvider).settings.cur;
    final sum = _sum;
    final left = widget.total - sum;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.pop(context),
                child: Text(t('cancel'),
                    style: const TextStyle(
                        fontSize: Fs.title,
                        fontWeight: FontWeight.w800,
                        color: _kRed)),
              ),
              const Spacer(),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _done,
                child: Text(t('split_done'),
                    style: TextStyle(
                        fontSize: Fs.title,
                        fontWeight: FontWeight.w800,
                        color: a.acc[0])),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(t('split_title'),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: Fs.p19, fontWeight: FontWeight.w800, color: p.text)),
          const SizedBox(height: 12),
          for (var i = 0; i < _amts.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: Sp.x10),
              child: Row(
                children: [
                  PressDim(
                    onTap: () => showAppSheet(
                      context,
                      CatPickerSheet(
                        current: _cats[i],
                        income: widget.income,
                        onPick: (v) {
                          Navigator.pop(context);
                          setState(() {
                            _cats[i] = v;
                            _err = '';
                          });
                        },
                      ),
                    ),
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: Sp.x12),
                      decoration: BoxDecoration(
                        color: p.inp,
                        borderRadius: BorderRadius.circular(Rd.m),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_cats[i].isEmpty)
                            Icon(CupertinoIcons.plus, size: 18, color: p.mut)
                          else
                            Icon(catGlyph(_cats[i]) ?? CupertinoIcons.tag_fill, size: Fs.bodyL, color: Colors.white),
                          const SizedBox(width: 6),
                          Text(
                              _cats[i].isEmpty
                                  ? t('pick_cat')
                                  : catLabel(_cats[i]),
                              style: TextStyle(
                                  fontSize: Fs.bodyS,
                                  fontWeight: FontWeight.w700,
                                  color: _cats[i].isEmpty ? p.mut : p.text)),
                          const SizedBox(width: 2),
                          Icon(CupertinoIcons.chevron_down,
                              size: 18, color: p.mut),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: Sp.x12),
                      decoration: BoxDecoration(
                        color: p.inp,
                        borderRadius: BorderRadius.circular(Rd.m),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _amts[i],
                              keyboardType: TextInputType.number,
                              // (512) تجميع الأرقام حيّ.
                              inputFormatters: const [NumberGroupFormatter()],
                              textAlign: TextAlign.end,
                              onChanged: (_) => setState(() => _err = ''),
                              style: TextStyle(
                                  fontSize: Fs.body,
                                  fontWeight: FontWeight.w700,
                                  color: p.text),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                                hintText: '0',
                                hintStyle: TextStyle(color: p.mut),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(cur,
                              style: TextStyle(fontSize: Fs.p12_5, color: p.mut)),
                        ],
                      ),
                    ),
                  ),
                  if (_amts.length > 2) ...[
                    const SizedBox(width: 6),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _delRow(i),
                      child: Icon(CupertinoIcons.minus_circle,
                          size: 22, color: _kRed),
                    ),
                  ],
                ],
              ),
            ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _addRow,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Sp.x8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.plus_circle, size: 20, color: a.acc[0]),
                  const SizedBox(width: 6),
                  Text(t('split_add'),
                      style: TextStyle(
                          fontSize: Fs.p14_5,
                          fontWeight: FontWeight.w700,
                          color: a.acc[0])),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14, vertical: Sp.x12),
            decoration: BoxDecoration(
              color: p.inp,
              borderRadius: BorderRadius.circular(Rd.l),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(t('split_total'),
                        style: TextStyle(fontSize: Fs.bodyS, color: p.mut)),
                    const Spacer(),
                    Text(amtText(sum, cur),
                        style: TextStyle(
                            fontSize: Fs.bodyL,
                            fontWeight: FontWeight.w800,
                            color: p.text)),
                  ],
                ),
                if (widget.total > 0 && left.abs() > 0.009)
                  Padding(
                    padding: const EdgeInsets.only(top: Sp.x6),
                    child: Row(
                      children: [
                        Text(t('split_left'),
                            style: TextStyle(fontSize: Fs.sub, color: p.mut)),
                        const Spacer(),
                        Text(amtText(left, cur),
                            style: TextStyle(
                                fontSize: Fs.bodyS,
                                fontWeight: FontWeight.w700,
                                color: left > 0 ? p.mut : _kRed)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (_err.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: Sp.x10),
              child: Text(t(_err),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: Fs.sub,
                      fontWeight: FontWeight.w700,
                      color: _kRed)),
            ),
        ],
      ),
    );
  }
}
