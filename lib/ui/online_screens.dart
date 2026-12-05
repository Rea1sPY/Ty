import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/relay_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../game/models.dart';
import '../net/room_net.dart';
import '../net/session.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'widgets.dart';

class _Upper extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}

class OnlineHub extends StatefulWidget {
  const OnlineHub({super.key});

  @override
  State<OnlineHub> createState() => _OnlineHubState();
}

class _OnlineHubState extends State<OnlineHub> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _open({required bool create}) async {
    final base = effectiveRelay();
    if (base.isEmpty) return;
    final typed = _code.text.trim().toUpperCase();
    if (!create && typed.length != 6) {
      setState(() => _err = 'کد اتاق ۶ حرف است.');
      return;
    }
    setState(() {
      _busy = true;
      _err = null;
    });
    String? err;
    RoomNet? net;
    String code = typed;
    for (var attempt = 0; attempt < 4; attempt++) {
      net = RoomNet();
      if (create) code = newRoomCode();
      err = await net.connect(base: base, code: code, create: create);
      if (err == null || !create || !err.contains('قبلاً')) break;
    }
    if (!mounted) return;
    if (err != null || net == null) {
      setState(() {
        _busy = false;
        _err = err ?? 'خطای ناشناخته';
      });
      return;
    }
    final room = OnlineRoom(net, code);
    setState(() => _busy = false);
    await Navigator.push(context, fadeRoute(LobbyScreen(room: room)));
  }

  @override
  Widget build(BuildContext context) {
    final hasRelay = effectiveRelay().isNotEmpty;
    return AppPage(
      title: 'مسابقه آنلاین',
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        if (!hasRelay)
          Glass(
            glow: C.amber,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.cloud_off_rounded, color: C.amber),
                const SizedBox(width: 8),
                Text('سرور آنلاین تنظیم نشده', style: ts(15, w: FontWeight.w800, color: C.amber)),
              ]),
              const SizedBox(height: 8),
              Text('برای بازی آنلاین، آدرس سرور واسطه را در تنظیمات وارد کنید (راهنما در پوشه relay).', style: ts(13, color: C.muted, h: 1.7)),
              const SizedBox(height: 12),
              GBtn('رفتن به تنظیمات', icon: Icons.tune_rounded, kind: BtnKind.ghost, height: 46, onTap: () async {
                await Navigator.push(context, fadeRoute(const SettingsScreen()));
                if (mounted) setState(() {});
              }),
            ]),
          ),
        if (hasRelay) ...[
          Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ساخت اتاق', style: ts(17, w: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('یک اتاق تازه می‌سازید و کدش را برای دوستانتان (تا ۶ نفر) می‌فرستید.', style: ts(12, color: C.muted, h: 1.6)),
              const SizedBox(height: 14),
              GBtn('ساخت اتاق', icon: Icons.add_circle_outline_rounded, onTap: _busy ? null : () => _open(create: true)),
            ]),
          ),
          const SizedBox(height: 14),
          Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ورود با کد', style: ts(17, w: FontWeight.w800)),
              const SizedBox(height: 12),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextField(
                  controller: _code,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')), _Upper()],
                  style: ts(28, w: FontWeight.w900, ls: 8),
                  decoration: const InputDecoration(counterText: '', hintText: 'ABC123'),
                  onSubmitted: (_) => _open(create: false),
                ),
              ),
              const SizedBox(height: 12),
              GBtn('ورود به اتاق', icon: Icons.login_rounded, kind: BtnKind.ghost, onTap: _busy ? null : () => _open(create: false)),
            ]),
          ),
        ],
        if (_err != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(_err!, style: ts(13, color: C.red, w: FontWeight.w700), textAlign: TextAlign.center),
          ),
        if (_busy)
          const Padding(padding: EdgeInsets.only(top: 18), child: Center(child: CircularProgressIndicator())),
      ]),
    );
  }
}

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key, required this.room});
  final OnlineRoom room;

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  int _shownRace = 0;
  bool _leaving = false;

  OnlineRoom get _r => widget.room;

  @override
  void initState() {
    super.initState();
    _r.addListener(_onRoom);
  }

  @override
  void dispose() {
    _r.removeListener(_onRoom);
    super.dispose();
  }

  void _onRoom() {
    if (!mounted || _leaving) return;
    if (_r.error != null) {
      _leaving = true;
      final msg = _r.error!;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      _r.leave();
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    if (_r.phase == RoomPhase.racing && _r.raceNo != _shownRace) {
      _shownRace = _r.raceNo;
      Navigator.push(context, fadeRoute(GameScreen(session: RaceSession.online(cfg: _r.cfg, room: _r))));
    }
  }

  Future<void> _leave() async {
    _leaving = true;
    await _r.leave();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _set({Lang? lang, Diff? diff, RaceLen? len}) {
    final c = _r.cfg;
    _r.setConfig(RaceConfig(lang: lang ?? c.lang, diff: diff ?? c.diff, len: len ?? c.len, seed: c.seed));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: ListenableBuilder(
        listenable: _r,
        builder: (context, _) {
          final host = _r.isHost;
          final c = _r.cfg;
          final racing = _r.phase == RoomPhase.racing;
          return AppPage(
            title: 'لابی',
            actions: [IconButton(onPressed: _leave, icon: const Icon(Icons.logout_rounded))],
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
              Glass(
                glow: C.cyan,
                child: Column(children: [
                  Text('کد اتاق', style: ts(12, color: C.muted)),
                  const SizedBox(height: 4),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(_r.code, style: ts(42, w: FontWeight.w900, ls: 10, color: C.cyan, h: 1.1)),
                  ),
                  const SizedBox(height: 8),
                  GBtn('کپی کد', icon: Icons.copy_rounded, kind: BtnKind.ghost, height: 42, onTap: () {
                    Clipboard.setData(ClipboardData(text: _r.code));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('کد کپی شد')));
                  }),
                ]),
              ),
              Label('خلبان‌ها (${fa(_r.members.length)}/۶)'),
              for (final m in _r.memberList)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Glass(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    radius: 16,
                    glow: m.id == _r.myId ? C.cyan : null,
                    child: Row(children: [
                      PlaneIcon(m.skin, size: 42),
                      const SizedBox(width: 10),
                      Expanded(child: Text('${m.name}${m.id == _r.myId ? ' (تو)' : ''}', style: ts(15, w: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis)),
                      if (m.id == _r.net.hostId)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: const Color(0x33FFC043), borderRadius: BorderRadius.circular(8)),
                          child: Text('میزبان', style: ts(11, color: C.amber, w: FontWeight.w800)),
                        ),
                    ]),
                  ),
                ),
              Label(host ? 'تنظیمات مسابقه' : 'تنظیمات مسابقه (فقط میزبان تغییر می‌دهد)'),
              Glass(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Choice<Lang>(items: Lang.values, value: c.lang, label: (l) => l.label, onChanged: host ? (v) => _set(lang: v) : null),
                  const SizedBox(height: 12),
                  Choice<Diff>(items: Diff.values, value: c.diff, label: (d) => d.label, onChanged: host ? (v) => _set(diff: v) : null),
                  const SizedBox(height: 12),
                  Choice<RaceLen>(items: RaceLen.values, value: c.len, label: (l) => l.label, onChanged: host ? (v) => _set(len: v) : null),
                ]),
              ),
              const SizedBox(height: 16),
              if (racing)
                Center(child: Text('مسابقه در جریان است…', style: ts(14, color: C.amber)))
              else if (host)
                GBtn('شروع مسابقه', icon: Icons.flight_takeoff_rounded, onTap: _r.startRace)
              else
                Center(child: Text('منتظر شروع مسابقه توسط میزبان…', style: ts(14, color: C.muted))),
            ]),
          );
        },
      ),
    );
  }
}
