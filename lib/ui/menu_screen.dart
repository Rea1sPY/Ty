import 'package:flutter/material.dart';

import '../core/store.dart';
import '../core/theme.dart';
import '../core/util.dart';
import 'guide_screen.dart';
import 'online_screens.dart';
import 'settings_screen.dart';
import 'setup_screen.dart';
import 'widgets.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    return Scaffold(
      body: SkyBackground(
        plane: true,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) => Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
              child: Column(children: [
                const SizedBox(height: 16),
                Text('TYPEJET', style: ts(46, w: FontWeight.w900, ls: 4, h: 1.0).copyWith(shadows: const [
                  Shadow(color: Color(0xAA22D8FF), blurRadius: 24),
                  Shadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 3)),
                ])),
                const SizedBox(height: 6),
                Text('هرچه سریع‌تر تایپ کنی، سریع‌تر پرواز می‌کنی', style: ts(14, color: const Color(0xFFD7E6FF))),
                const Spacer(),
                if (s.played > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Glass(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      radius: 16,
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                        _Mini('مسابقه', fa(s.played)),
                        _Mini('برد', fa(s.wins)),
                        _Mini('بهترین سرعت', fa(s.bestWpm)),
                        _Mini('زنجیره', '×${fa(s.bestCombo)}'),
                      ]),
                    ),
                  ),
                GBtn('پرواز تک‌نفره و با ربات', icon: Icons.flight_takeoff_rounded, onTap: () => Navigator.push(context, fadeRoute(const SetupScreen()))),
                const SizedBox(height: 12),
                GBtn('مسابقه آنلاین', icon: Icons.public_rounded, onTap: () => Navigator.push(context, fadeRoute(const OnlineHub()))),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: GBtn('راهنما', icon: Icons.menu_book_rounded, kind: BtnKind.ghost, height: 50, onTap: () => Navigator.push(context, fadeRoute(const GuideScreen())))),
                  const SizedBox(width: 12),
                  Expanded(child: GBtn('تنظیمات', icon: Icons.tune_rounded, kind: BtnKind.ghost, height: 50, onTap: () => Navigator.push(context, fadeRoute(const SettingsScreen())))),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(value, style: ts(18, w: FontWeight.w900, color: C.cyan, h: 1.1)),
        Text(label, style: ts(10, color: C.muted)),
      ]);
}
