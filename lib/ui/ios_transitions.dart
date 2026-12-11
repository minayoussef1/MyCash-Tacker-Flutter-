import 'package:flutter/material.dart';

import '../core/theme/display_prefs.dart';

/// مفتاح النافيجيتور العالمي + عمق الصفحات المدفوعة — بيستخدموهم EdgeBack.
final appNavKey = GlobalKey<NavigatorState>();
final ValueNotifier<int> edgeBackDepth = ValueNotifier<int>(0);

/// بيعدّ الصفحات المدفوعة عشان شريط السحب للرجوع ما يظهرش وإحنا على الرئيسية
/// (عمق 1) — وإلا كان هيبتلع السحب الأفقي بتاع كروت الستاكس عند الطرف.
class EdgeBackDepthObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      edgeBackDepth.value++;
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      edgeBackDepth.value--;
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      edgeBackDepth.value--;
}

/// سحب من الطرف الشمال للرجعاء — بيعكس حركة 161 بالظبط (الشاشة دخلت من اليمين
/// فبتطلع لليمين)، زي iOS في LTR. غير تفاعلي: السحبة بتطلّق الـ pop وحركة
/// الرجوع بتكمل لوحدها — مش scrubbing بالصباع (ده محتاج Route مخصوص، لو اتحبّ
/// يتعمل لاحقًا). بيحترم maybePop فأي PopScope شغال.
class EdgeBack extends StatefulWidget {
  const EdgeBack({super.key});

  @override
  State<EdgeBack> createState() => _EdgeBackState();
}

class _EdgeBackState extends State<EdgeBack> {
  double _dx = 0;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: edgeBackDepth,
      builder: (_, depth, __) {
        if (depth <= 1) return const SizedBox.shrink();
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: (_) => _dx = 0,
          onHorizontalDragUpdate: (d) => _dx += d.delta.dx,
          onHorizontalDragEnd: (d) {
            final nav = appNavKey.currentState;
            if (nav == null || !nav.canPop()) return;
            // (285) في العربي السحب بيبدأ من اليمين وبيتحرك لليسار، فالاتجاه
            // اللي بيتحسب هو عكس اللي في الإنجليزي.
            final rtl = Directionality.of(context) == TextDirection.rtl;
            final travel = rtl ? -_dx : _dx;
            final v = d.primaryVelocity ?? 0;
            final fast = rtl ? v < -250 : v > 250;
            if (travel > 64 || (fast && travel > 16)) nav.maybePop();
          },
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

/// انتقال صفحات بستايل iOS باتجاه فيزيائي ثابت: الشاشة الجديدة بتدخل من اليمين
/// دايمًا (حتى في RTL)، والشاشة القديمة بتعمل parallax ثلث العرض للشمال.
/// نفس منحنيات CupertinoPageTransition من الـ SDK (cupertino/route.dart):
/// primary fastEaseInToSlowEaseOut وsecondary linearToEaseOut/easeInToLinear —
/// الفرق الوحيد إننا منمررش textDirection للـ SlideTransition فالاتجاه بيفضل
/// فيزيائي وما ينعكسش في العربي. الرجوع بيعكس نفس الحركة تلقائيًا.
class IosRightTransitionsBuilder extends PageTransitionsBuilder {
  const IosRightTransitionsBuilder();

  static final Animatable<Offset> _enter =
      Tween<Offset>(begin: const Offset(1.0, 0.0), end: Offset.zero);
  static final Animatable<Offset> _parallax =
      Tween<Offset>(begin: Offset.zero, end: const Offset(-1.0 / 3.0, 0.0));

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // مفتاح إيقاف الحركة: من غير أي أنيميشن خالص — الشاشة بتظهر فورًا
    if (noAnim) return child;
    final primary = CurvedAnimation(
      parent: animation,
      curve: Curves.fastEaseInToSlowEaseOut,
      reverseCurve: Curves.fastEaseInToSlowEaseOut.flipped,
    );
    final secondary = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.linearToEaseOut,
      reverseCurve: Curves.easeInToLinear,
    );
    return SlideTransition(
      position: secondary.drive(_parallax),
      transformHitTests: false,
      child: SlideTransition(
        position: primary.drive(_enter),
        child: child,
      ),
    );
  }
}
