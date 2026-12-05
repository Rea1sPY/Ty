import 'dart:math';

import '../core/util.dart';
import 'models.dart';
import 'words.dart';

/// One obstacle of the course. Everything here is decided by the seed, so
/// every phone in a race sees the same words in the same lanes.
class ObstacleSpec {
  const ObstacleSpec(this.index, this.at, this.lane, this.word, this.kind);
  final int index;
  final double at; // distance along the course where it is met
  final int lane; // 0..4
  final String word;
  final int kind; // 0 asteroid, 1 mine, 2 drone, 3 storm
}

class Course {
  Course._(this.config, this.specs, this.finishDist);

  static const lanes = 5;

  final RaceConfig config;
  final List<ObstacleSpec> specs;
  final double finishDist;

  factory Course.build(RaceConfig cfg) {
    final r = Rng(cfg.seed * 31 + cfg.lang.index * 7 + cfg.diff.index * 3 + 11);
    final n = cfg.len.obstacles;
    final specs = <ObstacleSpec>[];
    final recent = <String>[];
    var at = 620.0;
    var lastLane = -1;
    for (var i = 0; i < n; i++) {
      final p = i / n;
      final roll = r.nextDouble();
      int tier;
      if (p < 0.25) {
        tier = roll < 0.85 ? 0 : 1;
      } else if (p < 0.6) {
        tier = roll < 0.35 ? 0 : (roll < 0.9 ? 1 : 2);
      } else {
        tier = roll < 0.2 ? 0 : (roll < 0.6 ? 1 : 2);
      }
      final pool = wordsFor(cfg.lang, tier);
      var word = pool[r.nextInt(pool.length)];
      for (var t = 0; t < 40; t++) {
        final cand = pool[r.nextInt(pool.length)];
        final clash = recent.contains(cand) || recent.take(4).any((w) => w[0] == cand[0]);
        if (!clash) {
          word = cand;
          break;
        }
      }
      recent.insert(0, word);
      if (recent.length > 14) recent.removeLast();
      var lane = r.nextInt(lanes);
      if (lane == lastLane) lane = (lane + 1 + r.nextInt(lanes - 1)) % lanes;
      lastLane = lane;
      if (i > 0) at += cfg.diff.spacing * (0.9 + 0.2 * r.nextDouble());
      specs.add(ObstacleSpec(i, at, lane, word, r.nextInt(4)));
    }
    return Course._(cfg, specs, specs.last.at + 360);
  }
}

class ObstacleState {
  ObstacleState(this.spec);
  final ObstacleSpec spec;
  bool alive = true;
  bool targeted = false; // a missile is already on its way
}

class Missile {
  Missile(this.x, this.y, this.target);
  double x;
  double y;
  final int target;
  double age = 0;
}

class Particle {
  Particle(this.x, this.y, this.vx, this.vy, this.max, this.size, this.kind, this.color);
  double x;
  double y;
  double vx;
  double vy;
  double life = 0;
  final double max;
  final double size;
  final int kind; // 0 spark, 1 smoke
  final int color; // 0 orange, 1 white, 2 cyan, 3 gray
}

class Ring {
  Ring(this.x, this.y, this.max);
  final double x;
  final double y;
  final double max;
  double age = 0;
}

class Popup {
  Popup(this.x, this.y, this.text, this.good);
  final double x;
  double y;
  final String text;
  final bool good;
  double age = 0;
}

enum SimEvent { go, key, kill, miss, hit, combo, crashed, finished }

enum TypeResult { ignored, correct, wrong, done }

/// The whole game for one player, without any drawing. The painter reads this
/// object; bots drive it with the same typing calls as a real keyboard.
class PlayerSim {
  PlayerSim(this.course) : obstacles = [for (final s in course.specs) ObstacleState(s)];

  static const planeY = 0.86;
  static const viewAhead = 640.0;
  static const contactGap = 30.0;

  final Course course;
  final List<ObstacleState> obstacles;
  void Function(SimEvent e)? onEvent;

  RunState state = RunState.countdown;
  double countdown = 3.0;
  double dist = 0;
  double elapsed = 0;
  int lives = 3;
  int score = 0;
  int kills = 0;
  int combo = 0;
  int maxCombo = 0;
  int correctChars = 0;
  int totalChars = 0;
  int finishMs = 0;
  double crashDist = 0;

  double planeX = 0.5;
  double targetX = 0.5;
  double tilt = 0;
  double shake = 0;
  double hitFlash = 0;
  double errFlash = 0;
  double slow = 0;
  double time = 0; // for animations

  int? lockedIndex;
  int typed = 0;

  final List<Missile> missiles = [];
  final List<Particle> particles = [];
  final List<Ring> rings = [];
  final List<Popup> popups = [];
  final Rng _fx = Rng(0xBEEF);

  static double xOfLane(int lane) => (lane + 0.5) / Course.lanes;

  static double yOfAhead(double ahead) => planeY - (ahead / viewAhead) * (planeY + 0.14);

  double aheadOf(ObstacleState o) => o.spec.at - dist;

  double get progress => clamp01(dist / course.finishDist);

  double get speed {
    final base = course.config.diff.baseSpeed;
    final ramp = 1 + 0.25 * progress;
    final cm = 1 + 0.02 * min(combo, 15);
    return base * ramp * cm * (slow > 0 ? 0.6 : 1.0);
  }

  double get wpm => elapsed > 1 ? (correctChars / 5) / (elapsed / 60) : 0;
  double get accuracy => totalChars == 0 ? 1 : correctChars / totalChars;

  bool _targetable(ObstacleState o) => o.alive && !o.targeted && aheadOf(o) <= viewAhead * 0.97;

  ObstacleState? nearestTargetable() {
    ObstacleState? best;
    for (final o in obstacles) {
      if (!_targetable(o)) continue;
      if (best == null || o.spec.at < best.spec.at) best = o;
    }
    return best;
  }

  void _emit(SimEvent e) => onEvent?.call(e);

  // ------------------------------------------------------------------ typing

  TypeResult typeChar(String raw) {
    if (state != RunState.running) return TypeResult.ignored;
    final ch = normalizeChar(raw);
    if (lockedIndex == null) {
      ObstacleState? best;
      for (final o in obstacles) {
        if (!_targetable(o) || o.spec.word[0] != ch) continue;
        if (best == null || o.spec.at < best.spec.at) best = o;
      }
      if (best == null) return _miss();
      lockedIndex = best.spec.index;
      typed = 1;
      correctChars++;
      totalChars++;
      _emit(SimEvent.key);
      if (best.spec.word.length == 1) {
        _complete(best);
        return TypeResult.done;
      }
      return TypeResult.correct;
    }
    final o = obstacles[lockedIndex!];
    if (!o.alive || o.targeted) {
      lockedIndex = null;
      typed = 0;
      return typeChar(raw);
    }
    if (o.spec.word[typed] == ch) {
      typed++;
      correctChars++;
      totalChars++;
      _emit(SimEvent.key);
      if (typed >= o.spec.word.length) {
        _complete(o);
        return TypeResult.done;
      }
      return TypeResult.correct;
    }
    return _miss();
  }

  void cancelTarget() {
    lockedIndex = null;
    typed = 0;
  }

  TypeResult _miss() {
    totalChars++;
    combo = 0;
    errFlash = 1;
    _emit(SimEvent.miss);
    return TypeResult.wrong;
  }

  void _complete(ObstacleState o) {
    o.targeted = true;
    kills++;
    combo++;
    if (combo > maxCombo) maxCombo = combo;
    final gain = 10 * o.spec.word.length + 5 * min(combo, 20);
    score += gain;
    targetX = xOfLane(o.spec.lane);
    missiles.add(Missile(planeX, planeY - 0.06, o.spec.index));
    popups.add(Popup(xOfLane(o.spec.lane), yOfAhead(aheadOf(o)) - 0.08, '+$gain', true));
    lockedIndex = null;
    typed = 0;
    _emit(SimEvent.kill);
    if (combo % 5 == 0) _emit(SimEvent.combo);
  }

  // ------------------------------------------------------------------ update

  void update(double dtRaw) {
    final dt = dtRaw > 0.1 ? 0.1 : dtRaw;
    time += dt;
    _updateFx(dt);
    if (state == RunState.countdown) {
      countdown -= dt;
      if (countdown <= 0) {
        countdown = 0;
        state = RunState.running;
        _emit(SimEvent.go);
      }
      return;
    }
    if (state != RunState.running) return;

    elapsed += dt;
    slow = max(0, slow - dt);
    shake = max(0, shake - dt * 2.2);
    hitFlash = max(0, hitFlash - dt * 2.4);
    errFlash = max(0, errFlash - dt * 5);
    dist += speed * dt;

    for (final o in obstacles) {
      if (!o.alive || o.targeted) continue;
      if (aheadOf(o) <= contactGap) {
        _hit(o);
        if (state != RunState.running) return;
      }
    }

    if (dist >= course.finishDist) {
      state = RunState.finished;
      finishMs = (elapsed * 1000).round();
      lockedIndex = null;
      typed = 0;
      _emit(SimEvent.finished);
    }
  }

  void _hit(ObstacleState o) {
    o.alive = false;
    if (lockedIndex == o.spec.index) {
      lockedIndex = null;
      typed = 0;
    }
    lives--;
    combo = 0;
    slow = 1.4;
    shake = 0.7;
    hitFlash = 1;
    _explode(xOfLane(o.spec.lane), planeY - 0.02, big: true);
    popups.add(Popup(planeX, planeY - 0.14, '-۱ جان', false));
    _emit(SimEvent.hit);
    if (lives <= 0) {
      state = RunState.crashed;
      crashDist = dist;
      lockedIndex = null;
      typed = 0;
      _explode(planeX, planeY, big: true);
      _emit(SimEvent.crashed);
    }
  }

  void _updateFx(double dt) {
    planeX += (targetX - planeX) * min(1.0, dt * 9);
    tilt = ((targetX - planeX) * 14).clamp(-0.5, 0.5).toDouble();

    for (final m in missiles.toList()) {
      m.age += dt;
      final o = obstacles[m.target];
      final tx = xOfLane(o.spec.lane);
      final ty = yOfAhead(aheadOf(o));
      final dx = tx - m.x;
      final dy = ty - m.y;
      final d = sqrt(dx * dx + dy * dy);
      final step = 3.2 * dt;
      if (d <= step + 0.025 || m.age > 0.7) {
        o.alive = false;
        _explode(tx, ty, big: false);
        missiles.remove(m);
        continue;
      }
      m.x += dx / d * step;
      m.y += dy / d * step;
      particles.add(Particle(m.x, m.y + 0.01, (_fx.nextDouble() - 0.5) * 0.05, 0.1, 0.35, 0.012, 1, 3));
    }

    for (final p in particles.toList()) {
      p.life += dt;
      if (p.life >= p.max) {
        particles.remove(p);
        continue;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (p.kind == 0) p.vy += 0.5 * dt;
    }
    for (final r in rings.toList()) {
      r.age += dt;
      if (r.age >= 0.45) rings.remove(r);
    }
    for (final p in popups.toList()) {
      p.age += dt;
      p.y -= 0.12 * dt;
      if (p.age >= 0.9) popups.remove(p);
    }
  }

  void _explode(double x, double y, {required bool big}) {
    final sparks = big ? 34 : 22;
    for (var i = 0; i < sparks; i++) {
      final a = _fx.nextDouble() * pi * 2;
      final v = (big ? 0.5 : 0.35) * (0.3 + _fx.nextDouble());
      particles.add(Particle(x, y, cos(a) * v, sin(a) * v, 0.35 + _fx.nextDouble() * 0.5,
          0.006 + _fx.nextDouble() * 0.008, 0, _fx.nextInt(3)));
    }
    for (var i = 0; i < (big ? 12 : 7); i++) {
      final a = _fx.nextDouble() * pi * 2;
      final v = 0.08 + _fx.nextDouble() * 0.12;
      particles.add(Particle(x, y, cos(a) * v, sin(a) * v, 0.6 + _fx.nextDouble() * 0.5,
          0.02 + _fx.nextDouble() * 0.025, 1, 3));
    }
    rings.add(Ring(x, y, big ? 0.16 : 0.1));
  }

  /// What other phones are told about this player (a few times per second).
  Map<String, dynamic> snapshot() => {
        'd': dist.round(),
        'sc': score,
        'lv': lives,
        'k': kills,
        'st': state.index,
        'ft': finishMs,
        'w': wpm.round(),
        'cb': maxCombo,
      };
}

/// A computer opponent. It types through the same calls as a real keyboard.
class BotDriver {
  BotDriver(this.sim, {required this.cps, required this.accuracy, required int seed}) : _r = Rng(seed);

  final PlayerSim sim;
  final double cps;
  final double accuracy;
  final Rng _r;
  double _t = 1.2;

  void update(double dt) {
    if (sim.state != RunState.running) return;
    _t -= dt;
    if (_t > 0) return;
    if (sim.lockedIndex == null) {
      final o = sim.nearestTargetable();
      if (o == null) {
        _t = 0.12;
        return;
      }
      _type(o.spec.word[0]);
      _t = _gap(thinking: true);
    } else {
      final o = sim.obstacles[sim.lockedIndex!];
      _type(o.spec.word[sim.typed]);
      _t = _gap(thinking: false);
    }
  }

  void _type(String ch) => sim.typeChar(_r.chance(1 - accuracy) ? '?' : ch);

  double _gap({required bool thinking}) => (1 / cps) * (0.75 + 0.5 * _r.nextDouble()) + (thinking ? 0.16 : 0);
}
