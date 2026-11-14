import 'package:flutter/material.dart';

import '../i18n/strings.dart';
import '../models/models.dart';
import 'palette.dart';

/// بيوصّل الألوان والترجمة ومستوى الأداء لأي ويدجت.
class AppScope extends InheritedWidget {
  final Pal pal;
  final Tr tr;
  final Perf perf;
  final List<Color> acc;

  const AppScope({
    super.key,
    required this.pal,
    required this.tr,
    required this.perf,
    required this.acc,
    required super.child,
  });

  static AppScope of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<AppScope>()!;

  /// قوة البلور: بيتقفل في الأداء المنخفض (الأثقل على الأجهزة الضعيفة).
  double get blur {
    if (!pal.glassy) return 0;
    switch (perf) {
      case Perf.high:
        return 18;
      case Perf.mid:
        return 8;
      case Perf.low:
        return 0;
    }
  }

  @override
  bool updateShouldNotify(AppScope o) =>
      pal != o.pal ||
      tr.lang != o.tr.lang ||
      perf != o.perf ||
      acc[0] != o.acc[0] ||
      acc[1] != o.acc[1];
}
