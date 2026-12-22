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

  /// (529n) إحنا جوه فورم مجمّعة (شيت بخلفية رمادية وكروت بيضاء)؟ بيتحدد
  /// من سطح الشيت نفسه، والحقول بتقراه عشان تبقى بيضاء هي كمان.
  final bool form;

  const AppScope({
    super.key,
    required this.pal,
    required this.tr,
    required this.perf,
    required this.acc,
    this.form = false,
    required super.child,
  });

  static AppScope of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<AppScope>()!;

  /// (529n) نسخة جوه شيت مجمّع: نفس كل حاجة، بس الحقول بتبقى بيضاء.
  AppScope asForm() => AppScope(
      pal: pal, tr: tr, perf: perf, acc: acc, form: true, child: child);

  /// نفس الإسكوب بمحتوى تاني (بيستخدمه سطح الشيت لما يلف المحتوى).
  AppScope copyWith({required Widget child}) => AppScope(
      pal: pal, tr: tr, perf: perf, acc: acc, form: form, child: child);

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
      form != o.form ||
      acc[0] != o.acc[0] ||
      acc[1] != o.acc[1];
}
