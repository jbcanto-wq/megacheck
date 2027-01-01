import 'package:material_ui/material_ui.dart';

enum LotteryType {
  megasena,
  lotofacil;

  String get id => name;

  String get displayName => switch (this) {
    LotteryType.megasena => 'Mega-Sena',
    LotteryType.lotofacil => 'Lotofácil',
  };

  String get shortName => switch (this) {
    LotteryType.megasena => 'Mega',
    LotteryType.lotofacil => 'Lotofácil',
  };

  String get apiSlug => switch (this) {
    LotteryType.megasena => 'megasena',
    LotteryType.lotofacil => 'lotofacil',
  };

  String get bundledAssetPath => switch (this) {
    LotteryType.megasena => 'assets/data/megasena_history.json',
    LotteryType.lotofacil => 'assets/data/lotofacil_history.json',
  };

  String get cacheFileName => switch (this) {
    LotteryType.megasena => 'draws_cache.json',
    LotteryType.lotofacil => 'lotofacil_draws_cache.json',
  };

  int get poolSize => switch (this) {
    LotteryType.megasena => 60,
    LotteryType.lotofacil => 25,
  };

  int get drawSize => switch (this) {
    LotteryType.megasena => 6,
    LotteryType.lotofacil => 15,
  };

  int get minPick => switch (this) {
    LotteryType.megasena => 6,
    LotteryType.lotofacil => 15,
  };

  int get maxPick => 20;

  int get maxGeneratorPick => switch (this) {
    LotteryType.megasena => 15,
    LotteryType.lotofacil => 20,
  };

  int get gridColumns => switch (this) {
    LotteryType.megasena => 6,
    LotteryType.lotofacil => 5,
  };

  int get bandSize => switch (this) {
    LotteryType.megasena => 10,
    LotteryType.lotofacil => 5,
  };

  /// Hit counts that win an official prize.
  List<int> get prizeHits => switch (this) {
    LotteryType.megasena => const [6, 5, 4],
    LotteryType.lotofacil => const [15, 14, 13, 12, 11],
  };

  /// Hit counts tracked/displayed in game analysis chips.
  List<int> get trackedHits => switch (this) {
    LotteryType.megasena => const [6, 5, 4, 3],
    LotteryType.lotofacil => const [15, 14, 13, 12, 11],
  };

  /// Hit count that represents the jackpot (already-drawn check).
  int get jackpotHits => drawSize;

  /// Hit count where UI highlights in gold (prize threshold worth celebrating).
  int get bigHitThreshold => switch (this) {
    LotteryType.megasena => 4,
    LotteryType.lotofacil => 13,
  };

  double get defaultSingleBetPrice => switch (this) {
    LotteryType.megasena => 6.00,
    LotteryType.lotofacil => 3.50,
  };

  String hitLabel(int hits) => switch (this) {
    LotteryType.megasena => switch (hits) {
      6 => 'Sena',
      5 => 'Quina',
      4 => 'Quadra',
      3 => 'Terno',
      _ => acertosLabel(hits),
    },
    LotteryType.lotofacil => '$hits pts',
  };

  String hitFullLabel(int hits) => switch (this) {
    LotteryType.megasena => switch (hits) {
      6 => 'Sena (6)',
      5 => 'Quina (5)',
      4 => 'Quadra (4)',
      3 => 'Terno (3)',
      _ => acertosLabel(hits),
    },
    LotteryType.lotofacil => acertosLabel(hits),
  };

  String get specialLabel => switch (this) {
    LotteryType.megasena => 'Mega da Virada / Especial',
    LotteryType.lotofacil => 'Independência / Especial',
  };

  int get totalCombinations => switch (this) {
    LotteryType.megasena => 50063860, // C(60, 6)
    LotteryType.lotofacil => 3268760, // C(25, 15)
  };

  Color get brandColor => switch (this) {
    LotteryType.megasena => const Color(0xFF009739),
    LotteryType.lotofacil => const Color(0xFF930089),
  };

  Color get brandDarkColor => switch (this) {
    LotteryType.megasena => const Color(0xFF065F31),
    LotteryType.lotofacil => const Color(0xFF5A0054),
  };

  Color get brandLightColor => switch (this) {
    LotteryType.megasena => const Color(0xFF22B864),
    LotteryType.lotofacil => const Color(0xFFC84BC0),
  };

  List<Color> get heroGradient => switch (this) {
    LotteryType.megasena => const [
      Color(0xFF009B3A),
      Color(0xFF00702D),
      Color(0xFF044421),
    ],
    LotteryType.lotofacil => const [
      Color(0xFFA30098),
      Color(0xFF7B0072),
      Color(0xFF470042),
    ],
  };

  static LotteryType fromId(String? raw) {
    if (raw == 'lotofacil') return LotteryType.lotofacil;
    return LotteryType.megasena;
  }
}

/// "1 acerto", "0 acertos", "4 acertos".
String acertosLabel(int n) => '$n ${n == 1 ? 'acerto' : 'acertos'}';
