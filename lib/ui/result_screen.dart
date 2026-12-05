import 'package:flutter/material.dart';

import '../core/sfx.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../game/engine.dart';
import '../game/models.dart';
import '../game/ranking.dart';
import '../net/session.dart';
import 'game_screen.dart';
import 'widgets.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.session, required this.sim});
  final RaceSession session;
  final PlayerSim sim;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _saved = false;
  bool _popped = false;

  RaceSession get _s => widget.session;

  @override
  void initState() {
    super.initState();
    _s.room?.addListener(_onRoom);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeSave());
  }

  @override
  void dispose() {
    _s.room?.removeListener(_onRoom);
    super.dispose();
  }

  void _onRoom() {
    final room = _s.room;
    if (room == null) return;
    if (room.phase == RoomPhase.lobby && !_popped && mounted) {
      _popped = true;
      Navigator.of(context).maybePop();
      return;
    }
    _maybeSave();
    if (mounted) setState(() {});
  }

  void _maybeSave() {
    if (_saved || !_s.over) return;
    _saved = true;
    final top = _s.ranking.first;
    final won = top.me && top.finished;
    Store.i.addResult(won: won, wpm: widget.sim.wpm.round(), combo: widget.sim.maxCombo, kills: widget.sim.kills);
    if (won) {
      Sfx.win();
    }
  }

String _time(int ms) {
  final s = ms / 1000;
  final m = s ~/ 60;
  final r = s - m * 60;
  final seconds = r.toStringAsFixed(1).padLeft(4, '0');
  final faSeconds = seconds.split('').map((c) {
    final d = int.tryParse(c);
    return d == null ? c : '۰۱۲۳۴۵۶۷۸۹'[d];
  }).join();
  return '${fa(m)}:$faSeconds';
}

  Future<void> _again() async {
    final room = _s.room;
    if (room == null) {
      final cfg = _s.cfg.withSeed(randomSeed());
      Navigator.of(context).pushReplacement(fadeRoute(GameScreen(session: RaceSession.local(cfg: cfg, bots: _s.botCount))));
      return;
    }
    if (room.isHost) {
      _popped = true;
      room.playAgain();
    }
    Navigator.of(context).maybePop();
  }

  Future<void> _exit() async {
    await _s.room?.leave();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final rank = _s.ranking;
    final over = _s.over;
    final myPos = rank.indexWhere((r) => r.me) + 1;
    final sim = widget.sim;
    final solo = rank.length == 1;
    final won = myPos == 1 && rank.first.finished;
    final title = !over ? 'در انتظار پایان مسابقه…' : (solo ? (sim.state == RunState.finished ? 'پرواز کامل شد' : 'پایان پرواز') : (won ? 'برنده شدی!' : 'رتبه ${fa(myPos)} از ${fa(rank.length)}'));
    final room = _s.room;
    return AppPage(
      title: 'نتیجه مسابقه',
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Glass(
            glow: won ? C.amber : C.cyan,
            child: Column(children: [
              Icon(won ? Icons.emoji_events_rounded : Icons.flight_rounded, size: 56, color: won ? C.amber : C.cyan),
              const SizedBox(height: 6),
              Text(title, style: ts(24, w: FontWeight.w900)),
              if (!over) ...[
                const SizedBox(height: 8),
                const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4)),
              ],
            ]),
          ),
          const Label('جدول مسابقه'),
          for (var i = 0; i < rank.length; i++) _Row(pos: i + 1, r: rank[i], time: _time, cfg: _s.cfg),
          const Label('آمار تو'),
          Glass(
            child: Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
              _Tile('سرعت', '${fa(sim.wpm.round())}', 'کلمه در دقیقه'),
              _Tile('دقت', '${fa((sim.accuracy * 100).round())}٪', 'ضربه درست'),
              _Tile('انهدام', fa(sim.kills), 'مانع'),
              _Tile('بهترین زنجیره', '×${fa(sim.maxCombo)}', 'پیاپی'),
              _Tile('امتیاز', fa(sim.score), ''),
            ]),
          ),
          const SizedBox(height: 18),
          if (room == null) GBtn('پرواز دوباره', icon: Icons.replay_rounded, onTap: _again),
          if (room != null && room.isHost) GBtn('مسابقه بعدی', icon: Icons.replay_rounded, onTap: over ? _again : null),
          if (room != null && !room.isHost) GBtn('بازگشت به لابی', icon: Icons.meeting_room_outlined, onTap: _again, kind: BtnKind.ghost),
          const SizedBox(height: 10),
          GBtn('خروج به منو', icon: Icons.home_rounded, onTap: _exit, kind: BtnKind.ghost),
        ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value, this.unit);
  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 96,
        child: Column(children: [
          Text(value, style: ts(22, w: FontWeight.w900, color: C.cyan, h: 1.1)),
          Text(label, style: ts(11, color: C.text, w: FontWeight.w700)),
          if (unit.isNotEmpty) Text(unit, style: ts(9, color: C.muted)),
        ]),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.pos, required this.r, required this.time, required this.cfg});
  final int pos;
  final Racer r;
  final String Function(int) time;
  final RaceConfig cfg;

  @override
  Widget build(BuildContext context) {
    String status;
    Color color = C.muted;
    if (r.gone) {
      status = 'قطع شد';
    } else if (r.finished) {
      status = time(r.finishMs);
      color = C.green;
    } else if (r.state == RunState.crashed) {
      status = 'سقوط';
      color = C.red;
    } else {
      status = 'در حال پرواز…';
      color = C.amber;
    }
    const medals = [Color(0xFFFFD166), Color(0xFFCFD8E8), Color(0xFFD99058)];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Glass(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        radius: 16,
        glow: r.me ? C.cyan : null,
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: pos <= 3 ? medals[pos - 1] : const Color(0x22FFFFFF)),
            child: Text(fa(pos), style: ts(14, w: FontWeight.w900, color: pos <= 3 ? const Color(0xFF1A1F33) : C.text, h: 1.0)),
          ),
          const SizedBox(width: 10),
          PlaneIcon(r.skin, size: 38),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${r.name}${r.me ? ' (تو)' : ''}${r.bot ? ' · ربات' : ''}', style: ts(14, w: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text('سرعت ${fa(r.wpm)} · امتیاز ${fa(r.score)}', style: ts(11, color: C.muted)),
            ]),
          ),
          Text(status, style: ts(13, color: color, w: FontWeight.w800)),
        ]),
      ),
    );
  }
}
