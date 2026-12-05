import 'dart:ui' show Color;

enum Lang { fa, en }

enum Diff { easy, normal, hard }

enum RaceLen { short, medium, long }

extension LangX on Lang {
  String get label => this == Lang.fa ? 'فارسی' : 'English';
}

extension DiffX on Diff {
  String get label => const ['آسان', 'متوسط', 'سخت'][index];

  /// Forward speed in world units per second at the start of a race.
  double get baseSpeed => const [110.0, 150.0, 190.0][index];

  /// Distance between two obstacles.
  double get spacing => const [340.0, 310.0, 290.0][index];

  /// Typing speed of a typical bot of this level (characters per second).
  double get botCps => const [1.5, 2.3, 3.2][index];
}

extension RaceLenX on RaceLen {
  String get label => const ['کوتاه', 'متوسط', 'بلند'][index];
  int get obstacles => const [24, 40, 60][index];
}

class Skin {
  const Skin(this.name, this.body, this.wing, this.accent);
  final String name;
  final Color body;
  final Color wing;
  final Color accent;
}

const skins = <Skin>[
  Skin('آبی یخی', Color(0xFFE8F4FF), Color(0xFF39A7FF), Color(0xFF00E5FF)),
  Skin('قرمز آتشین', Color(0xFFFFEDEA), Color(0xFFFF4D4D), Color(0xFFFFC857)),
  Skin('سبز جنگلی', Color(0xFFEAFBEF), Color(0xFF2ECC71), Color(0xFFB8FF5C)),
  Skin('بنفش شبانه', Color(0xFFF1EAFF), Color(0xFF8E5BFF), Color(0xFFFF6BD6)),
  Skin('نارنجی غروب', Color(0xFFFFF3E5), Color(0xFFFF8A2B), Color(0xFFFFE066)),
  Skin('فیروزه‌ای', Color(0xFFE6FFFB), Color(0xFF14C9B0), Color(0xFF7CF5FF)),
];

/// Everything that decides which obstacles a race contains.
class RaceConfig {
  const RaceConfig({
    required this.lang,
    required this.diff,
    required this.len,
    required this.seed,
  });

  final Lang lang;
  final Diff diff;
  final RaceLen len;
  final int seed;

  Map<String, dynamic> toJson() => {'lang': lang.index, 'diff': diff.index, 'len': len.index, 'seed': seed};

  static RaceConfig fromJson(Map<String, dynamic> j) => RaceConfig(
        lang: Lang.values[((j['lang'] as num?)?.toInt() ?? 0).clamp(0, Lang.values.length - 1).toInt()],
        diff: Diff.values[((j['diff'] as num?)?.toInt() ?? 1).clamp(0, Diff.values.length - 1).toInt()],
        len: RaceLen.values[((j['len'] as num?)?.toInt() ?? 1).clamp(0, RaceLen.values.length - 1).toInt()],
        seed: (j['seed'] as num?)?.toInt() ?? 1,
      );

  RaceConfig withSeed(int s) => RaceConfig(lang: lang, diff: diff, len: len, seed: s);
}

enum RunState { countdown, running, crashed, finished }
