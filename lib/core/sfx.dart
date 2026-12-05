import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'store.dart';

enum Cue { key, kill, miss, hit, win, lose, count, go, ui }

/// Short sounds (Kenney, CC0) plus haptics, both switchable in Settings.
class Sfx {
  Sfx._();

  static final Map<Cue, AudioPlayer> _players = {};
  static final Map<Cue, DateTime> _last = {};

  static Future<void> play(Cue cue, {double volume = 0.7}) async {
    try {
      if (!Store.i.sound) return;
      final now = DateTime.now();
      final prev = _last[cue];
      if (prev != null && now.difference(prev) < const Duration(milliseconds: 40)) return;
      _last[cue] = now;
      var p = _players[cue];
      if (p == null) {
        p = AudioPlayer();
        await p.setPlayerMode(PlayerMode.lowLatency);
        await p.setReleaseMode(ReleaseMode.stop);
        _players[cue] = p;
      }
      await p.stop();
      await p.play(AssetSource('sounds/${cue.name}.ogg'), volume: volume);
    } catch (_) {}
  }

  static void haptic(Future<void> Function() f) {
    try {
      if (Store.i.haptics) f();
    } catch (_) {}
  }

  static void key() {
    haptic(HapticFeedback.selectionClick);
    play(Cue.key, volume: 0.35);
  }

  static void kill() {
    haptic(HapticFeedback.lightImpact);
    play(Cue.kill);
  }

  static void miss() {
    haptic(HapticFeedback.mediumImpact);
    play(Cue.miss, volume: 0.5);
  }

  static void hit() {
    haptic(HapticFeedback.heavyImpact);
    play(Cue.hit);
  }

  static void win() {
    haptic(HapticFeedback.mediumImpact);
    play(Cue.win);
  }

  static void lose() {
    haptic(HapticFeedback.heavyImpact);
    play(Cue.lose);
  }

  static void ui() {
    haptic(HapticFeedback.selectionClick);
    play(Cue.ui, volume: 0.5);
  }
}
