import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../game/models.dart';
import '../net/session.dart';
import 'game_screen.dart';
import 'widgets.dart';

/// Solo and bot races.
class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    return AppPage(
      title: 'پرواز تک‌نفره',
      child: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Label('زبان کلمه‌ها'),
              Choice<Lang>(items: Lang.values, value: s.lang, label: (l) => l.label, onChanged: s.setLang),
              const Label('سختی'),
              Choice<Diff>(items: Diff.values, value: s.diff, label: (d) => d.label, onChanged: s.setDiff),
              const Label('طول مسیر'),
              Choice<RaceLen>(items: RaceLen.values, value: s.len, label: (l) => '${l.label} (${fa(l.obstacles)} مانع)', onChanged: s.setLen),
              const Label('تعداد ربات‌های رقیب'),
              Choice<int>(items: const [0, 1, 2, 3, 4, 5], value: s.bots, label: (n) => n == 0 ? 'بدون ربات' : fa(n), onChanged: s.setBots),
            ]),
          ),
          const SizedBox(height: 16),
          GBtn('شروع پرواز', icon: Icons.flight_takeoff_rounded, onTap: () {
            final cfg = RaceConfig(lang: s.lang, diff: s.diff, len: s.len, seed: randomSeed());
            Navigator.push(context, fadeRoute(GameScreen(session: RaceSession.local(cfg: cfg, bots: s.bots))));
          }),
        ]),
      ),
    );
  }
}
