import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/sfx.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../game/engine.dart';
import '../game/models.dart';
import '../game/ranking.dart';
import '../net/session.dart';
import '../render/game_painter.dart';
import '../render/plane.dart';
import 'keyboard.dart';
import 'result_screen.dart';
import 'widgets.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.session});
  final RaceSession session;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late final Course _course = Course.build(widget.session.cfg);
  late final PlayerSim _sim = PlayerSim(_course);
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier(0);
  final FocusNode _focus = FocusNode();

  Duration _last = Duration.zero;
  double _shareT = 0;
  double _overT = 0;
  int _lastCount = 4;
  bool _paused = false;
  bool _done = false;
  bool _leaving = false;

  RaceSession get _s => widget.session;
  bool get _fa => _s.cfg.lang == Lang.fa;

  @override
  void initState() {
    super.initState();
    _sim.onEvent = _onEvent;
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onEvent(SimEvent e) {
    switch (e) {
      case SimEvent.go:
        Sfx.play(Cue.go);
      case SimEvent.key:
        Sfx.key();
      case SimEvent.kill:
        Sfx.kill();
      case SimEvent.miss:
        Sfx.miss();
      case SimEvent.hit:
        Sfx.hit();
      case SimEvent.combo:
        Sfx.haptic(HapticFeedback.mediumImpact);
      case SimEvent.crashed:
        Sfx.lose();
      case SimEvent.finished:
        Sfx.win();
    }
  }

  void _tick(Duration d) {
    final dt = (d - _last).inMicroseconds / 1e6;
    _last = d;
    if (_leaving) return;
    if (!_paused) {
      _sim.update(dt);
      _s.tick(dt, _sim);
      if (_sim.state == RunState.countdown) {
        final c = _sim.countdown.ceil();
        if (c != _lastCount) {
          _lastCount = c;
          Sfx.play(Cue.count);
        }
      }
      _shareT += dt;
      final over = _sim.state == RunState.crashed || _sim.state == RunState.finished;
      if (_shareT >= 0.2 || (over && !_done)) {
        _shareT = 0;
        _s.shareProgress(_sim);
      }
      if (over && !_done) {
        _done = true;
        if (mounted) setState(() {});
      }
      if (_done && _s.over) {
        _overT += dt;
        if (_overT > 1.4) _toResults();
      }
    }
    _frame.value++;
  }

  void _toResults() {
    if (_leaving) return;
    _leaving = true;
    if (!_s.online) _s.fastForward(_sim);
    Navigator.of(context).pushReplacement(fadeRoute(ResultScreen(session: _s, sim: _sim)));
  }

  Future<void> _confirmExit() async {
    final wasPaused = _paused;
    setState(() => _paused = !_s.online);
    final leave = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.panel,
        title: Text('خروج از مسابقه؟', style: ts(18, w: FontWeight.w800)),
        content: Text(_s.online ? 'اگر خارج شوید از مسابقه کنار گذاشته می‌شوید.' : 'پیشرفت این مسابقه ذخیره نمی‌شود.', style: ts(14, color: C.muted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('ادامه', style: ts(14, color: C.cyan, w: FontWeight.w800))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('خروج', style: ts(14, color: C.red, w: FontWeight.w800))),
        ],
      ),
    );
    if (!mounted) return;
    if (leave == true) {
      _leaving = true;
      await _s.room?.leave();
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } else {
      setState(() => _paused = wasPaused);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.backspace || e.logicalKey == LogicalKeyboardKey.escape) {
      _sim.cancelTarget();
      return KeyEventResult.handled;
    }
    final ch = e.character;
    if (ch != null && ch.isNotEmpty && ch.trim().isNotEmpty) {
      _sim.typeChar(ch);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final skin = skins[_s.me.skin.clamp(0, skins.length - 1).toInt()];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        body: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Column(children: [
            Container(
              color: const Color(0xFF060B1E),
              child: SafeArea(
                bottom: false,
                child: ValueListenableBuilder<int>(
                  valueListenable: _frame,
                  builder: (_, __, ___) => _Hud(sim: _sim, session: _s, onPause: _confirmExit),
                ),
              ),
            ),
            Expanded(
              child: Stack(children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: GamePainter(sim: _sim, skin: skin, repaint: _frame)),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: ValueListenableBuilder<int>(
                      valueListenable: _frame,
                      builder: (_, __, ___) => _Overlay(sim: _sim),
                    ),
                  ),
                ),
                if (_done) Positioned.fill(child: _DoneCard(sim: _sim, session: _s, onResults: _toResults)),
              ]),
            ),
            TypeKeyboard(
              lang: _s.cfg.lang,
              onKey: (k) => _sim.typeChar(k),
              onCancel: _sim.cancelTarget,
            ),
          ]),
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  const _Hud({required this.sim, required this.session, required this.onPause});
  final PlayerSim sim;
  final RaceSession session;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final racers = session.ranking;
    final rank = racers.indexWhere((r) => r.me) + 1;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 10, 0),
        child: Row(children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onPause,
            icon: Icon(session.online ? Icons.close_rounded : Icons.pause_rounded, size: 24),
          ),
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(left: 3),
              child: Icon(i < sim.lives ? Icons.favorite : Icons.favorite_border, size: 20, color: i < sim.lives ? C.red : C.muted),
            ),
          const Spacer(),
          if (sim.combo >= 2)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(color: const Color(0x33FFC043), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.amber)),
              child: Text('×${fa(sim.combo)}', style: ts(13, color: C.amber, w: FontWeight.w800)),
            ),
          _Stat(label: 'سرعت', value: fa(sim.wpm.round())),
          const SizedBox(width: 12),
          _Stat(label: 'امتیاز', value: fa(sim.score)),
          if (racers.length > 1) ...[
            const SizedBox(width: 12),
            _Stat(label: 'رتبه', value: '${fa(rank)}/${fa(racers.length)}', color: C.cyan),
          ],
        ]),
      ),
      SizedBox(
        height: 38,
        width: double.infinity,
        child: CustomPaint(painter: _TrackPainter(session.racers, sim.course.finishDist)),
      ),
    ]);
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color = C.text});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(value, style: ts(16, w: FontWeight.w800, color: color, h: 1.1)),
        Text(label, style: ts(9, color: C.muted, h: 1.1)),
      ]);
}

class _TrackPainter extends CustomPainter {
  _TrackPainter(this.racers, this.finish);
  final List<Racer> racers;
  final double finish;

  @override
  void paint(Canvas canvas, Size s) {
    const pad = 22.0;
    final y = s.height / 2;
    canvas.drawLine(Offset(pad, y), Offset(s.width - pad, y), Paint()
      ..color = const Color(0x33FFFFFF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round);
    // finish flag
    for (var i = 0; i < 4; i++) {
      canvas.drawRect(Rect.fromLTWH(s.width - pad + 2 + (i % 2) * 5, y - 10 + (i ~/ 2) * 5, 5, 5),
          Paint()..color = (i + i ~/ 2) % 2 == 0 ? Colors.white : const Color(0xFF101828));
    }
    final order = [...racers]..sort((a, b) => a.me ? 1 : (b.me ? -1 : 0));
    for (var i = 0; i < order.length; i++) {
      final r = order[i];
      final p = clamp01(r.dist / finish);
      final x = pad + p * (s.width - pad * 2 - 6);
      final yy = y + ((i % 3) - 1) * 5.0;
      final skin = skins[r.skin.clamp(0, skins.length - 1).toInt()];
      final out = r.gone || r.state == RunState.crashed;
      if (r.me) {
        canvas.drawCircle(Offset(x, yy), 13, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFF22D8FF));
      }
      drawPlane(canvas, Offset(x, yy), 8, skin, tilt: math.pi / 2, thrust: 0.2, shadow: false, opacity: out ? 0.35 : 1);
    }
  }

  @override
  bool shouldRepaint(covariant _TrackPainter old) => true;
}

class _Overlay extends StatelessWidget {
  const _Overlay({required this.sim});
  final PlayerSim sim;

  @override
  Widget build(BuildContext context) {
    String? text;
    double scale = 1;
    var color = Colors.white;
    if (sim.state == RunState.countdown) {
      text = fa(sim.countdown.ceil().clamp(1, 3));
      final frac = sim.countdown - sim.countdown.floor();
      scale = 0.8 + 0.5 * (1 - frac);
    } else if (sim.state == RunState.running && sim.elapsed < 0.8) {
      text = 'پرواز!';
      color = C.green;
      scale = 1 + sim.elapsed * 0.3;
    }
    if (text == null) return const SizedBox.shrink();
    return Center(
      child: Transform.scale(
        scale: scale,
        child: Text(text, style: ts(88, color: color, w: FontWeight.w900).copyWith(shadows: const [Shadow(color: Colors.black54, blurRadius: 18)])),
      ),
    );
  }
}

class _DoneCard extends StatelessWidget {
  const _DoneCard({required this.sim, required this.session, required this.onResults});
  final PlayerSim sim;
  final RaceSession session;
  final VoidCallback onResults;

  @override
  Widget build(BuildContext context) {
    final finished = sim.state == RunState.finished;
    return Container(
      color: const Color(0x66000000),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Glass(
        glow: finished ? C.green : C.red,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(finished ? Icons.flag_rounded : Icons.local_fire_department_rounded, size: 54, color: finished ? C.green : C.red),
          const SizedBox(height: 8),
          Text(finished ? 'به خط پایان رسیدی!' : 'هواپیما سقوط کرد', style: ts(22, w: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
            finished ? 'امتیاز ${fa(sim.score)} · سرعت ${fa(sim.wpm.round())}' : 'تا ${fa((sim.progress * 100).round())}٪ مسیر پرواز کردی',
            style: ts(14, color: C.muted),
          ),
          const SizedBox(height: 14),
          if (!session.over && session.online)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('منتظر بقیه خلبان‌ها…', style: ts(13, color: C.amber))),
          GBtn('مشاهده نتیجه', icon: Icons.emoji_events_outlined, onTap: onResults),
        ]),
      ),
    );
  }
}
