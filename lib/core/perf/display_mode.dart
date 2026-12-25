import 'package:flutter/services.dart';

/// (554) معدل تحديث الشاشة.
///
/// الشكوى: التطبيق حاسس زي ٢٤ فريم، وأي تطبيق تاني على نفس الموبايل حاسس
/// ٦٠/١٢٠، ولازم يرفع الشاشة لـ١٢٠ من إعدادات النظام عشان يبتدي يحس.
/// السبب: مفيش حاجة في التطبيق بتطلب من النظام معدل، فالشباك بيقعد على
/// الوضع اللي بدأ بيه.
///
/// المطلوب مش إننا نفرض ١٢٠. المطلوب إن التطبيق يمشي على اللي المستخدم
/// مختاره: موبايله ٦٠ = التطبيق ٦٠، موبايله ١٢٠ = التطبيق ١٢٠. فبنقرا
/// **معدل وضع العرض الحالي** ونطلبه هو نفسه، ومنطلبش حاجة أعلى منه أبدًا.
///
/// ونفس المقاس مقصود كمان: بنطلب وضع بنفس عرض وارتفاع الشاشة الحالية، عشان
/// الشكل ما يتغيّرش ولا يتقص.
///
/// أي فشل (مفيش قناة، مفيش أوضاع، النظام رفض) = التطبيق زي ما هو.
class DisplayMode {
  const DisplayMode(this.id, this.width, this.height, this.rate);

  final int id;
  final int width;
  final int height;
  final double rate;

  static DisplayMode? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final w = raw['w'];
    final h = raw['h'];
    final r = raw['rate'];
    if (id is! int || w is! int || h is! int || r is! num) return null;
    return DisplayMode(id, w, h, r.toDouble());
  }
}

/// الوضع اللي بنطلبه: نفس مقاس الشاشة الحالي ونفس معدله.
///
/// مفيش وضع مطابق (مقاس مختلف، أو معدل مختلف بأكتر من نص هرتز) = null،
/// يعني منطلبش وضع عرض خالص — مش إننا ناخد أقرب حاجة.
///
/// القرار كله هنا، ومتحرس باختبارات من غير جهاز. المهم إن معدل أعلى
/// بنفس المقاس **مش** بيتاخد: التطبيق بيمشي على معدل النظام، مش عليه.
int? pickDisplayModeId(List<DisplayMode> modes, DisplayMode? current) {
  if (current == null || modes.isEmpty) return null;
  const eps = 0.5;
  DisplayMode? best;
  double bestGap = eps;
  for (final m in modes) {
    if (m.width != current.width || m.height != current.height) continue;
    final gap = (m.rate - current.rate).abs();
    if (gap > bestGap) continue;
    if (best == null || gap < bestGap) {
      best = m;
      bestGap = gap;
    }
  }
  return best?.id;
}

/// (554) القناة مع الجسر: قراءة الأوضاع، وطلب معدل وضع العرض الحالي.
class DisplayRefresh {
  static const MethodChannel channel = MethodChannel('mycash/display');

  /// آخر حاجة اتطبقت في الجلسة: `surface` أو `mode`. null = مفيش تغيير.
  static String? applied;

  /// المعدل اللي اتطلب، وهو معدل الشاشة نفسه مش رقم من عندنا.
  static double? appliedRate;

  /// بتقرا معدل الشاشة الحالي وبتطلبه. بترجع الطريق اللي نجح أو null.
  static Future<String?> requestHighRefresh() async {
    try {
      final raw = await channel.invokeMapMethod<String, Object?>('modes');
      if (raw == null) return null;
      final modes = <DisplayMode>[];
      final arr = raw['modes'];
      if (arr is List) {
        for (final e in arr) {
          final m = DisplayMode.fromMap(e);
          if (m != null) modes.add(m);
        }
      }
      final curId = raw['current'];
      DisplayMode? current;
      for (final m in modes) {
        if (m.id == curId) {
          current = m;
          break;
        }
      }
      // معدل الشاشة مش مقروء = منعملش أي حاجة. التخمين أسوأ من الوضع الحالي.
      if (current == null || current.rate <= 0) return null;
      final path = await channel.invokeMethod<String>('apply', {
        'rate': current.rate,
        'id': pickDisplayModeId(modes, current),
      });
      if (path == null || path == 'none') return null;
      applied = path;
      appliedRate = current.rate;
      return path;
    } catch (_) {
      return null;
    }
  }
}
