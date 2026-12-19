import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/export/report_pdf.dart';
import '../core/logic/finance.dart';
import '../core/i18n/names.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/fonts.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'add_screen.dart';
import 'app_icons.dart';
import 'cat_picker.dart' show catColorOf;
import 'ios_list.dart';
import 'widgets.dart';
import 'ios_feedback.dart';
import '../core/theme/tokens.dart';

/// الإيصالات: كل العمليات اللي عليها صورة، مجموعة بالشهر، في شبكة مصغّرات.
/// الضغط بيفتح الصورة، والضغط المطوّل بيمسحها.
class ReceiptsScreen extends ConsumerWidget {
  const ReceiptsScreen({super.key});


  String _month(AppScope a, String ym) {
    final y = ym.length >= 4 ? ym.substring(0, 4) : ym;
    final m = ym.length >= 7 ? int.tryParse(ym.substring(5, 7)) ?? 1 : 1;
    return monthYearIn(m, y, a.tr.lang);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final cur = d.settings.cur;

    final items = [
      for (final x in d.tx)
        if ((x.extra['img'] as String?)?.isNotEmpty == true) x
    ]..sort((x, y) {
        final c = y.date.compareTo(x.date);
        return c != 0 ? c : y.t.compareTo(x.t);
      });

    final groups = <String, List<Tx>>{};
    for (final x in items) {
      final k = x.date.length >= 7 ? x.date.substring(0, 7) : x.date;
      (groups[k] ??= []).add(x);
    }
    final keys = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return PageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(Sp.x16, Sp.x8, Sp.x16, 0),
                sliver: SliverList.list(children: [
              Row(
                children: [
                  PressScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: Padding(
                      padding: const EdgeInsets.all(Sp.x8),
                      child: BackChevron(color: a.acc[0]),
                    ),
                  ),
                  Expanded(
                    child: Text(t('receipts'),
                        // (323) ٣٤ زي iOS
                        style: TextStyle(
                            fontSize: Fs.largeTitle, fontWeight: FontWeight.w800, color: p.text)),
                  ),
                  if (items.isNotEmpty)
                    GestureDetector(
                      onTap: () => showShareSheet(context,
                          name: 'mycash-receipts-${isoDay(DateTime.now())}.pdf',
                          build: () => ReportPdf.receipts(d, a.tr,
                              font: resolveFont(d.rest['font']))),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: Sp.x8),
                        padding: const EdgeInsets.symmetric(horizontal: Sp.x12, vertical: 7),
                        decoration: BoxDecoration(
                          color: a.acc[0].withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(Rd.l),
                        ),
                        child: Text('PDF',
                            style: TextStyle(
                                fontSize: Fs.p12_5,
                                fontWeight: FontWeight.w800,
                                color: a.acc[0])),
                      ),
                    ),
                  if (items.isNotEmpty)
                    Text(d2a(items.length),
                        style: TextStyle(
                            fontSize: Fs.body, fontWeight: FontWeight.w700, color: p.mut)),
                ],
              ),
              const SizedBox(height: 6),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 60),
                  // (312) P3-04: نفس زرار «إضافة عملية» اللي في التطبيق كله
                  child: EmptyState(
                      a: a,
                      icon: CupertinoIcons.doc_text,
                      title: t('rc_empty'),
                      btnLabel: t('add_tx'),
                      onBtn: () => openAddScreen(context)),
                ),
                ]),
              ),
              // (289) كل شهر: عنوان في SliverList وشبكة في SliverGrid، فالبلاطات
              // اللي تحت الشاشة مش بتتبني أصلًا بدل ما المية صورة تتفتح كلها.
              for (final k in keys) ...[
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
                  sliver: SliverList.list(children: [_monthHead(a, k, groups[k]!, cur)]),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
                  sliver: _grid(context, ref, a, groups[k]!, cur),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 30)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _monthHead(AppScope a, String ym, List<Tx> list, String cur) {
    final p = a.pal;
    final t = a.tr.t;
    num out = 0;
    for (final x in list) {
      if (x.type != 'expense') continue;
      final v = baseOrNull(x);
      if (v != null) out += v;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(Sp.x4, Sp.x14, Sp.x4, Sp.x8),
      child: Row(
        children: [
          Expanded(
            child: Text(_month(a, ym),
                style: TextStyle(fontSize: Fs.sub, fontWeight: FontWeight.w700, color: p.mut)),
          ),
          Text('${d2a(list.length)} ${t('rc_photo')}',
              style: TextStyle(fontSize: Fs.small, color: p.mut)),
          if (out > 0) ...[
            const SizedBox(width: 8),
            Text(amtText(out, cur),
                style: const TextStyle(
                    fontSize: Fs.small, fontWeight: FontWeight.w700, color: Sem.exp)),
          ],
        ],
      ),
    );
  }

  Widget _grid(BuildContext context, WidgetRef ref, AppScope a, List<Tx> list, String cur) {
    final p = a.pal;
    // (289) الصورة بتتفك بحجم البلاطة، مش بالـ1400 بكسل الأصلي.
    final cache = (MediaQuery.of(context).size.width / 3 *
            MediaQuery.of(context).devicePixelRatio)
        .round();
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 1,
      ),
      delegate: SliverChildBuilderDelegate(
      childCount: list.length,
      (ctx, i) {
        final x = list[i];
        final path = x.extra['img'] as String;
        return GestureDetector(
          onTap: () => _view(context, ref, a, x, cur),
          onLongPress: () => _del(context, ref, a, x),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Rd.l),
            child: Container(
              color: iosSurfaceOf(p),
              child: Image.file(
                File(path),
                fit: BoxFit.cover,
                cacheWidth: cache,
                errorBuilder: (c, e, s) => Center(
                  child: Icon(CupertinoIcons.photo, color: p.mut, size: 26),
                ),
              ),
            ),
          ),
        );
      },
      ),
    );
  }

  Future<void> _view(BuildContext context, WidgetRef ref, AppScope a, Tx x, String cur) async {
    final p = a.pal;
    final t = a.tr.t;
    final path = x.extra['img'] as String;
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: p.panel,
        insetPadding: const EdgeInsets.all(Sp.x18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Rd.xxl)),
        child: Padding(
          padding: const EdgeInsets.all(Sp.x12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(Rd.xl),
                child: InteractiveViewer(
                  maxScale: 4,
                  child: Image.file(
                    File(path),
                    fit: BoxFit.contain,
                    errorBuilder: (c, e, s) => Padding(
                      padding: const EdgeInsets.all(Sp.x30),
                      child: Icon(CupertinoIcons.photo, color: p.mut, size: 40),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  // (486) أبيض على لوحة بيضا = مش باين. بلون القسم.
                  Icon(catGlyph(x.cat) ?? CupertinoIcons.tag_fill,
                      size: Fs.p18, color: catColorOf(x.cat)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          x.cat.isNotEmpty ? catLabel(x.cat) : t('type_${x.type}'),
                          style: TextStyle(
                              fontSize: Fs.body, fontWeight: FontWeight.w700, color: p.text),
                        ),
                        Text(
                          '${x.date}${x.note.isNotEmpty ? ' · ${x.note}' : ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: Fs.small, color: p.mut),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${moneyLabel(x, cur)}',
                    style: TextStyle(
                        fontSize: Fs.body,
                        fontWeight: FontWeight.w700,
                        color: displaySignOf(x.type) > 0
                            ? incText(p)
                            : (displaySignOf(x.type) < 0 ? expText(p) : p.text)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pop(ctx);
                        _del(context, ref, a, x);
                      },
                      child: Container(
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Sem.exp.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(Rd.l),
                        ),
                        child: Text(t('rc_del'),
                            style: const TextStyle(
                                fontSize: Fs.bodyS,
                                fontWeight: FontWeight.w700,
                                color: Sem.exp)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.text.withValues(alpha: .07),
                          borderRadius: BorderRadius.circular(Rd.l),
                        ),
                        child: Text(t('close'),
                            style: TextStyle(
                                fontSize: Fs.bodyS, fontWeight: FontWeight.w700, color: p.mut)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _del(BuildContext context, WidgetRef ref, AppScope a, Tx x) async {
    final t = a.tr.t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        content: Text(t('rc_del_q'), style: TextStyle(color: a.pal.text)),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))),
          CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('delete'))),
        ],
      ),
    );
    if (ok == true) ref.read(appProvider.notifier).clearTxImg(x.id);
  }
}
