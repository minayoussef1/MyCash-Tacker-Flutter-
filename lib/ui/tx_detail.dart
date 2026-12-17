import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/display_prefs.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';
import 'app_icons.dart';
import 'tx_actions.dart';
import '../core/theme/tokens.dart';

/// صفحة تفاصيل العملية (٢٤٩): نفس الكارت اللي في القايمة بيكبر لصفحة كاملة،
/// مش شاشة جديدة بتزحف من اليمين.
Future<void> openTxDetail(BuildContext context, Tx x, String cur) {
  final rb = context.findRenderObject();
  final rect = rb is RenderBox ? rb.localToGlobal(Offset.zero) & rb.size : null;
  return Navigator.of(context).push(PageRouteBuilder<void>(
    opaque: false,
    barrierColor: Colors.transparent,
    transitionDuration: Duration(milliseconds: noAnim ? 0 : 320),
    reverseTransitionDuration: Duration(milliseconds: noAnim ? 0 : 240),
    pageBuilder: (c, a1, a2) => TxDetailPage(tx: x, cur: cur),
    transitionsBuilder: (c, anim, sec, child) {
      final cu = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return AnimatedBuilder(
        animation: cu,
        builder: (c, ch) {
          final t = cu.value;
          final size = MediaQuery.of(c).size;
          final from = rect ?? Rect.fromCenter(
              center: size.center(Offset.zero),
              width: size.width * .92,
              height: size.height * .08);
          final w = from.width.clamp(40.0, size.width);
          final scale = (w / size.width) + (1 - w / size.width) * t;
          final dx = (from.center.dx - size.width / 2) * (1 - t);
          final dy = (from.center.dy - size.height / 2) * (1 - t);
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..translateByDouble(dx, dy, 0, 1)
                ..scaleByDouble(scale, scale, scale, 1),
              child: ch,
            ),
          );
        },
        child: child,
      );
    },
  ));
}

class TxDetailPage extends ConsumerWidget {
  const TxDetailPage({super.key, required this.tx, required this.cur});

  final Tx tx;
  final String cur;

  String _day(WidgetRef ref, String Function(String) t, String d) {
    final now = DateTime.now();
    if (d == isoDay(now)) return t('today');
    if (d == isoDay(now.subtract(const Duration(days: 1)))) return t('yesterday');
    return d;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final x = tx;
    final sign = signOf(x.type);
    final col = typeColor(x.type);
    final title = x.cat.isNotEmpty ? catLabel(x.cat) : t('type_${x.type}');
    var wn = '';
    for (final w in d.wallets) {
      if (w.id == x.w) wn = walletLabel(w.name);
    }
    final rows = <(String, String)>[
      (t('tx_type'), t('type_${x.type}')),
      (t('category'), x.cat.isEmpty ? '-' : catLabel(x.cat)),
      (t('wallet'), wn.isEmpty ? '-' : wn),
      (t('date'), _day(ref, t, x.date)),
      // (283) العملية بعملة تانية: القيمة اللي اتحسبت بيها في الإجماليات
      if (baseLabel(x, cur) != null) (t('tx_base_cur'), baseLabel(x, cur)!),
      if (x.cur.isNotEmpty && x.amtBase == null) (t('tx_base_cur'), t('no_rate')),
      if (x.note.trim().isNotEmpty) (t('tx_note'), x.note.trim()),
    ];
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = dark ? const Color(0xFF1C1C1E) : Colors.white;

    return Scaffold(
      backgroundColor: p.page,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x14, Sp.x8, Sp.x14, 0),
              child: Row(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Sp.x6),
                      child: Text(t('tx_back'),
                          style: const TextStyle(
                              fontSize: Fs.bodyL,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF007AFF))),
                    ),
                  ),
                  const Spacer(),
                  Text(t('tx_detail'),
                      style: TextStyle(
                          fontSize: Fs.bodyL,
                          fontWeight: FontWeight.w700,
                          color: p.text)),
                  const Spacer(),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Sp.x20, Sp.x18, Sp.x20, 0),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: col.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(Rd.xl),
                    ),
                    child: Icon(catGlyph(x.cat) ?? CupertinoIcons.tag_fill, size: Fs.p26, color: Colors.white),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: Fs.titleL,
                                fontWeight: FontWeight.w800,
                                color: p.text)),
                        const SizedBox(height: 3),
                        Text('${t('type_${x.type}')} · ${_day(ref, t, x.date)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: Fs.small, color: p.mut)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${moneyLabel(x, cur)}',
                      style: TextStyle(
                          fontSize: Fs.big,
                          fontWeight: FontWeight.w800,
                          color: sign > 0 ? incText(p) : expText(p))),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
              child: Container(
                decoration: BoxDecoration(
                    color: card, borderRadius: BorderRadius.circular(Rd.l)),
                child: Column(
                  children: [
                    for (var i = 0; i < rows.length; i++)
                      Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
                        decoration: BoxDecoration(
                          border: i == 0
                              ? null
                              : Border(top: BorderSide(color: p.line, width: .5)),
                        ),
                        child: Row(
                          children: [
                            Text(rows[i].$1,
                                style: TextStyle(fontSize: Fs.p14_5, color: p.text)),
                            const Spacer(),
                            Flexible(
                              child: Text(rows[i].$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: TextStyle(fontSize: Fs.p13_5, color: p.mut)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Sp.x16),
              child: Container(
                decoration: BoxDecoration(
                    color: card, borderRadius: BorderRadius.circular(Rd.l)),
                child: Column(
                  children: [
                    _act(
                      context,
                      t('tx_edit'),
                      const Color(0xFF007AFF),
                      () => showTxEdit(context, x, cur: cur),
                    ),
                    Container(height: .5, color: p.line),
                    _act(context, t('tx_delete'), const Color(0xFFFF3B30), () async {
                      final ok = await confirmTxDelete(context, x);
                      if (ok == true) {
                        ref.read(appProvider.notifier).deleteTx(x.id);
                        if (context.mounted) Navigator.of(context).maybePop();
                      }
                    }),
                  ],
                ),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }

  Widget _act(BuildContext context, String label, Color col, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 52,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
            child: Text(label,
                style: TextStyle(
                    fontSize: Fs.body, fontWeight: FontWeight.w600, color: col)),
          ),
        ),
      ),
    );
  }
}
