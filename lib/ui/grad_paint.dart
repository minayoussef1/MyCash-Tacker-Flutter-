// (547) تدرّج بشيدر متخزّن: الشيدر بيتبنى مرة واحدة لكل (مقاس، اتجاه) وبيتعاد
// استعماله. الرسم نفسه على نفس المستطيل بنفس الشيدر، فالبكسلات ما بتتغيّرش.
import 'package:flutter/material.dart';

class ShaderRectPainter extends CustomPainter {
  final String tag;
  final Gradient gradient;

  /// لما سويتش القياس «بدون تدرجات» شغال: لون مصمت بدل الشيدر.
  final Color? solid;

  /// اتجاه النص للتدرّجات الاتجاهية (AlignmentDirectional).
  final TextDirection textDirection;

  const ShaderRectPainter(
    this.tag, {
    required this.gradient,
    this.solid,
    this.textDirection = TextDirection.rtl,
  });

  /// عدّاد رسم لكل tag — بيتقرا في التِستات عشان نعرف إذا كانت الطبقة
  /// بتتعاد كل فريم ولا لأ.
  static final Map<String, int> paints = <String, int>{};

  static final Map<String, Shader> _cache = <String, Shader>{};

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    paints[tag] = (paints[tag] ?? 0) + 1;
    final s = solid;
    if (s != null) {
      canvas.drawRect(Offset.zero & size, Paint()..color = s);
      return;
    }
    final key = '$tag|${size.width.toStringAsFixed(2)}x'
        '${size.height.toStringAsFixed(2)}|${textDirection.name}';
    if (_cache.length > 64) _cache.clear();
    final shader = _cache[key] ??=
        gradient.createShader(Offset.zero & size, textDirection: textDirection);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(ShaderRectPainter old) =>
      old.tag != tag || old.solid != solid;
}
