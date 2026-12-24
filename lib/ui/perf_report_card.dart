// (540) كارت قياس الأداء: مسجّل صامت. وانت بتقيس مفيش أي حاجة بتترسم على
// الشاشة — الأرقام بتتحسب بعد ما توقف. الشريحة الحية (534) فضلت كخيار
// تاني في نفس الكارت، ومقفولة افتراضيًا.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/perf/frame_stats.dart';
import '../core/state/app_state.dart';
import '../core/theme/app_scope.dart';
import '../core/theme/sys.dart';
import '../core/theme/tokens.dart';
import 'ios_list.dart';

class PerfReportCard extends ConsumerStatefulWidget {
  const PerfReportCard({super.key});

  @override
  ConsumerState<PerfReportCard> createState() => _PerfReportCardState();
}

class _PerfReportCardState extends ConsumerState<PerfReportCard> {
  @override
  Widget build(BuildContext context) {
    final a = AppScope.of(context);
    final p = a.pal;
    final t = a.tr.t;
    final on = FrameStats.on;
    final live =
        ref.watch(appProvider.select((d) => d.rest['perfHud'])) == true;
    final screens = FrameStats.byScreen();
    final navs = FrameStats.byNav();

    // (540) فاصل التنقّل كلمة «ثم» مش سهم: الرمز كان بيطلع مربع فاضي
    // في الخط. تلات خانات منفصلة بمسافات صريحة: السطر الواحد اللي فيه عربي
    // وأرقام لاتينية بيتلخبط ترتيبه في RTL، والمسافة جوه النص بتطلع في
    // المكان الغلط.
    Widget statLine(FrameSummary s) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${t('perf_worst')} ${s.worst.toStringAsFixed(1)}',
                style: TextStyle(fontSize: Fs.cap, color: p.mut)),
            const SizedBox(width: Sp.x8),
            Text('p90 ${s.p90.toStringAsFixed(1)}',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: Fs.cap, color: p.mut)),
            const SizedBox(width: Sp.x8),
            Text('p50 ${s.p50.toStringAsFixed(1)}',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: Fs.cap, color: p.mut)),
          ],
        );

    return IosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              width: Ic.tile,
              height: Ic.tile,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: Sys.indigoLight,
                  borderRadius: BorderRadius.circular(Rd.xs)),
              child: const Icon(CupertinoIcons.speedometer,
                  size: 18, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('perf_title'),
                      style: TextStyle(
                          fontSize: Fs.title,
                          fontWeight: FontWeight.w500,
                          color: p.text)),
                  const SizedBox(height: 2),
                  Text(on ? t('perf_measuring') : t('perf_hint'),
                      style: TextStyle(fontSize: Fs.cap, color: p.mut)),
                ],
              ),
            ),
            const SizedBox(width: Sp.x8),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() {
                  if (FrameStats.on) {
                    FrameStats.stop();
                  } else {
                    FrameStats.start();
                  }
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: Sp.x12, vertical: Sp.x8),
                decoration: BoxDecoration(
                  color: on ? Sys.expenseLight : a.acc[0],
                  borderRadius: BorderRadius.circular(Rd.s),
                ),
                child: Text(on ? t('perf_stop') : t('perf_start'),
                    style: TextStyle(
                        fontSize: Fs.cap,
                        fontWeight: FontWeight.w700,
                        color: on ? p.text : Colors.white)),
              ),
            ),
          ]),
          if (!on) ...[
            const SizedBox(height: Sp.x10),
            Container(height: .5, color: p.line),
            const SizedBox(height: Sp.x8),
            if (screens.isEmpty)
              Text(t('perf_none'),
                  style: TextStyle(fontSize: Fs.cap, color: p.mut))
            else ...[
              Text(t('perf_by_screen'),
                  style: TextStyle(
                      fontSize: Fs.cap,
                      fontWeight: FontWeight.w700,
                      color: p.text)),
              for (final e in screens.entries)
                Padding(
                  padding: const EdgeInsets.only(top: Sp.x6),
                  child: Row(children: [
                    Text(t(e.key),
                        style: TextStyle(fontSize: Fs.cap, color: p.text)),
                    const Spacer(),
                    statLine(e.value),
                  ]),
                ),
              if (navs.isNotEmpty) ...[
                const SizedBox(height: Sp.x10),
                Text(t('perf_by_nav'),
                    style: TextStyle(
                        fontSize: Fs.cap,
                        fontWeight: FontWeight.w700,
                        color: p.text)),
                for (final e in navs.entries)
                  Padding(
                    padding: const EdgeInsets.only(top: Sp.x6),
                    child: Row(children: [
                      Expanded(
                        child: Text(
                            e.key
                                .split('>')
                                .map((k) => t(k))
                                .join(' ${t('perf_then')} '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                TextStyle(fontSize: Fs.cap, color: p.text)),
                      ),
                      const SizedBox(width: Sp.x8),
                      statLine(e.value),
                    ]),
                  ),
              ],
            ],
            const SizedBox(height: Sp.x10),
            Container(height: .5, color: p.line),
          ],
          const SizedBox(height: Sp.x6),
          Row(children: [
            Expanded(
              child: Text(t('perf_live'),
                  style: TextStyle(fontSize: Fs.cap, color: p.text)),
            ),
            IosSwitch(
                value: live,
                onChanged: (v) =>
                    ref.read(appProvider.notifier).setRest('perfHud', v)),
          ]),
        ],
      ),
    );
  }
}
