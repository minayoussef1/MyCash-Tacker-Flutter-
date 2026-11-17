import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'sic_data.dart';

String _hex(Color c) => (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0');

/// أيقونة SVG بنفس شكل أيقونات التطبيق القديم (SIC): خطوط رفيعة 24x24.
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
