import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/export/report_pdf.dart';
import '../core/i18n/names.dart';
import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/fonts.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'ios_list.dart';
import 'widgets.dart';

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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
            children: [
              Row(
                children: [
                  PressScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: BackChevron(color: a.acc[0]),
                    ),
                  ),
                  Expanded(
                    child: Text(t('receipts'),
                        style: TextStyle(
                            fontSize: 30, fontWeight: FontWeight.w800, color: p.text)),
                  ),
                  if (items.isNotEmpty)
                    GestureDetector(
                      onTap: () async {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(t('pdf_busy'))));
                        try {
                          final bytes = await ReportPdf.receipts(d, a.tr,
                              font: resolveFont(d.rest['font']));
                          final ok = await ReportPdf.save(
                              bytes, 'mycash-receipts-${isoDay(DateTime.now())}.pdf');
                          if (ok && context.mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(t('pdf_saved'))));
                          }
                        } catch (_) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(t('pdf_err'))));
                          }
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: a.acc[0].withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text('PDF',
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: a.acc[0])),
                      ),
                    ),
                  if (items.isNotEmpty)
                    Text('${items.length}',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700, color: p.mut)),
                ],
              ),
              const SizedBox(height: 6),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Column(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                              colors: a.acc,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                        ),
                        child: const Text('🧾', style: TextStyle(fontSize: 38)),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30),
                        child: Text(t('rc_empty'),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: p.mut, fontSize: 15, height: 1.6)),
                      ),
                    ],
                  ),
                )
              else
                for (final k in keys) ...[
                  _monthHead(a, k, groups[k]!, cur),
                  _grid(context, ref, a, groups[k]!, cur),
                ],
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
      if (x.type == 'expense') out += x.amt;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(_month(a, ym),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.mut)),
          ),
          Text('${list.length} ${t('rc_photo')}',
              style: TextStyle(fontSize: 12, color: p.mut)),
          if (out > 0) ...[
            const SizedBox(width: 8),
            Text('${fmtNum(out)} $cur',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: Sem.exp)),
          ],
        ],
      ),
    );
  }

  Widget _grid(BuildContext context, WidgetRef ref, AppScope a, List<Tx> list, String cur) {
    final p = a.pal;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 1,
      ),
      itemCount: list.length,
      itemBuilder: (ctx, i) {
        final x = list[i];
        final path = x.extra['img'] as String;
        return GestureDetector(
          onTap: () => _view(context, ref, a, x, cur),
          onLongPress: () => _del(context, ref, a, x),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              color: iosSurfaceOf(p),
              child: Image.file(
                File(path),
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => Center(
                  child: Icon(CupertinoIcons.photo, color: p.mut, size: 26),
                ),
              ),
            ),
          ),
        );
      },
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
        insetPadding: const EdgeInsets.all(18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: InteractiveViewer(
                  maxScale: 4,
                  child: Image.file(
                    File(path),
                    fit: BoxFit.contain,
                    errorBuilder: (c, e, s) => Padding(
                      padding: const EdgeInsets.all(30),
                      child: Icon(CupertinoIcons.photo, color: p.mut, size: 40),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(catIcon(x.cat), style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          x.cat.isNotEmpty ? catLabel(x.cat) : t('type_${x.type}'),
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700, color: p.text),
                        ),
                        Text(
                          '${x.date}${x.note.isNotEmpty ? ' · ${x.note}' : ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.mut),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${signOf(x.type) > 0 ? '+' : '-'}${fmtNum(x.amt)} $cur',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: signOf(x.type) > 0 ? Sem.inc : Sem.exp),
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
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Text(t('rc_del'),
                            style: const TextStyle(
                                fontSize: 14,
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
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Text(t('close'),
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700, color: p.mut)),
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
