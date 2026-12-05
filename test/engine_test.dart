import 'package:flutter_test/flutter_test.dart';
import 'package:typejet/core/relay_config.dart';
import 'package:typejet/core/util.dart';
import 'package:typejet/game/engine.dart';
import 'package:typejet/game/models.dart';
import 'package:typejet/game/ranking.dart';
import 'package:typejet/game/words.dart';
import 'package:typejet/ui/keyboard.dart';

RaceConfig cfg({Lang lang = Lang.en, Diff diff = Diff.normal, RaceLen len = RaceLen.short, int seed = 42}) =>
    RaceConfig(lang: lang, diff: diff, len: len, seed: seed);

/// Runs the countdown so the sim is in the running state.
PlayerSim started(RaceConfig c) {
  final sim = PlayerSim(Course.build(c));
  for (var i = 0; i < 80 && sim.state == RunState.countdown; i++) {
    sim.update(0.05);
  }
  return sim;
}

void main() {
  group('words', () {
    test('every Persian word can be typed on the on-screen keyboard', () {
      final keys = faRows.expand((r) => r).toSet();
      for (var t = 0; t < 3; t++) {
        for (final w in wordsFor(Lang.fa, t)) {
          for (final ch in w.split('')) {
            expect(keys.contains(ch), isTrue, reason: '$w has $ch');
          }
        }
      }
    });

    test('every English word can be typed on the on-screen keyboard', () {
      final keys = enRows.expand((r) => r).toSet();
      for (var t = 0; t < 3; t++) {
        for (final w in wordsFor(Lang.en, t)) {
          for (final ch in w.split('')) {
            expect(keys.contains(ch), isTrue, reason: '$w has $ch');
          }
        }
      }
    });

    test('lists are long, unique and sized by tier', () {
      for (final lang in Lang.values) {
        for (var t = 0; t < 3; t++) {
          final list = wordsFor(lang, t);
          expect(list.length, greaterThanOrEqualTo(50), reason: '$lang $t');
          expect(list.toSet().length, list.length, reason: 'duplicates in $lang $t');
          final lo = const [3, 5, 7][t];
          final hi = const [4, 6, 9][t];
          for (final w in list) {
            expect(w.length, inInclusiveRange(lo, hi), reason: w);
          }
        }
      }
    });

    test('look-alike Arabic letters are normalised', () {
      expect(normalizeChar('ي'), 'ی');
      expect(normalizeChar('ك'), 'ک');
      expect(normalizeChar('A'), 'a');
    });
  });

  group('course', () {
    test('the same seed gives the same course', () {
      final a = Course.build(cfg());
      final b = Course.build(cfg());
      expect(a.specs.length, b.specs.length);
      for (var i = 0; i < a.specs.length; i++) {
        expect(a.specs[i].word, b.specs[i].word);
        expect(a.specs[i].lane, b.specs[i].lane);
        expect(a.specs[i].at, b.specs[i].at);
      }
    });

    test('different seeds give different courses', () {
      final a = Course.build(cfg(seed: 1));
      final b = Course.build(cfg(seed: 2));
      expect(a.specs.map((s) => s.word).join(), isNot(b.specs.map((s) => s.word).join()));
    });

    test('lengths, lanes and spacing are sane for every setting', () {
      for (final lang in Lang.values) {
        for (final diff in Diff.values) {
          for (final len in RaceLen.values) {
            final c = Course.build(cfg(lang: lang, diff: diff, len: len, seed: 7));
            expect(c.specs.length, len.obstacles);
            expect(c.finishDist, greaterThan(c.specs.last.at));
            for (var i = 0; i < c.specs.length; i++) {
              expect(c.specs[i].lane, inInclusiveRange(0, 4));
              if (i > 0) {
                expect(c.specs[i].at, greaterThan(c.specs[i - 1].at));
                expect(c.specs[i].lane, isNot(c.specs[i - 1].lane));
              }
            }
          }
        }
      }
    });

    test('neighbouring words never start with the same letter', () {
      for (final lang in Lang.values) {
        final c = Course.build(cfg(lang: lang, len: RaceLen.long, seed: 99));
        for (var i = 1; i < c.specs.length; i++) {
          final first = c.specs[i].word[0];
          for (var j = 1; j <= 4 && i - j >= 0; j++) {
            expect(c.specs[i - j].word[0], isNot(first), reason: 'index $i vs ${i - j}');
          }
        }
      }
    });

    test('serialises a config', () {
      final c = cfg(lang: Lang.fa, diff: Diff.hard, len: RaceLen.long, seed: 1234);
      final back = RaceConfig.fromJson(c.toJson());
      expect(back.lang, Lang.fa);
      expect(back.diff, Diff.hard);
      expect(back.len, RaceLen.long);
      expect(back.seed, 1234);
    });
  });

  group('typing', () {
    test('nothing is accepted during the countdown', () {
      final sim = PlayerSim(Course.build(cfg()));
      expect(sim.typeChar('a'), TypeResult.ignored);
    });

    test('typing a word destroys its obstacle and counts a kill', () {
      final sim = started(cfg());
      sim.update(0.1);
      final target = sim.nearestTargetable()!;
      final word = target.spec.word;
      TypeResult last = TypeResult.ignored;
      for (final ch in word.split('')) {
        last = sim.typeChar(ch);
      }
      expect(last, TypeResult.done);
      expect(sim.kills, 1);
      expect(sim.combo, 1);
      expect(target.targeted, isTrue);
      expect(sim.lockedIndex, isNull);
      for (var i = 0; i < 60; i++) {
        sim.update(0.05);
      }
      expect(target.alive, isFalse);
      expect(sim.lives, 3);
    });

    test('a wrong letter breaks the combo and is counted', () {
      final sim = started(cfg());
      final target = sim.nearestTargetable()!;
      sim.typeChar(target.spec.word[0]);
      sim.typeChar(target.spec.word[0] == 'z' ? 'q' : 'z');
      expect(sim.combo, 0);
      expect(sim.accuracy, lessThan(1));
      expect(sim.lockedIndex, target.spec.index);
      expect(sim.typed, 1);
    });

    test('cancelling the target unlocks it', () {
      final sim = started(cfg());
      final target = sim.nearestTargetable()!;
      sim.typeChar(target.spec.word[0]);
      expect(sim.lockedIndex, isNotNull);
      sim.cancelTarget();
      expect(sim.lockedIndex, isNull);
      expect(sim.typed, 0);
    });

    test('a letter that starts no word is a miss', () {
      final sim = started(cfg());
      final used = sim.obstacles.map((o) => o.spec.word[0]).toSet();
      final free = 'abcdefghijklmnopqrstuvwxyz'.split('').firstWhere((c) => !used.contains(c));
      expect(sim.typeChar(free), TypeResult.wrong);
    });

    test('the plane moves to the lane of the target', () {
      final sim = started(cfg());
      final target = sim.nearestTargetable()!;
      for (final ch in target.spec.word.split('')) {
        sim.typeChar(ch);
      }
      for (var i = 0; i < 40; i++) {
        sim.update(0.03);
      }
      expect((sim.planeX - PlayerSim.xOfLane(target.spec.lane)).abs(), lessThan(0.02));
    });

    test('Persian words are typed with Persian letters', () {
      final sim = started(cfg(lang: Lang.fa));
      final target = sim.nearestTargetable()!;
      for (final ch in target.spec.word.split('')) {
        sim.typeChar(ch);
      }
      expect(sim.kills, 1);
    });
  });

  group('race', () {
    test('doing nothing costs all three lives', () {
      final sim = started(cfg(diff: Diff.hard));
      var guard = 0;
      while (sim.state == RunState.running && guard++ < 20000) {
        sim.update(0.05);
      }
      expect(sim.state, RunState.crashed);
      expect(sim.lives, 0);
      expect(sim.crashDist, greaterThan(0));
    });

    test('a perfect typist finishes without losing a life', () {
      final sim = started(cfg(len: RaceLen.short));
      final driver = BotDriver(sim, cps: 12, accuracy: 1, seed: 5);
      var guard = 0;
      while (sim.state == RunState.running && guard++ < 40000) {
        driver.update(0.02);
        sim.update(0.02);
      }
      expect(sim.state, RunState.finished);
      expect(sim.lives, 3);
      expect(sim.kills, sim.course.specs.length);
      expect(sim.finishMs, greaterThan(0));
    });

    test('a faster typist finishes first', () {
      final c = cfg(len: RaceLen.medium, seed: 3);
      final course = Course.build(c);
      final fast = PlayerSim(course);
      final slow = PlayerSim(course);
      final df = BotDriver(fast, cps: 9, accuracy: 1, seed: 1);
      final ds = BotDriver(slow, cps: 3.5, accuracy: 1, seed: 2);
      var guard = 0;
      while ((fast.state != RunState.finished || slow.state == RunState.running || slow.state == RunState.countdown) && guard++ < 80000) {
        df.update(0.02);
        fast.update(0.02);
        ds.update(0.02);
        slow.update(0.02);
        if (fast.state == RunState.crashed && slow.state == RunState.crashed) break;
      }
      expect(fast.state, RunState.finished);
      if (slow.state == RunState.finished) expect(fast.finishMs, lessThan(slow.finishMs));
    });

    test('speed grows with the combo and drops after a hit', () {
      final sim = started(cfg());
      final base = sim.speed;
      sim.combo = 10;
      expect(sim.speed, greaterThan(base));
      sim.combo = 0;
      sim.slow = 1;
      expect(sim.speed, lessThan(base));
    });

    test('snapshot carries what other phones need', () {
      final sim = started(cfg());
      sim.update(0.5);
      final s = sim.snapshot();
      for (final k in ['d', 'sc', 'lv', 'k', 'st', 'ft', 'w', 'cb']) {
        expect(s.containsKey(k), isTrue, reason: k);
      }
      expect(s['st'], RunState.running.index);
    });
  });

  group('ranking', () {
    Racer r(String id, {int dist = 0, RunState st = RunState.running, int ft = 0, int score = 0}) {
      return Racer(id: id, name: id, skin: 0)
        ..dist = dist
        ..state = st
        ..finishMs = ft
        ..score = score;
    }

    test('finishers rank by time, then the rest by distance', () {
      final list = rankRacers([
        r('crashed', dist: 900, st: RunState.crashed),
        r('slow', st: RunState.finished, ft: 90000),
        r('running', dist: 1200),
        r('fast', st: RunState.finished, ft: 60000),
      ]);
      expect(list.map((e) => e.id).toList(), ['fast', 'slow', 'running', 'crashed']);
    });

    test('a racer who left does not count as a finisher', () {
      final gone = r('gone', st: RunState.finished, ft: 1000)..gone = true;
      final list = rankRacers([gone, r('a', dist: 10)]);
      expect(list.first.id, 'a');
    });

    test('the race is over when everybody is finished, crashed or gone', () {
      expect(raceIsOver([r('a', st: RunState.finished), r('b', st: RunState.crashed)]), isTrue);
      expect(raceIsOver([r('a', st: RunState.finished), r('b')]), isFalse);
      expect(raceIsOver([r('a', st: RunState.finished), r('b')..gone = true]), isTrue);
    });
  });

  group('util', () {
    test('Rng is deterministic', () {
      final a = Rng(5);
      final b = Rng(5);
      for (var i = 0; i < 20; i++) {
        expect(a.next(), b.next());
      }
    });

    test('room codes are six safe characters', () {
      for (var i = 0; i < 50; i++) {
        expect(newRoomCode(), matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
      }
    });

    test('Persian digits', () {
      expect(fa(1405), '۱۴۰۵');
    });

    test('relay address is normalised and validated', () {
      expect(normalizeRelayUrl('  https://typejet.example.workers.dev/ '), 'wss://typejet.example.workers.dev');
      expect(normalizeRelayUrl('wss://a.b.dev///'), 'wss://a.b.dev');
      expect(normalizeRelayUrl('ws://localhost:8787'), 'ws://localhost:8787');
      expect(normalizeRelayUrl('http://example.com'), isNull);
      expect(normalizeRelayUrl(''), isNull);
      expect(normalizeRelayUrl('wss://'), isNull);
    });
  });
}
