import 'package:flutter/material.dart';

import '../core/models/cats.dart';
import '../core/models/models.dart';
import '../core/theme/app_scope.dart';
import '../core/storage/attach.dart';
import '../core/theme/palette.dart';
import '../core/util/format.dart';

/// صف معاملة بدون blur (خفيف للقوايم).
class TxRow extends StatelessWidget {
  final Tx tx;
  final String cur;
  final VoidCallback? onLongPress;

  /// true = جوّه IosGroup: صف عادي بدون كارت خاص، الفاصل بيجي من الجروب
  final bool inGroup;
  const TxRow({super.key, required this.tx, required this.cur, this.onLongPress, this.inGroup = false});

  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final x = tx;
    final sign = signOf(x.type);
    final col = typeColor(x.type);
    final title = x.cat.isNotEmpty ? catLabel(x.cat) : a.tr.t('type_${x.type}');
    final row = Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: col.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(catIcon(x.cat), style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                  Text(x.note.isNotEmpty ? x.note : a.tr.t('type_${x.type}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: p.mut)),
                ],
              ),
            ),
            AttachIcons(extra: x.extra, color: p.mut),
            Text(
              '${sign > 0 ? '+' : '-'}${fmtNum(x.amt)} $cur',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: sign > 0 ? Sem.inc : Sem.exp),
            ),
          ],
        );
    if (inGroup) {
      return GestureDetector(
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: row,
        ),
      );
    }
    return GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: (p.text.computeLuminance() > 0.5 ? Colors.white.withValues(alpha: .08) : Colors.white.withValues(alpha: .92)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.line),
        ),
        child: row,
      ),
    );
  }
}
