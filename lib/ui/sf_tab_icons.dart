import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// (499) أيقونات تاب بار مرسومة vector على شبكة SF الحقيقية (٢٤×٢٤).
///
/// السبب: أيقونات الدوك القديمة كانت mix بين PNG نقطي وvector مكتوب بالإيد،
/// فوزنها البصري مختلف عن SF Symbols. الأربعة هنا مرسومة على نفس الشبكة
/// بنفس المنطق: البيت والترس «تقيلين» (سيلويت مقفول)، الرسم والمستند أخف.
enum SfTab { home, chart, doc, gear }

class SfTabIcon extends StatelessWidget {
  final SfTab kind;
  final double size;
  final Color color;
  const SfTabIcon(this.kind, {super.key, this.size = 25, required this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _SfPainter(kind, color)),
      );
}

class _SfPainter extends CustomPainter {
  final SfTab kind;
  final Color color;
  _SfPainter(this.kind, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final s = size.width / 24.0; // شبكة ٢٤
    canvas.save();
    canvas.scale(s);
    switch (kind) {
      case SfTab.home:
        canvas.drawPath(_house(), p);
        break;
      case SfTab.chart:
        canvas.drawPath(_chart(), p);
        break;
      case SfTab.doc:
        canvas.drawPath(_doc(), p);
        break;
      case SfTab.gear:
        canvas.drawPath(_gear(), p);
        break;
    }
    canvas.restore();
  }

  /// house.fill: سيلويت مقفول من غير باب — سقف + جسم بزوايا سفلية مدوّرة.
  Path _house() => Path()
    ..moveTo(12, 2.2)
    ..lineTo(22.2, 10.4)
    ..lineTo(22.2, 11.9)
    ..lineTo(20.2, 11.9)
    ..lineTo(20.2, 19.6)
    ..arcToPoint(const Offset(17.9, 21.9), radius: const Radius.circular(2.3))
    ..lineTo(6.1, 21.9)
    ..arcToPoint(const Offset(3.8, 19.6), radius: const Radius.circular(2.3))
    ..lineTo(3.8, 11.9)
    ..lineTo(1.8, 11.9)
    ..lineTo(1.8, 10.4)
    ..close();

  /// chart.bar.fill: تلات أعمدة متساوية العرض، أطوالهم بتزيد من الشمال
  /// لليمين، وأطرافهم العليا مستديرة بشكل خفيف.
  Path _chart() {
    final path = Path();
    const w = 4.6, r = 1.1;
    final xs = [2.9, 9.7, 16.5];
    final tops = [12.6, 7.9, 3.2];
    for (var i = 0; i < 3; i++) {
      final x = xs[i], top = tops[i];
      path
        ..moveTo(x, top + r)
        ..quadraticBezierTo(x, top, x + r, top)
        ..lineTo(x + w - r, top)
        ..quadraticBezierTo(x + w, top, x + w, top + r)
        ..lineTo(x + w, 21.2)
        ..lineTo(x, 21.2)
        ..close();
    }
    return path;
  }

  /// doc.text.fill: ورقة بطيّة في الركن العلوي، وتلات سطور أفقية مستديرة
  /// الطرف محفورة في النص السفلي (الخطوط فاضية = بتاخد لون الخلفية زي SF).
  Path _doc() {
    final page = Path()
      ..moveTo(6.2, 2.6)
      ..lineTo(14.2, 2.6)
      ..lineTo(19.2, 7.6)
      ..lineTo(19.2, 20.2)
      ..arcToPoint(const Offset(17.4, 22), radius: const Radius.circular(1.8))
      ..lineTo(8.0, 22)
      ..arcToPoint(const Offset(6.2, 20.2), radius: const Radius.circular(1.8))
      ..close();
    // الطيّة جزء من السيلويت نفسه: الحد العلوي مايل من (١٤٫٢,٢٫٦) لـ
    // (١٩٫٢,٧٫٦) — مفيش قطع زيادة، ده شكل doc.text.fill.
    var out = page;
    // تلات سطور: عرض ٨٫٢، ارتفاع ١٫٥، نص قطر ٠٫٧٥.
    for (final y in [12.4, 15.6, 18.8]) {
      final line = Path()
        ..addRRect(RRect.fromLTRBR(
            8.4, y, 16.8, y + 1.5, const Radius.circular(0.75)));
      out = Path.combine(PathOperation.difference, out, line);
    }
    return out;
  }

  /// gearshape.fill: المحيط نفسه متموّج (سنين شبه منحرفة مندمجة في الدايرة)،
  /// مش دايرة بأسنان مستطيلة ملزوقة برّاها. الفتحة الوسطى ٣٫١.
  Path _gear() {
    const cx = 12.0, cy = 12.0, teeth = 8;
    const inner = 7.6; // نصف قطر الدايرة بين السنين
    const rise = 2.5; // ارتفاع السن فوق الدايرة
    const hole = 3.1;
    final outline = Path();
    const steps = 360;
    for (var i = 0; i <= steps; i++) {
      final a = (2 * math.pi / steps) * i - math.pi / 2;
      // بروفايل ناعم: قمة السن مسطّحة شوية، والقاع مندمج في الدايرة.
      final k = 0.5 + 0.5 * math.cos(teeth * a);
      final bump = math.pow(k, 1.35).toDouble();
      final r = inner + rise * bump;
      final x = cx + r * math.cos(a);
      final y = cy + r * math.sin(a);
      if (i == 0) {
        outline.moveTo(x, y);
      } else {
        outline.lineTo(x, y);
      }
    }
    outline.close();
    return Path.combine(
        PathOperation.difference,
        outline,
        Path()
          ..addOval(
              Rect.fromCircle(center: const Offset(cx, cy), radius: hole)));
  }

  @override
  bool shouldRepaint(covariant _SfPainter old) => old.kind != kind || old.color != color;
}
