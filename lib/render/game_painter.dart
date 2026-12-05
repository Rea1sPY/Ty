import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/util.dart';
import '../game/engine.dart';
import '../game/models.dart';
import 'draw_utils.dart';
import 'obstacles.dart';
import 'plane.dart';
import 'sky.dart';

/// Draws the whole play field for one [PlayerSim]. The painter repaints on
/// every frame through [repaint] (a ticker-driven notifier).
class GamePainter extends CustomPainter {
  GamePainter({required this.sim, required this.skin, required Listenable repaint}) : super(repaint: repaint);

  final PlayerSim sim;
  final Skin skin;

  bool get _fa => sim.course.config.lang == Lang.fa;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (sim.shake > 0) {
      final k = sim.shake * 9;
      canvas.translate(sin(sim.time * 90) * k, cos(sim.time * 77) * k);
    }

    final boost = clamp01((sim.speed / sim.course.config.diff.baseSpeed - 1) / 0.6);
    drawSky(canvas, size, progress: sim.progress, scroll: sim.dist, time: sim.time, speedFx: boost);
    _lanes(canvas, size);
    _finishLine(canvas, size);
    _obstacles(canvas, size);
    _effects(canvas, size);
    _plane(canvas, size);
    drawNearClouds(canvas, size, progress: sim.progress, scroll: sim.dist);
    _popups(canvas, size);
    canvas.restore();

    if (sim.hitFlash > 0 || sim.errFlash > 0) {
      final red = max(sim.hitFlash * 0.55, sim.errFlash * 0.22);
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = ui.Gradient.radial(Offset(w / 2, h / 2), max(w, h) * 0.75, [
            alpha(C.red, 0),
            alpha(C.red, red),
          ], const [0.55, 1.0]),
      );
    }
  }

  void _lanes(Canvas c, Size s) {
    final line = Paint()
      ..color = alpha(const Color(0xFFFFFFFF), 0.07)
      ..strokeWidth = 1;
    final dash = s.height * 0.035;
    final off = (sim.dist * s.height / 640.0) % (dash * 2);
    for (var i = 1; i < Course.lanes; i++) {
      final x = s.width * i / Course.lanes;
      for (var y = -dash * 2 + off; y < s.height; y += dash * 2) {
        c.drawLine(Offset(x, y), Offset(x, y + dash), line);
      }
    }
    // soft column under the plane
    final px = sim.planeX * s.width;
    c.drawRect(
      Rect.fromLTWH(px - s.width / 10, 0, s.width / 5, s.height),
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, 0), Offset(0, s.height), [
          alpha(skin.accent, 0.0),
          alpha(skin.accent, 0.09),
        ]),
    );
  }

  void _finishLine(Canvas c, Size s) {
    final ahead = sim.course.finishDist - sim.dist;
    if (ahead > PlayerSim.viewAhead + 40 || ahead < -60) return;
    final y = PlayerSim.yOfAhead(ahead) * s.height;
    const rows = 2;
    final cell = s.width / 20;
    for (var r = 0; r < rows; r++) {
      for (var i = 0; i < 20; i++) {
        final dark = (i + r) % 2 == 0;
        c.drawRect(
          Rect.fromLTWH(i * cell, y + r * cell - cell, cell, cell),
          Paint()..color = alpha(dark ? const Color(0xFF101828) : const Color(0xFFFFFFFF), 0.9),
        );
      }
    }
    c.drawRect(
      Rect.fromLTWH(0, y - cell * 2.2, s.width, cell * 3.4),
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, y - cell * 2.2), Offset(0, y + cell * 1.2), [
          alpha(C.amber, 0),
          alpha(C.amber, 0.22),
          alpha(C.amber, 0),
        ], const [0.0, 0.5, 1.0]),
    );
  }

  void _obstacles(Canvas c, Size s) {
    final laneW = s.width / Course.lanes;
    final r = laneW * 0.3;
    final list = <ObstacleState>[];
    for (final o in sim.obstacles) {
      if (!o.alive) continue;
      final ahead = sim.aheadOf(o);
      if (ahead > PlayerSim.viewAhead + 60 || ahead < -40) continue;
      list.add(o);
    }
    list.sort((a, b) => sim.aheadOf(b).compareTo(sim.aheadOf(a)));
    for (final o in list) {
      final ahead = sim.aheadOf(o);
      final x = PlayerSim.xOfLane(o.spec.lane) * s.width;
      final y = PlayerSim.yOfAhead(ahead) * s.height;
      final fadeIn = smooth(PlayerSim.viewAhead + 60, PlayerSim.viewAhead - 40, ahead);
      final danger = 1 - smooth(60, 260, ahead);
      drawObstacle(c, Offset(x, y), r, o.spec.kind, sim.time, o.spec.index * 17 + 3,
          danger: danger, opacity: fadeIn * (o.targeted ? 0.85 : 1));
    }
    for (final o in list) {
      if (o.targeted) continue;
      final ahead = sim.aheadOf(o);
      final x = PlayerSim.xOfLane(o.spec.lane) * s.width;
      final y = PlayerSim.yOfAhead(ahead) * s.height;
      _label(c, s, o, Offset(x, y + r * 1.25), ahead);
    }
  }

  void _label(Canvas c, Size s, ObstacleState o, Offset at, double ahead) {
    final word = o.spec.word;
    final locked = sim.lockedIndex == o.spec.index;
    final typed = locked ? sim.typed : 0;
    final fs = max(13.0, s.width / Course.lanes * 0.24);
    final base = ts(fs, w: FontWeight.w700);
    final tp = TextPainter(
      text: TextSpan(style: base, children: [
        TextSpan(text: word.substring(0, typed), style: base.copyWith(color: C.green)),
        TextSpan(text: word.substring(typed), style: base.copyWith(color: const Color(0xFFFFFFFF))),
      ]),
      textDirection: _fa ? TextDirection.rtl : TextDirection.ltr,
    )..layout();
    final padX = fs * 0.55;
    final padY = fs * 0.22;
    final rect = Rect.fromCenter(center: at, width: tp.width + padX * 2, height: tp.height + padY * 2);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(fs * 0.6));
    final warn = ahead < 170;
    final blink = warn && sin(sim.time * 14) > 0;
    Color border = alpha(const Color(0xFFFFFFFF), 0.28);
    if (locked) border = C.cyan;
    if (warn) border = blink ? C.red : C.amber;
    if (locked) {
      c.drawRRect(rr.inflate(3), Paint()
        ..color = alpha(C.cyan, 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    }
    c.drawRRect(rr, Paint()..color = alpha(const Color(0xFF050A1C), locked ? 0.9 : 0.72));
    c.drawRRect(rr, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = locked ? 2 : 1.2
      ..color = border);
    tp.paint(c, Offset(rect.left + padX, rect.top + padY));
  }

  void _effects(Canvas c, Size s) {
    for (final r in sim.rings) {
      final t = r.age / 0.45;
      c.drawCircle(
        Offset(r.x * s.width, r.y * s.height),
        r.max * s.width * t,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - t) + 0.5
          ..color = alpha(const Color(0xFFFFE9B0), 0.8 * (1 - t)),
      );
    }
    for (final p in sim.particles) {
      final t = p.life / p.max;
      final pos = Offset(p.x * s.width, p.y * s.height);
      if (p.kind == 0) {
        final col = p.color == 0 ? const Color(0xFFFF9A3C) : (p.color == 1 ? const Color(0xFFFFF2C2) : const Color(0xFF7CEBFF));
        c.drawCircle(pos, p.size * s.width * (1 - t * 0.6), Paint()..color = alpha(col, 1 - t));
      } else {
        c.drawCircle(
          pos,
          p.size * s.width * (1 + t * 1.8),
          Paint()
            ..color = alpha(const Color(0xFF8A93A8), 0.32 * (1 - t))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }
    }
    for (final m in sim.missiles) {
      final pos = Offset(m.x * s.width, m.y * s.height);
      c.drawCircle(pos, s.width * 0.03, Paint()
        ..color = alpha(skin.accent, 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      c.drawCircle(pos, s.width * 0.011, Paint()..color = const Color(0xFFFFFFFF));
    }
  }

  void _plane(Canvas c, Size s) {
    if (sim.state == RunState.crashed) return;
    final u = s.width / Course.lanes * 0.42;
    final x = sim.planeX * s.width;
    final y = PlayerSim.planeY * s.height;
    final thrust = clamp01(sim.speed / 280);
    final bob = sin(sim.time * 3) * u * 0.04;
    drawPlane(c, Offset(x, y + bob), u, skin, tilt: sim.tilt, thrust: thrust, time: sim.time);
    if (sim.state == RunState.running || sim.state == RunState.countdown) {
      c.drawCircle(Offset(x, y), u * 1.5, Paint()
        ..shader = ui.Gradient.radial(Offset(x, y), u * 1.5, [alpha(skin.accent, 0.1 + 0.08 * thrust), alpha(skin.accent, 0)]));
    }
  }

  void _popups(Canvas c, Size s) {
    for (final p in sim.popups) {
      final t = p.age / 0.9;
      final style = ts(max(14.0, s.width * 0.05), w: FontWeight.w800, color: alpha(p.good ? C.amber : C.red, 1 - t * t));
      final tp = TextPainter(text: TextSpan(text: p.text, style: style), textDirection: TextDirection.rtl)..layout();
      tp.paint(c, Offset(p.x * s.width - tp.width / 2, p.y * s.height));
    }
  }

  @override
  bool shouldRepaint(covariant GamePainter old) => true;
}
