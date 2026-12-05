import 'dart:math';

const _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

/// Number with Persian digits.
String fa(num n) => n.toString().split('').map((c) {
      final d = int.tryParse(c);
      return d == null ? c : _faDigits[d];
    }).join();

/// Deterministic xorshift32. Every phone builds the same course from one seed.
class Rng {
  Rng(int seed) : _s = (seed & 0xFFFFFFFF) == 0 ? 0x9E3779B9 : (seed & 0xFFFFFFFF);
  int _s;

  int next() {
    var x = _s;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _s = x & 0xFFFFFFFF;
    return _s;
  }

  int nextInt(int n) => next() % n;
  double nextDouble() => next() / 4294967296.0;
  bool chance(double p) => nextDouble() < p;
}

const _idChars = 'abcdefghijklmnopqrstuvwxyz0123456789';
final _secure = Random.secure();

String randId(int n) => List.generate(n, (_) => _idChars[_secure.nextInt(_idChars.length)]).join();

const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Six characters, no look-alikes (0/O, 1/I).
String newRoomCode() => List.generate(6, (_) => _codeChars[_secure.nextInt(_codeChars.length)]).join();

int randomSeed() => _secure.nextInt(0x7ffffff0) + 1;

double clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double lerp(double a, double b, double t) => a + (b - a) * t;
