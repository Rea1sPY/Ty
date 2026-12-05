import 'dart:math';
import 'dart:ui';

import 'package:flutter/painting.dart' show HSLColor;

Color shade(Color c, double amt) {
  final h = HSLColor.fromColor(c);
  return h.withLightness((h.lightness + amt).clamp(0.0, 1.0).toDouble()).toColor();
}

Color alpha(Color c, double a) => c.withAlpha((a * 255).round().clamp(0, 255).toInt());

double smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0).toDouble();
  return t * t * (3 - 2 * t);
}

/// Stable pseudo-random value in 0..1 from an integer.
double hash01(int n) {
  var x = (n * 374761393 + 668265263) & 0x7fffffff;
  x = ((x ^ (x >> 13)) * 1274126177) & 0x7fffffff;
  return (x & 0xffff) / 65535.0;
}

Path polygon(List<Offset> pts) {
  final p = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 1; i < pts.length; i++) {
    p.lineTo(pts[i].dx, pts[i].dy);
  }
  return p..close();
}

Offset polar(Offset c, double r, double a) => Offset(c.dx + cos(a) * r, c.dy + sin(a) * r);
