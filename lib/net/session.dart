import 'package:flutter/foundation.dart';

import '../core/store.dart';
import '../core/util.dart';
import '../game/engine.dart';
import '../game/models.dart';
import '../game/ranking.dart';
import 'room_net.dart';

class Member {
  Member(this.id, this.name, this.skin);
  final String id;
  String name;
  int skin;
}

enum RoomPhase { lobby, racing }

/// An online room: who is in it, the host's settings, and the race roster.
class OnlineRoom extends ChangeNotifier {
  OnlineRoom(this.net, this.code) {
    members[net.myId] = Member(net.myId, Store.i.name, Store.i.skin);
    net
      ..onMsg = _onMsg
      ..onJoin = _onJoin
      ..onLeave = _onLeave
      ..onHostChanged = notifyListeners
      ..onClosed = _onClosed;
    _announce();
  }

  final RoomNet net;
  final String code;

  RaceConfig cfg = RaceConfig(lang: Store.i.lang, diff: Store.i.diff, len: Store.i.len, seed: 1);
  final Map<String, Member> members = {};
  final Map<String, Racer> racers = {};
  RoomPhase phase = RoomPhase.lobby;
  String? error;
  int raceNo = 0;

  bool get isHost => net.isHost;
  String get myId => net.myId;

  List<Member> get memberList {
    final list = members.values.toList();
    list.sort((a, b) {
      if (a.id == net.hostId) return -1;
      if (b.id == net.hostId) return 1;
      return a.name.compareTo(b.name);
    });
    return list;
  }

  void _announce() => net.broadcast({'t': 'prof', 'n': Store.i.name, 's': Store.i.skin});

  void updateProfile() {
    members[myId]
      ?..name = Store.i.name
      ..skin = Store.i.skin;
    _announce();
    notifyListeners();
  }

  void _onJoin(String id) {
    if (phase == RoomPhase.racing && net.isHost) {
      net.sendTo(id, {'t': 'busy'});
      return;
    }
    _announce();
    if (net.isHost) net.sendTo(id, {'t': 'cfg', ...cfg.toJson()});
    notifyListeners();
  }

  void _onLeave(String id) {
    members.remove(id);
    racers[id]?.gone = true;
    notifyListeners();
  }

  void _onClosed(String reason) {
    error ??= reason;
    notifyListeners();
  }

  void _onMsg(String from, Map<String, dynamic> d) {
    switch ('${d['t']}') {
      case 'prof':
        final name = '${d['n']}'.trim();
        members[from] = Member(from, name.isEmpty ? 'خلبان' : (name.length > 20 ? name.substring(0, 20) : name),
            ((d['s'] as num?)?.toInt() ?? 0).clamp(0, skins.length - 1).toInt());
        racers[from]
          ?..name = members[from]!.name
          ..skin = members[from]!.skin;
      case 'cfg':
        if (from == net.hostId && phase == RoomPhase.lobby) cfg = RaceConfig.fromJson(d);
      case 'start':
        if (from != net.hostId) return;
        cfg = RaceConfig.fromJson(Map<String, dynamic>.from(d['cfg'] as Map));
        final ids = (d['ids'] as List?)?.map((e) => '$e').toList() ?? members.keys.toList();
        _beginRace(ids);
      case 'prog':
        final r = racers[from];
        if (r == null) return;
        r
          ..dist = (d['d'] as num?)?.toInt() ?? r.dist
          ..score = (d['sc'] as num?)?.toInt() ?? r.score
          ..lives = (d['lv'] as num?)?.toInt() ?? r.lives
          ..kills = (d['k'] as num?)?.toInt() ?? r.kills
          ..wpm = (d['w'] as num?)?.toInt() ?? r.wpm
          ..combo = (d['cb'] as num?)?.toInt() ?? r.combo
          ..finishMs = (d['ft'] as num?)?.toInt() ?? r.finishMs
          ..state = RunState.values[((d['st'] as num?)?.toInt() ?? 1).clamp(0, RunState.values.length - 1).toInt()]
          ..lastSeen = DateTime.now();
      case 'again':
        if (from == net.hostId) _backToLobby();
      case 'busy':
        error = 'مسابقه شروع شده است. بعد از پایان آن دوباره وارد شوید.';
    }
    notifyListeners();
  }

  void _beginRace(List<String> ids) {
    racers.clear();
    for (final id in ids) {
      final m = members[id];
      racers[id] = Racer(
        id: id,
        name: m?.name ?? 'خلبان',
        skin: m?.skin ?? 0,
        me: id == myId,
      );
    }
    if (!racers.containsKey(myId)) racers[myId] = Racer(id: myId, name: Store.i.name, skin: Store.i.skin, me: true);
    phase = RoomPhase.racing;
    raceNo++;
  }

  void _backToLobby() {
    phase = RoomPhase.lobby;
    racers.clear();
  }

  // -------------------------------------------------------------- host side

  void setConfig(RaceConfig c) {
    cfg = c;
    net.broadcast({'t': 'cfg', ...c.toJson()});
    notifyListeners();
  }

  void startRace() {
    if (!isHost || phase != RoomPhase.lobby) return;
    cfg = cfg.withSeed(randomSeed());
    final ids = members.keys.toList();
    net.broadcast({'t': 'start', 'cfg': cfg.toJson(), 'ids': ids});
    _beginRace(ids);
    notifyListeners();
  }

  void playAgain() {
    if (!isHost) return;
    net.broadcast({'t': 'again'});
    _backToLobby();
    notifyListeners();
  }

  // ------------------------------------------------------------- race side

  void sendProgress(PlayerSim sim) => net.broadcast({'t': 'prog', ...sim.snapshot()});

  /// A racer we have not heard from for a while counts as gone.
  void sweep() {
    final now = DateTime.now();
    var changed = false;
    for (final r in racers.values) {
      if (r.me || r.over) continue;
      if (now.difference(r.lastSeen).inSeconds > 8) {
        r.gone = true;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  Future<void> leave() async {
    await net.close();
  }
}

/// What the game screen needs to know about one race, local or online.
class RaceSession extends ChangeNotifier {
  RaceSession.local({required this.cfg, required int bots})
      : room = null,
        botCount = bots {
    me = Racer(id: 'me', name: Store.i.name, skin: Store.i.skin, me: true);
    racers.add(me);
    const names = ['نیما', 'سارا', 'آرش', 'مهسا', 'کیان'];
    final r = Rng(cfg.seed ^ 0x5151);
    final course = Course.build(cfg);
    for (var i = 0; i < bots; i++) {
      final sim = PlayerSim(course);
      final skin = (Store.i.skin + 1 + i) % skins.length;
      final racer = Racer(id: 'bot$i', name: names[i], skin: skin, bot: true);
      racers.add(racer);
      _bots.add(_Bot(racer, sim, BotDriver(sim, cps: cfg.diff.botCps * (0.75 + 0.5 * r.nextDouble()), accuracy: 0.92 + 0.06 * r.nextDouble(), seed: cfg.seed + i * 977)));
    }
  }

  RaceSession.online({required this.cfg, required OnlineRoom this.room}) : botCount = 0 {
    me = room!.racers[room!.myId]!;
    racers.addAll(room!.racers.values);
  }

  final RaceConfig cfg;
  final OnlineRoom? room;
  final int botCount;
  late final Racer me;
  final List<Racer> racers = [];
  final List<_Bot> _bots = [];

  bool get online => room != null;

  /// Called every frame with the player's own simulation.
  void tick(double dt, PlayerSim mine) {
    for (final b in _bots) {
      b.driver.update(dt);
      b.sim.update(dt);
      _copy(b.racer, b.sim);
    }
    _copy(me, mine);
    room?.sweep();
  }

  void shareProgress(PlayerSim mine) => room?.sendProgress(mine);

  static void _copy(Racer r, PlayerSim s) {
    r
      ..dist = s.dist.round()
      ..score = s.score
      ..lives = s.lives
      ..kills = s.kills
      ..wpm = s.wpm.round()
      ..combo = s.maxCombo
      ..finishMs = s.finishMs
      ..state = s.state;
  }

  /// Local races only: lets the bots finish instantly once the player is done.
  void fastForward(PlayerSim mine) {
    for (var i = 0; i < 6000 && !over; i++) {
      tick(0.05, mine);
    }
  }

  bool get over => raceIsOver(racers);

  List<Racer> get ranking => rankRacers(racers);
}

class _Bot {
  _Bot(this.racer, this.sim, this.driver);
  final Racer racer;
  final PlayerSim sim;
  final BotDriver driver;
}
