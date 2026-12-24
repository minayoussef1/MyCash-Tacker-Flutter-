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
    final run = FrameStats.runStats();
    // (541) تلات حالات للزجاج، مقفولة على «كامل» افتراضيًا = صفر تغيير شكل.
    final glassLvl =
        (int.tryParse(
                    '${ref.watch(appProvider.select((d) => d.rest['glassLevel'])) ?? ''}') ??
                0)
            .clamp(0, 2);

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
            // (541) فريم/ث + p50 في سطر، ونسبة «ساكن» في سطر تحته.
            if (run != null) ...[
              Row(children: [
                Text('${t('perf_fps')} ${run.fps.toStringAsFixed(1)}',
                    style: TextStyle(fontSize: Fs.cap, color: p.text)),
                const SizedBox(width: Sp.x8),
                Text('p50 ${run.summary.p50.toStringAsFixed(1)}',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: Fs.cap, color: p.mut)),
              ]),
              const SizedBox(height: Sp.x6),
              Row(children: [
                Text('${t('perf_still')} ${run.stillPct.round()}%',
                    style: TextStyle(fontSize: Fs.cap, color: p.text)),
                const SizedBox(width: Sp.x8),
                Text(
                    '${t('perf_builds')} ${(FrameStats.builds / (run.summary.n == 0 ? 1 : run.summary.n)).toStringAsFixed(2)}',
                    style: TextStyle(fontSize: Fs.cap, color: p.mut)),
              ]),
              const SizedBox(height: Sp.x8),
              Container(height: .5, color: p.line),
              const SizedBox(height: Sp.x8),
            ],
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
          // (541) الزجاج: تلات حالات بدل مفتاحين، وبيتغيّر وانت بتقيس
          // عشان تلات قياسات يبقوا في جلسة واحدة. الافتراضي «كامل».
          const SizedBox(height: Sp.x6),
          Container(height: .5, color: p.line),
          const SizedBox(height: Sp.x8),
          Row(children: [
            Expanded(
              child: Text(t('perf_glass_lvl'),
                  style: TextStyle(fontSize: Fs.cap, color: p.text)),
            ),
            for (final e in [
              (0, 'perf_glass_full'),
              (1, 'perf_glass_light'),
              (2, 'perf_glass_none'),
            ])
              Padding(
                padding: const EdgeInsets.only(right: Sp.x6),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => ref
                      .read(appProvider.notifier)
                      .setRest('glassLevel', e.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: Sp.x12, vertical: Sp.x6),
                    decoration: BoxDecoration(
                      color: glassLvl == e.$1 ? a.acc[0] : p.page,
                      borderRadius: BorderRadius.circular(Rd.s),
                    ),
                    child: Text(t(e.$2),
                        style: TextStyle(
                            fontSize: Fs.cap,
                            fontWeight: FontWeight.w600,
                            color: glassLvl == e.$1 ? Colors.white : p.mut)),
                  ),
                ),
              ),
          ]),
          // (544) سويتشات عزل للقياس بس: كلها مقفولة = الشكل زي 543.
          for (final e in [
            ('perf_no_shadows', 'perfNoShadows'),
            ('perf_no_gradients', 'perfNoGradients'),
            ('perf_no_content', 'perfNoContent'),
          ])
            Row(children: [
              Expanded(
                child: Text(t(e.$1),
                    style: TextStyle(fontSize: Fs.cap, color: p.text)),
              ),
              IosSwitch(
                  value: ref.watch(
                          appProvider.select((d) => d.rest[e.$2])) ==
                      true,
                  onChanged: (v) =>
                      ref.read(appProvider.notifier).setRest(e.$2, v)),
            ]),
        ],
      ),
    );
  }
}
