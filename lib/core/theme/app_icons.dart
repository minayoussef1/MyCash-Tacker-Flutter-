import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'sic_data.dart';

String _hex(Color c) => (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0');

/// (309) بصمة مخصصة: CupertinoIcons مفيهاش بصمة، ورسمها هنا بنفس سُمك خط
/// أيقونات التطبيق (stroke 1.8 على شبكة 24x24) أحسن من أيقونة Material تقيلة
/// جنب أيقونات iOS. مرسومة بـCanvas مش SVG عشان السماكة تتحكم فيها بالظبط.
class FingerprintIcon extends StatelessWidget {
  final double size;
  final Color? color;
  final double stroke;
  const FingerprintIcon({super.key, this.size = 18, this.color, this.stroke = 1.8});

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? const Color(0xFF000000);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _FingerprintPainter(c, stroke)),
    );
  }
}

class _FingerprintPainter extends CustomPainter {
  final Color color;
  final double stroke;
  const _FingerprintPainter(this.color, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset o(double x, double y) => Offset(x * s, y * s);
    void arc(double r, double from, double to) => canvas.drawArc(
        Rect.fromCircle(center: o(12, 14.6), radius: r * s),
        from * math.pi / 180,
        (to - from) * math.pi / 180,
        false,
        p);
    void line(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(o(x1, y1), o(x2, y2), p);

    // أربع قووس متداخلة (البصمة) + ذيول بتنزل لتحت + قوس صغير تحت
    arc(8.6, 180, 360);
    arc(6.2, 180, 360);
    arc(3.8, 180, 360);
    arc(1.5, 180, 360);
    line(3.4, 14.6, 3.4, 17.6);
    line(20.6, 14.6, 20.6, 18.2);
    line(5.8, 14.6, 5.8, 18.6);
    line(18.2, 14.6, 18.2, 17.4);
    line(8.2, 14.6, 8.2, 19.4);
    line(15.8, 14.6, 15.8, 18.2);
    line(10.5, 14.6, 10.5, 19.6);
    line(13.5, 14.6, 13.5, 18.4);
    canvas.drawArc(Rect.fromCircle(center: o(12, 15.4), radius: 5.2 * s),
        math.pi * 0.12, math.pi * 0.76, false, p);
  }

  @override
  bool shouldRepaint(_FingerprintPainter old) => old.color != color || old.stroke != stroke;
}

/// أيقونة SVG بنفس شكل أيقونات التطبيق القديم (SIC): خطوط رفيعة 24x24.

/// (336) عين الموك بالحرف: مسار lucide مرسوم بـSVG بنفس الهندسة (قشرة 24،
/// قوس من 2 لـ22 بارتفاع 7، بؤبؤ r=3، سماكة 2.2، أطراف مدوّرة). مش جليف
/// سيستم — الجليف أتقل وأعرض من رسمة الموك.
class MockEyeIcon extends StatelessWidget {
  final double size;
  final Color color;
  final bool closed;
  const MockEyeIcon({super.key, this.size = 16, required this.color, this.closed = false});

  static const _open = '<svg viewBox="0 0 24 24" fill="none" stroke="C" '
      'stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">'
      '<path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7-10-7-10-7Z"/>'
      '<circle cx="12" cy="12" r="3"/></svg>';

  static const _closed = '<svg viewBox="0 0 24 24" fill="none" stroke="C" '
      'stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">'
      '<path d="M9.88 9.88a3 3 0 1 0 4.24 4.24"/>'
      '<path d="M10.73 5.08A10.43 10.43 0 0 1 12 5c7 0 10 7 10 7a13.16 13.16 0 0 1-1.67 2.68"/>'
      '<path d="M6.61 6.61A13.526 13.526 0 0 0 2 12s3 7 10 7a9.74 9.74 0 0 0 5.39-1.61"/>'
      '<line x1="2" x2="22" y1="2" y2="22"/></svg>';

  @override
  Widget build(BuildContext context) {
    final hex = '#${_hex(color)}';
    final svg = (closed ? _closed : _open).replaceAll('C', hex);
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.string(svg, width: size, height: size),
    );
  }
}


/// (336) شيفرون الموك: مسار مرسوم بسماكة 2.5 على شبكة 24، مش جليف سيستم.
class MockChevron extends StatelessWidget {
  final double size;
  final Color color;
  final bool pointRight;
  const MockChevron({super.key, this.size = 14, required this.color, this.pointRight = false});

  @override
  Widget build(BuildContext context) {
    final hex = '#${_hex(color)}';
    final d = pointRight ? 'm9 18 6-6-6-6' : 'm15 18-6-6 6-6';
    final svg = '<svg viewBox="0 0 24 24" fill="none" stroke="$hex" stroke-width="2.5" '
        'stroke-linecap="round" stroke-linejoin="round"><path d="$d"/></svg>';
    return SizedBox(
        width: size, height: size, child: SvgPicture.string(svg, width: size, height: size));
  }
}

class AppIcon extends StatelessWidget {
  final String? name, raw;
  final bool filled;
  final double size, stroke;
  final Color? color;

  const AppIcon(this.name, {super.key, this.size = 22, this.color, this.stroke = 1.8})
      : raw = null,
        filled = false;

  const AppIcon.raw(this.raw, {super.key, this.size = 22, this.color, this.stroke = 1.8, this.filled = false})
      : name = null;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Colors.black;
    final inner = raw ?? kSic[name] ?? '';
    final op = c.a.toStringAsFixed(2);
    final svg = filled
        ? '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="#${_hex(c)}" fill-opacity="$op">$inner</svg>'
        : '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#${_hex(c)}" stroke-opacity="$op" stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round">$inner</svg>';
    return SvgPicture.string(svg, width: size, height: size);
  }
}

/// أيقونة PNG (قناع) من التطبيق القديم: nav_rep, nav_log, undo, bell, mic
class PngIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  const PngIcon(this.name, {super.key, this.size = 24, this.color});

  @override
  Widget build(BuildContext context) => ImageIcon(
        AssetImage('assets/icons/$name.png'),
        size: size,
        color: color ?? IconTheme.of(context).color,
      );
}

/// (422) شوكة وسكينة مرسومة بالمسارات: Cupertino ماعندهاش رمز أكل.
/// رمز عام مش أصل علامة، فمرسوم هنا مع باقي الرسومات.
/// (465) مضخة بنزين مرسومة بنفس طريقة الشوكة: Cupertino ماعندهاش رمز وقود،
/// والحراس بيمنعوا Material. جسم بحواف مدوّرة، نافذة مقطوعة بـevenodd،
/// وخرطوم ماسك على اليمين.
const kFuelPumpArt = r'<path fill-rule="evenodd" d="M4.7 2h7.2c1 0 1.8.8 1.8 1.8V21.4H2.9V3.8C2.9 2.8 3.7 2 4.7 2Zm1.2 2.6v3.6h5.2V4.6H5.9Z"/>'
    r'<path d="M14.3 4.4h2.2c.6 0 1 .4 1 1v3.2c0 .6-.4 1-1 1h-.9V7.8h.2V6.1h-1.5V4.4Z"/>'
    r'<path d="M19.4 6c.9.4 1.5 1.2 1.5 2.3v8.8c0 1.4-1 2.4-2.4 2.4h-1.6v-1.8h1.4c.4 0 .7-.3.7-.7V9.1c0-.5-.2-.8-.6-1l-.6-.2V6h1.6Z"/>';

const kForkKnifeArt = r'<rect x="5" y="2" width="1.5" height="6.5" rx="0.6"/>'
    r'<rect x="8.25" y="2" width="1.5" height="6.5" rx="0.6"/>'
    r'<rect x="11.5" y="2" width="1.5" height="6.5" rx="0.6"/>'
    r'<path d="M5 8h8v2.4a4 4 0 0 1-8 0z"/>'
    r'<rect x="8.2" y="12.4" width="1.6" height="9.6" rx="0.8"/>'
    r'<path d="M17.6 2c1.7 2.6 2.4 5.4 2.4 8.2v1.2h-2.5V22h-1.9V11.4h-1.2c0-3.1.7-6.6 1.6-9.4z"/>';

