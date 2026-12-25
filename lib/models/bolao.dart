import 'lottery_type.dart';
import '../services/formatters.dart';

class BolaoParticipant {
  const BolaoParticipant({
    required this.id,
    required this.name,
    required this.quotas,
    this.paid = false,
  });

  final String id;
  final String name;
  final int quotas;
  final bool paid;

  BolaoParticipant copyWith({
    String? id,
    String? name,
    int? quotas,
    bool? paid,
  }) {
    return BolaoParticipant(
      id: id ?? this.id,
      name: name ?? this.name,
      quotas: quotas ?? this.quotas,
      paid: paid ?? this.paid,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'quotas': quotas,
    'paid': paid,
  };

  factory BolaoParticipant.fromJson(Map<String, dynamic> json) {
    return BolaoParticipant(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Participante').toString(),
      quotas: ((json['quotas'] as num?)?.toInt() ?? 1).clamp(1, 1000),
      paid: json['paid'] == true,
    );
  }
}

class Bolao {
  const Bolao({
    required this.id,
    required this.name,
    required this.lottery,
    required this.games,
    required this.participants,
    required this.createdAt,
    this.targetConcurso,
    this.extraCost = 0,
    this.manualPrizeAmount,
    this.notes = '',
  });

  final String id;
  final String name;
  final LotteryType lottery;
  final List<List<int>> games;
  final List<BolaoParticipant> participants;
  final DateTime createdAt;
  final int? targetConcurso;
  final double extraCost;
  final double? manualPrizeAmount;
  final String notes;

  int get totalQuotas =>
      participants.fold<int>(0, (sum, p) => sum + p.quotas);

  int get paidQuotas => participants
      .where((p) => p.paid)
      .fold<int>(0, (sum, p) => sum + p.quotas);

  int totalSimpleBets() {
    var total = 0;
    for (final g in games) {
      total += binomial(g.length, lottery.drawSize);
    }
    return total;
  }

  double totalCost(double singleBetPrice) {
    return totalSimpleBets() * singleBetPrice + extraCost;
  }

  double costPerQuota(double singleBetPrice) {
    final q = totalQuotas;
    if (q <= 0) return 0;
    return totalCost(singleBetPrice) / q;
  }

  double collectedAmount(double singleBetPrice) {
    return paidQuotas * costPerQuota(singleBetPrice);
  }

  double pendingAmount(double singleBetPrice) {
    return (totalCost(singleBetPrice) - collectedAmount(singleBetPrice))
        .clamp(0, double.infinity);
  }

  double prizeShareFor(BolaoParticipant p, double totalPrize) {
    final q = totalQuotas;
    if (q <= 0 || totalPrize <= 0) return 0;
    return totalPrize * (p.quotas / q);
  }

  Bolao copyWith({
    String? id,
    String? name,
    LotteryType? lottery,
    List<List<int>>? games,
    List<BolaoParticipant>? participants,
    DateTime? createdAt,
    int? targetConcurso,
    bool clearTargetConcurso = false,
    double? extraCost,
    double? manualPrizeAmount,
    bool clearManualPrize = false,
    String? notes,
  }) {
    return Bolao(
      id: id ?? this.id,
      name: name ?? this.name,
      lottery: lottery ?? this.lottery,
      games: games ?? this.games,
      participants: participants ?? this.participants,
      createdAt: createdAt ?? this.createdAt,
      targetConcurso: clearTargetConcurso
          ? null
          : (targetConcurso ?? this.targetConcurso),
      extraCost: extraCost ?? this.extraCost,
      manualPrizeAmount: clearManualPrize
          ? null
          : (manualPrizeAmount ?? this.manualPrizeAmount),
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'lottery': lottery.id,
    'games': games,
    'participants': participants.map((e) => e.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
    'targetConcurso': targetConcurso,
    'extraCost': extraCost,
    'manualPrizeAmount': manualPrizeAmount,
    'notes': notes,
  };

  factory Bolao.fromJson(Map<String, dynamic> json) {
    final gamesRaw = (json['games'] as List<dynamic>? ?? const []);
    final games = gamesRaw
        .map(
          (g) => (g as List<dynamic>).map((e) => (e as num).toInt()).toList()
            ..sort(),
        )
        .toList();
    final partsRaw = (json['participants'] as List<dynamic>? ?? const []);
    final participants = partsRaw
        .map((e) => BolaoParticipant.fromJson(e as Map<String, dynamic>))
        .toList();
    return Bolao(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Bolão').toString(),
      lottery: LotteryType.fromId(json['lottery']?.toString()),
      games: games,
      participants: participants,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      targetConcurso: (json['targetConcurso'] as num?)?.toInt(),
      extraCost: (json['extraCost'] as num?)?.toDouble() ?? 0,
      manualPrizeAmount: (json['manualPrizeAmount'] as num?)?.toDouble(),
      notes: (json['notes'] ?? '').toString(),
    );
  }
}
