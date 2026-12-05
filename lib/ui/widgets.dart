import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/sfx.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../game/models.dart';
import '../render/plane.dart';
import '../render/sky.dart';

Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
        child: child,
      ),
    );

/// Animated sky used behind menus (and a gliding plane on the home screen).
class SkyBackground extends StatefulWidget {
  const SkyBackground({super.key, required this.child, this.plane = false});
  final Widget child;
  final bool plane;

  @override
  State<SkyBackground> createState() => _SkyBackgroundState();
}

class _SkyBackgroundState extends State<SkyBackground> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) => _time.value = d.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        RepaintBoundary(
          child: CustomPaint(painter: _SkyPainter(_time, widget.plane, skins[Store.i.skin])),
        ),
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x66050A1C), Color(0x22050A1C), Color(0x99050A1C)],
            ),
          ),
        ),
        widget.child,
      ]);
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.time, this.plane, this.skin) : super(repaint: time);
  final ValueNotifier<double> time;
  final bool plane;
  final Skin skin;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final progress = (0.5 - 0.5 * math.cos(t * 0.07)) * 0.92;
    drawSky(canvas, size, progress: progress, scroll: t * 120, time: t);
    if (plane) {
      final x = size.width * 0.5 + math.sin(t * 0.8) * size.width * 0.2;
      final y = size.height * 0.74 + math.sin(t * 1.3) * 8;
      drawPlane(canvas, Offset(x, y), size.width * 0.17, skin, tilt: math.cos(t * 0.8) * 0.22, time: t, thrust: 0.8);
    }
  }

  @override
  bool shouldRepaint(covariant _SkyPainter old) => true;
}


class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22, this.glow});
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? glow;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0xAA0A1230),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: glow ?? const Color(0x33FFFFFF)),
          boxShadow: [
            BoxShadow(color: (glow ?? Colors.black).withAlpha(60), blurRadius: 22, offset: const Offset(0, 8)),
          ],
        ),
        child: child,
      );
}

enum BtnKind { primary, ghost, danger }

class GBtn extends StatefulWidget {
  const GBtn(this.label, {super.key, this.onTap, this.icon, this.kind = BtnKind.primary, this.height = 56});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final BtnKind kind;
  final double height;

  @override
  State<GBtn> createState() => _GBtnState();
}

class _GBtnState extends State<GBtn> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    final List<Color> colors;
    switch (widget.kind) {
      case BtnKind.primary:
        colors = const [Color(0xFF22D8FF), Color(0xFF3A7BFF)];
      case BtnKind.danger:
        colors = const [Color(0xFFFF6A7E), Color(0xFFD42A47)];
      case BtnKind.ghost:
        colors = const [Color(0x33FFFFFF), Color(0x1AFFFFFF)];
    }
    final ghost = widget.kind == BtnKind.ghost;
    return Opacity(
      opacity: on ? 1 : 0.45,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: on
            ? () {
                Sfx.ui();
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: const Duration(milliseconds: 90),
          child: Container(
            height: widget.height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.height / 2.6),
              gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
              border: Border.all(color: ghost ? const Color(0x44FFFFFF) : const Color(0x55FFFFFF)),
              boxShadow: ghost
                  ? null
                  : [BoxShadow(color: colors.first.withAlpha(90), blurRadius: 18, offset: const Offset(0, 6))],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (widget.icon != null) ...[Icon(widget.icon, size: 22, color: Colors.white), const SizedBox(width: 10)],
              Text(widget.label, style: ts(16, w: FontWeight.w800, color: Colors.white)),
            ]),
          ),
        ),
      ),
    );
  }
}

class Choice<T> extends StatelessWidget {
  const Choice({super.key, required this.items, required this.value, required this.label, required this.onChanged});
  final List<T> items;
  final T value;
  final String Function(T) label;
  final void Function(T)? onChanged;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final it in items)
          GestureDetector(
            onTap: onChanged == null
                ? null
                : () {
                    Sfx.ui();
                    onChanged!(it);
                  },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: it == value ? const Color(0x3322D8FF) : const Color(0x22FFFFFF),
                border: Border.all(color: it == value ? C.cyan : const Color(0x33FFFFFF), width: it == value ? 1.6 : 1),
              ),
              child: Text(label(it), style: ts(14, w: it == value ? FontWeight.w800 : FontWeight.w500, color: it == value ? C.cyan : C.text)),
            ),
          ),
      ]);
}

class Label extends StatelessWidget {
  const Label(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text(text, style: ts(13, color: C.muted, w: FontWeight.w700)),
      );
}

/// Page frame: sky background, title, back button.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.title, required this.child, this.actions});
  final String title;
  final Widget child;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SkyBackground(
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                child: Row(children: [
                  IconButton(onPressed: () => Navigator.of(context).maybePop(), icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20)),
                  Expanded(child: Text(title, style: ts(20, w: FontWeight.w800))),
                  ...?actions,
                ]),
              ),
              Expanded(child: child),
            ]),
          ),
        ),
      );
}

/// Small preview of a skin, used in settings, lobby and results.
class PlaneIcon extends StatelessWidget {
  const PlaneIcon(this.skin, {super.key, this.size = 40});
  final int skin;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _PlaneIconPainter(skins[skin.clamp(0, skins.length - 1).toInt()])),
      );
}

class _PlaneIconPainter extends CustomPainter {
  _PlaneIconPainter(this.skin);
  final Skin skin;

  @override
  void paint(Canvas canvas, Size size) {
    drawPlane(canvas, size.center(Offset.zero), size.width * 0.4, skin, shadow: false, thrust: 0.4);
  }

  @override
  bool shouldRepaint(covariant _PlaneIconPainter old) => old.skin != skin;
}
