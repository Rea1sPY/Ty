import 'dart:math';
import 'dart:ui';

import '../game/models.dart';
import 'draw_utils.dart';

/// Draws a top-down fighter plane, nose up. [u] is half the wingspan in pixels.
void drawPlane(
  Canvas c,
  Offset at,
  double u,
  Skin skin, {
  double tilt = 0,
  double thrust = 0.6,
  double time = 0,
  double opacity = 1,
  bool shadow = true,
}) {
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(tilt);

  Path mirror(List<Offset> pts) {
    final p = Path();
    p.moveTo(pts.first.dx * u, pts.first.dy * u);
    for (var i = 1; i < pts.length; i++) {
      p.lineTo(pts[i].dx * u, pts[i].dy * u);
    }
    return p..close();
  }

  final wingR = [const Offset(0.12, -0.2), const Offset(1.05, 0.5), const Offset(1.0, 0.74), const Offset(0.12, 0.36)];
  final wingL = [for (final p in wingR) Offset(-p.dx, p.dy)];
  final tailR = [const Offset(0.1, 0.62), const Offset(0.52, 0.98), const Offset(0.47, 1.1), const Offset(0.08, 0.94)];
  final tailL = [for (final p in tailR) Offset(-p.dx, p.dy)];

  final fus = Path()
    ..moveTo(0, -1.2 * u)
    ..cubicTo(0.17 * u, -0.9 * u, 0.18 * u, -0.3 * u, 0.14 * u, 0.7 * u)
    ..lineTo(0.08 * u, 1.04 * u)
    ..lineTo(-0.08 * u, 1.04 * u)
    ..lineTo(-0.14 * u, 0.7 * u)
    ..cubicTo(-0.18 * u, -0.3 * u, -0.17 * u, -0.9 * u, 0, -1.2 * u)
    ..close();

  if (shadow) {
    c.save();
    c.translate(0.22 * u, 0.34 * u);
    final sp = Path()
      ..addPath(fus, Offset.zero)
      ..addPath(mirror(wingR), Offset.zero)
      ..addPath(mirror(wingL), Offset.zero)
      ..addPath(mirror(tailR), Offset.zero)
      ..addPath(mirror(tailL), Offset.zero);
    c.drawPath(
      sp,
      Paint()
        ..color = alpha(const Color(0xFF000000), 0.22 * opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * 0.14),
    );
    c.restore();
  }

  // exhaust
  final flick = 0.85 + 0.15 * sin(time * 40) + 0.1 * sin(time * 71);
  final fl = (0.35 + 0.75 * thrust) * flick;
  for (final dx in const [-0.45, 0.45, 0.0]) {
    final isCenter = dx == 0.0;
    final x = dx * u;
    final y0 = (isCenter ? 1.0 : 0.3) * u;
    final len = (isCenter ? 0.9 : 0.55) * u * fl;
    final w = (isCenter ? 0.09 : 0.07) * u;
    final flame = Path()
      ..moveTo(x - w, y0)
      ..quadraticBezierTo(x - w * 0.6, y0 + len * 0.6, x, y0 + len)
      ..quadraticBezierTo(x + w * 0.6, y0 + len * 0.6, x + w, y0)
      ..close();
    c.drawPath(
      flame,
      Paint()
        ..shader = Gradient.linear(Offset(x, y0), Offset(x, y0 + len), [
          alpha(const Color(0xFFFFFFFF), 0.95 * opacity),
          alpha(skin.accent, 0.85 * opacity),
          alpha(const Color(0xFFFF7A1A), 0.0),
        ], const [0.0, 0.35, 1.0]),
    );
  }

  // wings and tail
  final wingRect = Rect.fromLTRB(-1.05 * u, -0.2 * u, 1.05 * u, 0.74 * u);
  final wingPaint = Paint()
    ..shader = Gradient.linear(wingRect.topCenter, wingRect.bottomCenter, [
      alpha(shade(skin.wing, 0.12), opacity),
      alpha(shade(skin.wing, -0.12), opacity),
    ]);
  final edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.0, u * 0.03)
    ..color = alpha(const Color(0xFF000000), 0.35 * opacity);
  for (final pts in [wingR, wingL, tailR, tailL]) {
    final p = mirror(pts);
    c.drawPath(p, wingPaint);
    c.drawPath(p, edge);
  }
  // wing stripes
  final stripe = Paint()
    ..color = alpha(skin.accent, 0.9 * opacity)
    ..style = PaintingStyle.stroke
    ..strokeWidth = u * 0.05
    ..strokeCap = StrokeCap.round;
  c.drawLine(Offset(0.3 * u, 0.05 * u), Offset(0.92 * u, 0.5 * u), stripe);
  c.drawLine(Offset(-0.3 * u, 0.05 * u), Offset(-0.92 * u, 0.5 * u), stripe);

  // engines
  for (final dx in const [-0.45, 0.45]) {
    c.drawCircle(Offset(dx * u, 0.2 * u), 0.085 * u, Paint()..color = alpha(const Color(0xFF1B2233), opacity));
    c.drawCircle(Offset(dx * u, 0.2 * u), 0.05 * u, Paint()..color = alpha(skin.accent, 0.9 * opacity));
  }

  // fuselage
  final fusRect = Rect.fromLTRB(-0.18 * u, -1.2 * u, 0.18 * u, 1.04 * u);
  c.drawPath(
    fus,
    Paint()
      ..shader = Gradient.linear(fusRect.centerLeft, fusRect.centerRight, [
        alpha(shade(skin.body, -0.18), opacity),
        alpha(skin.body, opacity),
        alpha(shade(skin.body, -0.18), opacity),
      ], const [0.0, 0.5, 1.0]),
  );
  c.drawPath(fus, edge);
  // nose cone and fin stripe
  c.drawLine(Offset(0, -0.15 * u), Offset(0, 0.9 * u), Paint()
    ..color = alpha(skin.wing, 0.8 * opacity)
    ..strokeWidth = u * 0.045);

  // cockpit
  final cockpit = Rect.fromCenter(center: Offset(0, -0.55 * u), width: 0.17 * u, height: 0.42 * u);
  c.drawOval(
    cockpit,
    Paint()
      ..shader = Gradient.linear(cockpit.topLeft, cockpit.bottomRight, [
        alpha(const Color(0xFF9BE7FF), opacity),
        alpha(const Color(0xFF1B4F8F), opacity),
      ]),
  );
  c.drawOval(
    Rect.fromCenter(center: Offset(-0.025 * u, -0.64 * u), width: 0.05 * u, height: 0.16 * u),
    Paint()..color = alpha(const Color(0xFFFFFFFF), 0.65 * opacity),
  );

  // navigation lights
  final blink = sin(time * 8) > 0 ? 1.0 : 0.25;
  c.drawCircle(Offset(1.0 * u, 0.62 * u), 0.04 * u, Paint()..color = alpha(const Color(0xFFFF3B3B), blink * opacity));
  c.drawCircle(Offset(-1.0 * u, 0.62 * u), 0.04 * u, Paint()..color = alpha(const Color(0xFF3BFF7A), blink * opacity));
  c.restore();
}
