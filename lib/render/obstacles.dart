import 'dart:math';
import 'dart:ui';

import 'draw_utils.dart';

/// Draws one obstacle centred at [p] with radius [r]. [danger] is 0..1 and
/// grows as it nears the plane (adds a warning glow).
void drawObstacle(Canvas c, Offset p, double r, int kind, double t, int seed, {double danger = 0, double opacity = 1}) {
  if (danger > 0.01) {
    c.drawCircle(
      p,
      r * (1.5 + 0.2 * sin(t * 8)),
      Paint()
        ..shader = Gradient.radial(p, r * 1.7, [
          alpha(const Color(0xFFFF3B30), 0.38 * danger * opacity),
          alpha(const Color(0xFFFF3B30), 0.0),
        ]),
    );
  }
  switch (kind) {
    case 0:
      _asteroid(c, p, r, t, seed, opacity);
    case 1:
      _mine(c, p, r, t, opacity);
    case 2:
      _drone(c, p, r, t, opacity);
    default:
      _storm(c, p, r, t, seed, opacity);
  }
}

void _asteroid(Canvas c, Offset p, double r, double t, int seed, double o) {
  final n = 11;
  final rot = t * (0.3 + hash01(seed) * 0.5) + seed;
  final pts = <Offset>[
    for (var i = 0; i < n; i++) polar(p, r * (0.78 + 0.28 * hash01(seed * 31 + i)), rot + i * 2 * pi / n),
  ];
  final path = polygon(pts);
  c.drawPath(
    path,
    Paint()
      ..shader = Gradient.radial(Offset(p.dx - r * 0.3, p.dy - r * 0.35), r * 1.5, [
        alpha(const Color(0xFFC9B29A), o),
        alpha(const Color(0xFF75604F), o),
        alpha(const Color(0xFF30271F), o),
      ], const [0.0, 0.55, 1.0]),
  );
  c.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.0, r * 0.06)
      ..color = alpha(const Color(0xFF1B1511), 0.55 * o),
  );
  for (var i = 0; i < 3; i++) {
    final a = rot + hash01(seed + i * 7) * 6.28;
    final cp = polar(p, r * (0.15 + 0.35 * hash01(seed + i * 13)), a);
    final cr = r * (0.12 + 0.1 * hash01(seed + i * 3));
    c.drawCircle(cp, cr, Paint()..color = alpha(const Color(0xFF3A2E25), 0.7 * o));
    c.drawCircle(Offset(cp.dx - cr * 0.15, cp.dy - cr * 0.15), cr * 0.75, Paint()..color = alpha(const Color(0xFF55443A), 0.7 * o));
  }
}

void _mine(Canvas c, Offset p, double r, double t, double o) {
  final spike = Paint()..color = alpha(const Color(0xFF5A647C), o);
  for (var i = 0; i < 8; i++) {
    final a = i * pi / 4 + t * 0.4;
    final tri = polygon([
      polar(p, r * 1.2, a),
      polar(p, r * 0.8, a - 0.22),
      polar(p, r * 0.8, a + 0.22),
    ]);
    c.drawPath(tri, spike);
  }
  c.drawCircle(
    p,
    r * 0.85,
    Paint()
      ..shader = Gradient.radial(Offset(p.dx - r * 0.3, p.dy - r * 0.3), r * 1.3, [
        alpha(const Color(0xFF9AA4BA), o),
        alpha(const Color(0xFF3B4254), o),
        alpha(const Color(0xFF151923), o),
      ], const [0.0, 0.5, 1.0]),
  );
  final pulse = 0.5 + 0.5 * sin(t * 6);
  c.drawCircle(p, r * 0.34, Paint()..color = alpha(const Color(0xFFFF2D44), (0.35 + 0.65 * pulse) * o));
  c.drawCircle(
    p,
    r * 0.6,
    Paint()
      ..shader = Gradient.radial(p, r * 0.6, [alpha(const Color(0xFFFF2D44), 0.35 * pulse * o), alpha(const Color(0xFFFF2D44), 0)]),
  );
}

void _drone(Canvas c, Offset p, double r, double t, double o) {
  final arm = Paint()
    ..color = alpha(const Color(0xFF39425A), o)
    ..strokeWidth = r * 0.16
    ..strokeCap = StrokeCap.round;
  for (final s in const [Offset(1, 1), Offset(-1, 1), Offset(1, -1), Offset(-1, -1)]) {
    final end = Offset(p.dx + s.dx * r * 0.95, p.dy + s.dy * r * 0.7);
    c.drawLine(p, end, arm);
    c.drawCircle(end, r * 0.36, Paint()..color = alpha(const Color(0xFF9FD8FF), 0.22 * o));
    final a = t * 30 + s.dx * 2;
    c.drawLine(polar(end, r * 0.36, a), polar(end, r * 0.36, a + pi), Paint()
      ..color = alpha(const Color(0xFFE6F6FF), 0.7 * o)
      ..strokeWidth = r * 0.05);
    c.drawLine(polar(end, r * 0.36, a + pi / 2), polar(end, r * 0.36, a + 3 * pi / 2), Paint()
      ..color = alpha(const Color(0xFFE6F6FF), 0.7 * o)
      ..strokeWidth = r * 0.05);
  }
  final body = RRect.fromRectAndRadius(Rect.fromCenter(center: p, width: r * 1.1, height: r * 0.85), Radius.circular(r * 0.3));
  c.drawRRect(
    body,
    Paint()
      ..shader = Gradient.linear(body.outerRect.topLeft, body.outerRect.bottomRight, [
        alpha(const Color(0xFF59647F), o),
        alpha(const Color(0xFF1C2233), o),
      ]),
  );
  final eye = 0.6 + 0.4 * sin(t * 5);
  c.drawCircle(p, r * 0.2, Paint()..color = alpha(const Color(0xFF22D8FF), eye * o));
  c.drawCircle(
    p,
    r * 0.45,
    Paint()
      ..shader = Gradient.radial(p, r * 0.45, [alpha(const Color(0xFF22D8FF), 0.3 * eye * o), alpha(const Color(0xFF22D8FF), 0)]),
  );
}

void _storm(Canvas c, Offset p, double r, double t, int seed, double o) {
  final puffs = [
    Offset(-0.55, 0.15),
    Offset(-0.2, -0.25),
    Offset(0.25, -0.2),
    Offset(0.6, 0.12),
    Offset(0.0, 0.2),
  ];
  for (var i = 0; i < puffs.length; i++) {
    final q = Offset(p.dx + puffs[i].dx * r, p.dy + puffs[i].dy * r + sin(t * 1.5 + i) * r * 0.03);
    final pr = r * (0.5 + 0.1 * (i % 2));
    c.drawCircle(
      q,
      pr,
      Paint()
        ..shader = Gradient.radial(Offset(q.dx - pr * 0.2, q.dy - pr * 0.3), pr * 1.2, [
          alpha(const Color(0xFF8C97B8), o),
          alpha(const Color(0xFF3F4766), o),
          alpha(const Color(0xFF232944), o),
        ], const [0.0, 0.6, 1.0]),
    );
  }
  if (sin(t * 3 + seed) > 0.8) {
    final bolt = polygon([
      Offset(p.dx + r * 0.05, p.dy - r * 0.1),
      Offset(p.dx - r * 0.15, p.dy + r * 0.3),
      Offset(p.dx, p.dy + r * 0.3),
      Offset(p.dx - r * 0.2, p.dy + r * 0.8),
      Offset(p.dx + r * 0.25, p.dy + r * 0.2),
      Offset(p.dx + r * 0.08, p.dy + r * 0.2),
    ]);
    c.drawPath(bolt, Paint()
      ..color = alpha(const Color(0xFFFFE066), o)
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2));
  }
}
