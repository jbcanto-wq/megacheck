import 'lottery_type.dart';

class SavedGame {
  SavedGame({
    required this.id,
    required this.name,
    required List<int> numbers,
    required this.createdAt,
    required this.registeredAfterConcurso,
    this.lottery = LotteryType.megasena,
    this.targetConcurso,
    this.trackAllFuture = true,
    this.notes = '',
  }) : numbers = List<int>.unmodifiable(List<int>.from(numbers)..sort()),
       numberMask = _computeMask(numbers);

  final String id;
  final String name;
  final List<int> numbers;
  final DateTime createdAt;
  final LotteryType lottery;

  /// Latest concurso that already existed when the user saved this game.
  /// Any draw with concurso > registeredAfterConcurso is a "future result".
  final int registeredAfterConcurso;

  /// Optional specific future concurso the user is playing this game on.
  final int? targetConcurso;

  /// If true, monitors every new concurso released after registration.
  final bool trackAllFuture;

  final String notes;
  final int numberMask;

  static int _computeMask(List<int> nums) {
    var mask = 0;
    for (final n in nums) {
      if (n >= 1 && n <= 60) {
        mask |= (1 << (n - 1));
      }
    }
    return mask;
  }

  /// Se o jogo está valendo para este concurso (para alertas de prêmio).
  bool participatesIn(int concurso) =>
      targetConcurso == concurso ||
      (trackAllFuture && concurso > registeredAfterConcurso);

  SavedGame copyWith({
    String? id,
    String? name,
    List<int>? numbers,
    DateTime? createdAt,
    LotteryType? lottery,
    int? registeredAfterConcurso,
    int? targetConcurso,
    bool clearTargetConcurso = false,
    bool? trackAllFuture,
    String? notes,
  }) {
    return SavedGame(
      id: id ?? this.id,
      name: name ?? this.name,
      numbers: numbers ?? this.numbers,
      createdAt: createdAt ?? this.createdAt,
      lottery: lottery ?? this.lottery,
      registeredAfterConcurso:
          registeredAfterConcurso ?? this.registeredAfterConcurso,
      targetConcurso: clearTargetConcurso
          ? null
          : (targetConcurso ?? this.targetConcurso),
      trackAllFuture: trackAllFuture ?? this.trackAllFuture,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'lottery': lottery.id,
      'numbers': numbers,
      'createdAt': createdAt.toIso8601String(),
      'registeredAfterConcurso': registeredAfterConcurso,
      'targetConcurso': targetConcurso,
      'trackAllFuture': trackAllFuture,
      'notes': notes,
    };
  }

  factory SavedGame.fromJson(Map<String, dynamic> json) {
    final lottery = LotteryType.fromId(json['lottery']?.toString());
    final nums = (json['numbers'] as List<dynamic>)
        .map((e) => (e as num).toInt())
        .where((e) => e >= 1 && e <= lottery.poolSize)
        .toSet()
        .toList()
      ..sort();
    return SavedGame(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Meu Jogo').toString(),
      numbers: nums,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      lottery: lottery,
      registeredAfterConcurso:
          (json['registeredAfterConcurso'] as num?)?.toInt() ?? 0,
      targetConcurso: (json['targetConcurso'] as num?)?.toInt(),
      trackAllFuture: json['trackAllFuture'] != false,
      notes: (json['notes'] ?? '').toString(),
    );
  }
}
