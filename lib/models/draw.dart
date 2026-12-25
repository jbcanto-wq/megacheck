import 'lottery_type.dart';

class PrizeTier {
  const PrizeTier({
    required this.tier,
    required this.winners,
    required this.prizeValue,
  });

  /// Mega-Sena: 1=Sena(6), 2=Quina(5), 3=Quadra(4)
  /// Lotofácil: 1=15, 2=14, 3=13, 4=12, 5=11
  final int tier;
  final int winners;
  final double prizeValue;

  String labelFor(LotteryType lottery) {
    final hits = hitCountFor(lottery);
    return lottery.hitFullLabel(hits);
  }

  int hitCountFor(LotteryType lottery) => lottery.drawSize + 1 - tier;

  // Backward-compatible Mega-Sena convenience getters
  String get label => switch (tier) {
    1 => 'Sena (6)',
    2 => 'Quina (5)',
    3 => 'Quadra (4)',
    _ => 'Faixa $tier',
  };

  int get hitCount => 7 - tier;

  List<dynamic> toCompactJson() => [tier, winners, prizeValue];

  factory PrizeTier.fromCompactJson(List<dynamic> json) {
    return PrizeTier(
      tier: (json[0] as num).toInt(),
      winners: (json[1] as num).toInt(),
      prizeValue: (json[2] as num).toDouble(),
    );
  }
}

class MegaDraw {
  MegaDraw({
    required this.concurso,
    required this.date,
    required List<int> numbers,
    List<int>? drawOrder,
    required this.accumulated,
    required this.prizes,
    this.isSpecial = false,
    this.location = '',
    this.revenue = 0,
    this.nextConcurso,
    this.nextDate = '',
    this.nextEstimatedPrize = 0,
  }) : numbers = List<int>.unmodifiable(List<int>.from(numbers)..sort()),
       drawOrder = List<int>.unmodifiable(
         drawOrder != null && drawOrder.length == numbers.length
             ? drawOrder
             : numbers,
       ),
       numberMask = _computeMask(numbers);

  final int concurso;
  final String date;
  final List<int> numbers;
  final List<int> drawOrder;
  final bool accumulated;
  final List<PrizeTier> prizes;
  final bool isSpecial;
  final String location;
  final double revenue;
  final int? nextConcurso;
  final String nextDate;
  final double nextEstimatedPrize;

  /// 60-bit mask for ultra-fast intersection checks (supports both 1..60 and 1..25).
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

  int countMatchesWithMask(int otherMask) {
    return _bitCount(numberMask & otherMask);
  }

  static int _bitCount(int x) {
    var v = x;
    var count = 0;
    while (v != 0) {
      v &= (v - 1);
      count++;
    }
    return count;
  }

  PrizeTier? prizeForHits(int hits, {LotteryType lottery = LotteryType.megasena}) {
    final targetTier = lottery.drawSize + 1 - hits;
    final maxTier = lottery.prizeHits.length;
    if (targetTier < 1 || targetTier > maxTier) return null;
    for (final p in prizes) {
      if (p.tier == targetTier) return p;
    }
    return null;
  }

  Map<String, dynamic> toCompactJson() {
    final map = <String, dynamic>{
      'c': concurso,
      'd': date,
      'n': numbers,
      'o': drawOrder,
      'a': accumulated,
      'p': prizes.map((e) => e.toCompactJson()).toList(),
    };
    if (isSpecial) map['e'] = true;
    if (location.isNotEmpty) map['l'] = location;
    if (revenue > 0) map['va'] = revenue;
    if (nextConcurso != null) map['np'] = nextConcurso;
    if (nextDate.isNotEmpty) map['dp'] = nextDate;
    if (nextEstimatedPrize > 0) map['ve'] = nextEstimatedPrize;
    return map;
  }

  factory MegaDraw.fromCompactJson(Map<String, dynamic> json) {
    final nums = (json['n'] as List<dynamic>)
        .map((e) => (e as num).toInt())
        .toList();
    final orderRaw = json['o'] as List<dynamic>?;
    final order = orderRaw?.map((e) => (e as num).toInt()).toList();
    final prizesRaw = json['p'] as List<dynamic>? ?? const [];
    final prizes = prizesRaw
        .map((e) => PrizeTier.fromCompactJson(e as List<dynamic>))
        .toList();

    return MegaDraw(
      concurso: (json['c'] as num).toInt(),
      date: (json['d'] ?? '').toString(),
      numbers: nums,
      drawOrder: order,
      accumulated: json['a'] == true,
      prizes: prizes,
      isSpecial: json['e'] == true,
      location: (json['l'] ?? '').toString(),
      revenue: (json['va'] as num?)?.toDouble() ?? 0,
      nextConcurso: (json['np'] as num?)?.toInt(),
      nextDate: (json['dp'] ?? '').toString(),
      nextEstimatedPrize: (json['ve'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Parses response from loteriascaixa-api.herokuapp.com (Mega-Sena & Lotofácil).
  factory MegaDraw.fromLoteriasApiJson(Map<String, dynamic> json) {
    final nums = (json['dezenas'] as List<dynamic>)
        .map((e) => int.parse(e.toString()))
        .toList();
    final orderRaw = json['dezenasOrdemSorteio'] as List<dynamic>?;
    final order = orderRaw?.map((e) => int.parse(e.toString())).toList();

    final premios = <PrizeTier>[];
    final rawPrem = json['premiacoes'] as List<dynamic>? ?? const [];
    for (final item in rawPrem) {
      final m = item as Map<String, dynamic>;
      final faixa = (m['faixa'] as num?)?.toInt() ?? 0;
      if (faixa >= 1 && faixa <= 5) {
        premios.add(
          PrizeTier(
            tier: faixa,
            winners: (m['ganhadores'] as num?)?.toInt() ?? 0,
            prizeValue: (m['valorPremio'] as num?)?.toDouble() ?? 0,
          ),
        );
      }
    }
    premios.sort((a, b) => a.tier.compareTo(b.tier));

    return MegaDraw(
      concurso: (json['concurso'] as num).toInt(),
      date: (json['data'] ?? '').toString(),
      numbers: nums,
      drawOrder: order,
      accumulated: json['acumulou'] == true,
      prizes: premios,
      isSpecial: json['concursoEspecial'] == true,
      location: (json['local'] ?? '').toString().trim(),
      revenue: (json['valorArrecadado'] as num?)?.toDouble() ?? 0,
      nextConcurso: (json['proximoConcurso'] as num?)?.toInt(),
      nextDate: (json['dataProximoConcurso'] ?? '').toString().trim(),
      nextEstimatedPrize:
          (json['valorEstimadoProximoConcurso'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Parses response from official Caixa API (Mega-Sena & Lotofácil).
  factory MegaDraw.fromCaixaApiJson(Map<String, dynamic> json) {
    final nums = (json['listaDezenas'] as List<dynamic>)
        .map((e) => int.parse(e.toString()))
        .toList();
    final orderRaw = json['dezenasSorteadasOrdemSorteio'] as List<dynamic>?;
    final order = orderRaw?.map((e) => int.parse(e.toString())).toList();

    final premios = <PrizeTier>[];
    final rawPrem = json['listaRateioPremio'] as List<dynamic>? ?? const [];
    for (final item in rawPrem) {
      final m = item as Map<String, dynamic>;
      final faixa = (m['faixa'] as num?)?.toInt() ?? 0;
      if (faixa >= 1 && faixa <= 5) {
        premios.add(
          PrizeTier(
            tier: faixa,
            winners: (m['numeroDeGanhadores'] as num?)?.toInt() ?? 0,
            prizeValue: (m['valorPremio'] as num?)?.toDouble() ?? 0,
          ),
        );
      }
    }
    premios.sort((a, b) => a.tier.compareTo(b.tier));

    final local = (json['localSorteio'] ?? '').toString().trim();
    final city = (json['nomeMunicipioUFSorteio'] ?? '').toString().trim();
    final locJoined = [local, city].where((e) => e.isNotEmpty).join(' em ');

    final especialRaw = json['indicadorConcursoEspecial'];
    final isEsp = especialRaw == 2 || especialRaw == true;

    return MegaDraw(
      concurso: (json['numero'] as num).toInt(),
      date: (json['dataApuracao'] ?? '').toString(),
      numbers: nums,
      drawOrder: order,
      accumulated: json['acumulado'] == true,
      prizes: premios,
      isSpecial: isEsp,
      location: locJoined,
      revenue: (json['valorArrecadado'] as num?)?.toDouble() ?? 0,
      nextConcurso: (json['numeroConcursoProximo'] as num?)?.toInt(),
      nextDate: (json['dataProximoConcurso'] ?? '').toString().trim(),
      nextEstimatedPrize:
          (json['valorEstimadoProximoConcurso'] as num?)?.toDouble() ?? 0,
    );
  }
}
