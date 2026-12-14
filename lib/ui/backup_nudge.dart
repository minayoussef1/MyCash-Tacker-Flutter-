import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/util/format.dart';
import 'backup_screen.dart';
import 'ios_list.dart';
import '../core/theme/tokens.dart';

/// كارت على الرئيسية: "لسه ماخدتش نسخة" — بيظهر مرة واحدة بس لما الدفتر يكبر
/// (أكتر من 50 حركة) ومفيش أي نسخة اتعملت، وبيتقفل بـ"مش دلوقتي" للأبد.
/// مش بيمنع أي حاجة: التطبيق شغال عادي تحته.
class BackupNudge extends ConsumerWidget {
  const BackupNudge({super.key});

  static const int minTx = 50;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = AppScope.of(context);
    final t = a.tr.t;
    final p = a.pal;
    final d = ref.watch(appProvider);
    final n = ref.read(appProvider.notifier);
    final done = d.rest['bakNudgeDone'] == true;
    final hasBackup = d.rest['lastBackup'] is String;
    if (done || hasBackup || d.tx.length <= minTx) {
      return const SizedBox.shrink();
    }
    return IosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.arrow_clockwise, size: 18, color: a.acc[0]),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t('bak_nudge_t'),
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: p.text, height: 1.4)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(t('bak_nudge_s').replaceFirst('{n}', d2a(d.tx.length)),
              style: TextStyle(fontSize: Fs.small, color: p.mut, height: 1.6)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => openBackup(context),
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: a.acc[0],
                      borderRadius: BorderRadius.circular(Rd.m),
                    ),
                    child: Text(t('bak_nudge_b'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => n.setRest('bakNudgeDone', true),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: Sp.x14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.inp,
                    borderRadius: BorderRadius.circular(Rd.m),
                    border: Border.all(color: p.line),
                  ),
                  child: Text(t('bak_nudge_later'),
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: p.text)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
