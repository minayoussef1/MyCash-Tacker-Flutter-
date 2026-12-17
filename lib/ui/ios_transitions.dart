import 'package:flutter/material.dart';


/// مفتاح النافيجيتور العالمي + عمق الصفحات المدفوعة.
/// (412) عمق الصفحات فضل لأن observer بيتسجل في main؛ EdgeBack نفسه اتشال
/// لأن سحب الرجوع التفاعلي جاي من الفريمورك.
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
