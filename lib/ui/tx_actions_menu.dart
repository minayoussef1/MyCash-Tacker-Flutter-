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
import 'dup_peel.dart';
import 'app_icons.dart';
import 'tx_actions.dart';
import '../core/theme/tokens.dart';
import '../core/theme/sys.dart';

/// قائمة الضغطة المطوّلة (٢٤٩): معاينة العملية فوق القايمة المبهتة، وتحتها
/// الأفعال في مجموعة واحدة. رفع الصباع مش بينفّذ حاجة، والضغط برّه بيلغي.
Future<void> showTxActions(BuildContext context, Tx x, String cur) {
  return Navigator.of(context).push(PageRouteBuilder<void>(
    opaque: false,
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    pageBuilder: (c, a1, a2) => _TxActions(tx: x, cur: cur),
  ));
}

class _TxActions extends ConsumerStatefulWidget {
  const _TxActions({required this.tx, required this.cur});

  final Tx tx;
  final String cur;

  @override
  ConsumerState<_TxActions> createState() => _TxActionsState();
}

class _TxActionsState extends ConsumerState<_TxActions>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: noAnim ? 0 : 260));

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _close() {
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = dark ? const Color(0xFF1C1C1E) : Colors.white;
    final x = widget.tx;
    // (485) التحويل بين المحافظ من غير إشارة.
    final sign = displaySignOf(x.type);
    final col = typeColor(x.type);
    final title = x.cat.isNotEmpty ? catLabel(x.cat) : t('type_${x.type}');

    Widget act(String label, Color c, VoidCallback onTap) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Sp.x20),
                child: Text(label,
                    style: TextStyle(
                        fontSize: Fs.bodyL,
                        fontWeight: FontWeight.w600,
                        color: c)),
              ),
            ),
          ),
        );

    return AnimatedBuilder(
      animation: _c,
      builder: (c, __) {
        final v = _c.value;
        final dim = Curves.easeOut.transform((v / .6).clamp(0.0, 1.0));
        final pv = Curves.easeOutCubic.transform((v / .8).clamp(0.0, 1.0));
        final ac = Curves.easeOutCubic.transform(((v - .15) / .85).clamp(0.0, 1.0));
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _close,
                child: ColoredBox(
                    color: Colors.black.withValues(alpha: .42 * dim)),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Sp.x24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Opacity(
                      opacity: pv,
                      child: Transform.scale(
                        scale: .97 + .03 * pv,
                        child: Container(
                          padding: const EdgeInsets.all(Sp.x14),
                          decoration: BoxDecoration(
                            color: card,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: .22),
                                  blurRadius: 26,
                                  offset: const Offset(0, 12)),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: col.withValues(alpha: .16),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    // (486) نفس قاعدة التايل: العلامة بلون القسم.
                                    child: Icon(
                                        catGlyph(x.cat) ??
                                            CupertinoIcons.tag_fill,
                                        size: Fs.p18,
                                        color: col),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: Fs.bodyL,
                                                fontWeight: FontWeight.w700,
                                                color: p.text)),
                                        Text(
                                            '${t('type_${x.type}')} · ${x.date}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: Fs.p11_5, color: p.mut)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Text(x.date,
                                      style: TextStyle(
                                          fontSize: Fs.small, color: p.mut)),
                                  const Spacer(),
                                  Text(
                                      '${moneyLabel(x, widget.cur)}',
                                      style: TextStyle(
                                          fontSize: Fs.p22,
                                          fontWeight: FontWeight.w800,
                                          color: sign > 0
                                              ? incText(p)
                                              : expText(p))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Opacity(
                      opacity: ac,
                      child: Transform.translate(
                        offset: Offset(0, 8 * (1 - ac)),
                        child: Container(
                          decoration: BoxDecoration(
                            color: card,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: .18),
                                  blurRadius: 22,
                                  offset: const Offset(0, 10)),
                            ],
                          ),
                          child: Column(
                            children: [
                              act(t('edit'), Sys.blueLight, () async {
                                await showTxEdit(context, x, cur: widget.cur);
                                _close();
                              }),
                              Container(height: .5, color: p.line),
                              act(t('duplicate'), p.text, () {
                                peelTxCopy(context, widget.tx, widget.cur);
                                duplicateTx(ref, x);
                                _close();
                              }),
                              Container(height: .5, color: p.line),
                              act(t('delete'), Sys.expenseLight,
                                  () async {
                                final ok = await confirmTxDelete(context, x);
                                if (ok == true) {
                                  ref.read(appProvider.notifier).deleteTx(x.id);
                                  _close();
                                }
                              }),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
