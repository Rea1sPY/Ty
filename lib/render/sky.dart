import 'dart:math';
import 'dart:ui';

import 'draw_utils.dart';

const _skyTop = [Color(0xFF2B6CC4), Color(0xFF5B3A8C), Color(0xFF040616)];
const _skyBottom = [Color(0xFFA6DBFF), Color(0xFFFF9A62), Color(0xFF1A2260)];

Color _pal(List<Color> pal, double p) {
  if (p < 0.5) return Color.lerp(pal[0], pal[1], p / 0.5)!;
  return Color.lerp(pal[1], pal[2], (p - 0.5) / 0.5)!;
}

/// Sky, stars, sun or moon, and parallax clouds. [progress] 0..1 moves from
/// morning through sunset to night. [scroll] is the distance flown.
void drawSky(Canvas c, Size s, {required double progress, required double scroll, required double time, double speedFx = 0}) {
  final top = _pal(_skyTop, progress);
  final bottom = _pal(_skyBottom, progress);
  c.drawRect(
    Offset.zero & s,
    Paint()..shader = Gradient.linear(Offset.zero, Offset(0, s.height), [top, bottom]),
  );

  // stars
  final night = smooth(0.5, 0.95, progress);
  if (night > 0) {
    final sp = Paint();
    for (var i = 0; i < 70; i++) {
      final x = hash01(i * 3 + 1) * s.width;
      final y = hash01(i * 3 + 2) * s.height * 0.8;
      final tw = 0.55 + 0.45 * sin(time * (1 + hash01(i) * 2) + i);
      sp.color = alpha(const Color(0xFFFFFFFF), night * tw * (0.3 + 0.7 * hash01(i * 5)));
      c.drawCircle(Offset(x, y), 0.6 + hash01(i * 7) * 1.1, sp);
    }
  }

  // sun / moon
  final bodyPos = Offset(s.width * 0.78, s.height * (0.14 + 0.1 * smooth(0.0, 0.5, progress)));
  if (progress < 0.75) {
    final sun = alpha(Color.lerp(const Color(0xFFFFF2B0), const Color(0xFFFF8A4B), smooth(0.2, 0.6, progress))!, 1 - smooth(0.55, 0.75, progress));
    c.drawCircle(bodyPos, s.width * 0.2, Paint()..shader = Gradient.radial(bodyPos, s.width * 0.2, [alpha(sun, 0.55), alpha(sun, 0)]));
    c.drawCircle(bodyPos, s.width * 0.05, Paint()..color = sun);
  }
  if (progress > 0.6) {
    final m = smooth(0.6, 0.95, progress);
    c.drawCircle(bodyPos, s.width * 0.16, Paint()..shader = Gradient.radial(bodyPos, s.width * 0.16, [alpha(const Color(0xFFBFD4FF), 0.25 * m), alpha(const Color(0xFFBFD4FF), 0)]));
    c.drawCircle(bodyPos, s.width * 0.045, Paint()..color = alpha(const Color(0xFFF1F5FF), m));
    c.drawCircle(Offset(bodyPos.dx + s.width * 0.012, bodyPos.dy - s.width * 0.01), s.width * 0.01, Paint()..color = alpha(const Color(0xFFC9D4F0), 0.7 * m));
  }

  _clouds(c, s, progress, scroll, 0);
  if (speedFx > 0.02) _speedLines(c, s, scroll, time, speedFx);
}

/// Cloud layer drawn on top of the action (very light).
void drawNearClouds(Canvas c, Size s, {required double progress, required double scroll}) => _clouds(c, s, progress, scroll, 2);

Color _cloudTint(double progress) {
  final day = const Color(0xFFFFFFFF);
  final dusk = const Color(0xFFFFC9A8);
  final dark = const Color(0xFF6A78B8);
  return progress < 0.5 ? Color.lerp(day, dusk, progress / 0.5)! : Color.lerp(dusk, dark, (progress - 0.5) / 0.5)!;
}

void _clouds(Canvas c, Size s, double progress, double scroll, int fromLayer) {
  final tint = _cloudTint(progress);
  const rate = [0.22, 0.45, 1.5];
  const count = [7, 6, 3];
  const baseAlpha = [0.16, 0.22, 0.09];
  for (var layer = fromLayer; layer < (fromLayer == 2 ? 3 : 2); layer++) {
    final span = s.height * 1.4;
    final off = scroll * rate[layer] * s.height / 640.0;
    for (var i = 0; i < count[layer]; i++) {
      final seed = layer * 100 + i;
      final x = hash01(seed * 5 + 1) * s.width;
      final y0 = hash01(seed * 5 + 2) * span;
      final y = ((y0 + off) % span) - s.height * 0.2;
      final r = s.width * (0.11 + 0.1 * hash01(seed * 5 + 3)) * (1 + layer * 0.35);
      final paint = Paint()
        ..color = alpha(tint, baseAlpha[layer])
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.28);
      c.drawCircle(Offset(x, y), r, paint);
      c.drawCircle(Offset(x - r * 0.9, y + r * 0.22), r * 0.7, paint);
      c.drawCircle(Offset(x + r * 0.95, y + r * 0.18), r * 0.78, paint);
      c.drawCircle(Offset(x + r * 0.2, y - r * 0.35), r * 0.65, paint);
    }
  }
}

void _speedLines(Canvas c, Size s, double scroll, double time, double fx) {
  final p = Paint()
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 1.4;
  for (var i = 0; i < 16; i++) {
    final x = hash01(i * 11 + 4) * s.width;
    final speed = 1.6 + hash01(i * 3) * 2.2;
    final y = ((hash01(i * 7) * s.height * 1.4) + time * s.height * speed) % (s.height * 1.4) - s.height * 0.2;
    final len = s.height * (0.05 + 0.08 * hash01(i * 13)) * (0.6 + fx);
    p.color = alpha(const Color(0xFFFFFFFF), 0.12 * fx);
    c.drawLine(Offset(x, y), Offset(x, y + len), p);
  }
}
