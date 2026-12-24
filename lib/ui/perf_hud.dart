// (534) قارئ زمن الفريم على الشاشة: رقمين حيّين — البناء والرستر بالمللي
// لآخر فريم — وذروة من آخر تصفير. مينا: «التطبيق بطيء»؛ الرقم بيتقاس على
// جهازه، والـHUD ده هو المسطرة.
import 'package:flutter/material.dart';

import '../core/perf/frame_stats.dart';
import '../core/theme/tokens.dart';

class FrameHud extends StatefulWidget {
  const FrameHud({super.key});

  @override
  State<FrameHud> createState() => _FrameHudState();
}

const TextStyle _st = TextStyle(
  // (534) خط التطبيق نفسه: المونوسبيس مش مضمون على كل جهاز، وفي الرندر
  // طلع مربعات فاضية بدل الأرقام.
  fontSize: Fs.cap,
  fontWeight: FontWeight.w600,
  height: 1.15,
  color: Colors.white,
  decoration: TextDecoration.none,
);

class _FrameHudState extends State<FrameHud> {
  @override
  void initState() {
    super.initState();
    FrameStats.start();
  }

  @override
  void dispose() {
    FrameStats.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // (539) الـHUD في RepaintBoundary لوحده: تحديث الرقم مابيوسّخشش
    // طبقة الصفحة اللي تحته، والصفحة مابتترسمش من الأول عشان رقم اتغيّر.
    return RepaintBoundary(
      child: IgnorePointer(
      child: ValueListenableBuilder<FrameSample>(
        valueListenable: FrameStats.last,
        builder: (c, s, _) => ValueListenableBuilder<FrameSample>(
          valueListenable: FrameStats.peak,
          builder: (c, pk, _) => Container(
            padding: const EdgeInsets.symmetric(
                horizontal: Sp.x6, vertical: Sp.x4),
            decoration: BoxDecoration(
              // (534) مينا: الشريحة كانت بتغطي عنوان الشهر — بقت شفافة
              // وسطرين قصيرين في الركن، فوق الدوك، مش فوق أي حاجة بتتقرا.
              color: Colors.black.withValues(alpha: .55),
              borderRadius: BorderRadius.circular(Rd.xs),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'B ${s.build.toStringAsFixed(1)}  ^${pk.build.toStringAsFixed(0)}',
                  textDirection: TextDirection.ltr,
                  style: _st,
                ),
                Text(
                  'R ${s.raster.toStringAsFixed(1)}  ^${pk.raster.toStringAsFixed(0)}',
                  textDirection: TextDirection.ltr,
                  style: _st,
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}
