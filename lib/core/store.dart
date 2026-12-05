import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/models.dart';
import 'util.dart';

class Store extends ChangeNotifier {
  Store._();
  static final Store i = Store._();

  late SharedPreferences _p;

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    if (_p.getString('pid') == null) await _p.setString('pid', randId(12));
  }

  Future<void> _put(String k, Object v) async {
    if (v is bool) {
      await _p.setBool(k, v);
    } else if (v is int) {
      await _p.setInt(k, v);
    } else if (v is String) {
      await _p.setString(k, v);
    }
    notifyListeners();
  }

  String get pid => _p.getString('pid') ?? 'x';
  String get name => _p.getString('name') ?? 'خلبان';
  int get skin => (_p.getInt('skin') ?? 0).clamp(0, skins.length - 1).toInt();
  bool get sound => _p.getBool('sound') ?? true;
  bool get haptics => _p.getBool('haptics') ?? true;
  String get relayUrl => _p.getString('relayUrl') ?? '';
  Lang get lang => Lang.values[(_p.getInt('lang') ?? 0).clamp(0, 1).toInt()];
  Diff get diff => Diff.values[(_p.getInt('diff') ?? 1).clamp(0, 2).toInt()];
  RaceLen get len => RaceLen.values[(_p.getInt('len') ?? 1).clamp(0, 2).toInt()];
  int get bots => (_p.getInt('bots') ?? 3).clamp(0, 5).toInt();

  int get played => _p.getInt('played') ?? 0;
  int get wins => _p.getInt('wins') ?? 0;
  int get bestWpm => _p.getInt('bestWpm') ?? 0;
  int get bestCombo => _p.getInt('bestCombo') ?? 0;
  int get totalKills => _p.getInt('kills') ?? 0;

  Future<void> setName(String v) => _put('name', v.trim().isEmpty ? 'خلبان' : v.trim());
  Future<void> setSkin(int v) => _put('skin', v);
  Future<void> setSound(bool v) => _put('sound', v);
  Future<void> setHaptics(bool v) => _put('haptics', v);
  Future<void> setRelayUrl(String v) => _put('relayUrl', v);
  Future<void> setLang(Lang v) => _put('lang', v.index);
  Future<void> setDiff(Diff v) => _put('diff', v.index);
  Future<void> setLen(RaceLen v) => _put('len', v.index);
  Future<void> setBots(int v) => _put('bots', v);

  Future<void> addResult({required bool won, required int wpm, required int combo, required int kills}) async {
    await _p.setInt('played', played + 1);
    if (won) await _p.setInt('wins', wins + 1);
    if (wpm > bestWpm) await _p.setInt('bestWpm', wpm);
    if (combo > bestCombo) await _p.setInt('bestCombo', combo);
    await _p.setInt('kills', totalKills + kills);
    notifyListeners();
  }

  Future<void> wipe() async {
    final id = pid;
    await _p.clear();
    await _p.setString('pid', id);
    notifyListeners();
  }
}
