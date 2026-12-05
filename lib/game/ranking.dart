import 'models.dart';

/// One line of the race table, whether the racer is me, a friend online or a bot.
class Racer {
  Racer({
    required this.id,
    required this.name,
    required this.skin,
    this.me = false,
    this.bot = false,
  });

  final String id;
  String name;
  int skin;
  final bool me;
  final bool bot;

  int dist = 0;
  int score = 0;
  int lives = 3;
  int kills = 0;
  int wpm = 0;
  int combo = 0;
  int finishMs = 0;
  RunState state = RunState.countdown;
  bool gone = false;
  DateTime lastSeen = DateTime.now();

  bool get over => gone || state == RunState.crashed || state == RunState.finished;
  bool get finished => state == RunState.finished && !gone;
}

/// Finishers first (fastest time wins), then everyone else by distance flown.
List<Racer> rankRacers(Iterable<Racer> racers) {
  final list = racers.toList();
  list.sort((a, b) {
    if (a.finished != b.finished) return a.finished ? -1 : 1;
    if (a.finished) return a.finishMs.compareTo(b.finishMs);
    final byDist = b.dist.compareTo(a.dist);
    if (byDist != 0) return byDist;
    return b.score.compareTo(a.score);
  });
  return list;
}

bool raceIsOver(Iterable<Racer> racers) => racers.every((r) => r.over);
