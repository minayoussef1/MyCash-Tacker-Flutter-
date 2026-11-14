import 'package:flutter/material.dart';

/// بيقرا ألوان CSS المحفوظة في النسخة القديمة (#rrggbb أو #rrggbbaa).
Color? parseCssColor(String s) {
  final m = RegExp(r'#([0-9a-fA-F]{6})([0-9a-fA-F]{2})?').firstMatch(s);
  if (m == null) return null;
  final rgb = m.group(1)!;
  final aa = m.group(2) ?? 'FF';
  return Color(int.parse('$aa$rgb', radix: 16));
}

/// linear-gradient(135deg,#a,#b) -> [a, b]
List<Color>? parseCssGradient(String s) {
  final cs = [
    for (final m in RegExp(r'#[0-9a-fA-F]{6,8}').allMatches(s))
      parseCssColor(m.group(0)!)
  ].whereType<Color>().toList();
  return cs.length >= 2 ? cs.take(2).toList() : null;
}

String _hex(String h) => h.startsWith('#') ? h : '#$h';

/// "#3b82f6" أو "3b82f6" -> "#3b82f6" (أو null لو غلط)
String? normalizeHex(String s) {
  final t = s.trim();
  return RegExp(r'^#?[0-9a-fA-F]{6}$').hasMatch(t) ? _hex(t).toLowerCase() : null;
}

String cssGradientOf(String hex) => 'linear-gradient(135deg,$hex,${hex}aa)';
