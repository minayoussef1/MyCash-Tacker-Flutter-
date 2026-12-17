import 'package:flutter/material.dart';

import '../core/theme/display_prefs.dart';
import '../core/theme/tokens.dart';

/// (402) الحركة مقفولة؟
///
/// تلات مصادر: مفتاح المستخدم في الإعدادات ([noAnim])، وإعداد النظام
/// «تقليل الحركة» (MediaQuery.disableAnimations)، ونفس الإعداد من
/// platformDispatcher — التاني بيتقري من غير context، فالودجت اللي بتقرر
/// في initState (زي سطر بيفتح مكانه) تقدر تسأل قبل أول فريم.
bool motionOff(BuildContext c) =>
    noAnim ||
    (MediaQuery.maybeOf(c)?.disableAnimations ?? false) ||
    WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;

/// (402) نفس السؤال من غير context.
bool motionOffNow() =>
    noAnim ||
    WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;

/// (402) رقم بيكتب نفسه: بيعّد من قيمته القديمة للجديدة لما القيمة تتغيّر،
/// ومش بيتحرك لما الودجت تتبني تاني بنفس القيمة.
///
/// الأول-مرة: الرقم النهائي على طول من غير حركة. ده مش اختيار ذوق — التويين
/// بيبدأ من `begin` وهو null، وTweenAnimationBuilder بيعمل `begin = end` في
/// أول بناء، فالحركة بتبدأ بس لما `end` يتغيّر.
///
/// الحركة مش بتأخر البيانات: القيمة اللي في الموديل هي الصح من أول لحظة،
/// والأنيميشن بيرسم بس الطريق ليها.
class AnimNum extends StatelessWidget {
  final num value;
  final Duration duration;
  final Curve curve;
  final Widget Function(BuildContext c, num v) builder;

  const AnimNum({
    super.key,
    required this.value,
    required this.builder,
    this.duration = Mot.num,
    this.curve = Mot.curve,
  });

  @override
  Widget build(BuildContext context) {
    if (motionOff(context)) return builder(context, value);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.toDouble()),
      duration: duration,
      curve: curve,
      builder: (c, v, _) => builder(c, v),
    );
  }
}
