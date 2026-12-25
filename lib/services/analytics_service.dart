import 'dart:math';

import '../models/draw.dart';
import '../models/lottery_type.dart';
import '../models/saved_game.dart';
import 'formatters.dart';

class NumberStat {
  const NumberStat({
    required this.number,
    required this.frequency,
    required this.percentage,
    required this.lastConcurso,
    required this.delay,
    required this.recent30Count,
    required this.totalDraws,
  });

  final int number;
  final int frequency;
  final double percentage;
  final int lastConcurso;
  final int delay;
  final int recent30Count;
  final int totalDraws;
}

class ComboFrequency {
  const ComboFrequency({required this.numbers, required this.count});
  final List<int> numbers;
  final int count;
}

class PrizePoint {
  const PrizePoint({
    required this.concurso,
    required this.label,
    required this.value,
    required this.accumulated,
  });
  final int concurso;
  final String label;
  final double value;
  final bool accumulated;
}

class DrawMatch {
  const DrawMatch({
    required this.draw,
    required this.hitCount,
    required this.matchedNumbers,
    required this.estimatedPrize,
  });

  final MegaDraw draw;
  final int hitCount;
  final List<int> matchedNumbers;
  final double estimatedPrize;
}

class GameCheckResult {
  const GameCheckResult({
    required this.lottery,
    required this.numbers,
    required this.totalDrawsChecked,
    required this.countsByHits,
    required this.matchesByHits,
    required this.futureMatches,
    required this.bestHitCount,
    required this.bestHitDraw,
    required this.exactSenaMatches,
  });

  final LotteryType lottery;
  final List<int> numbers;
  final int totalDrawsChecked;
  final Map<int, int> countsByHits;
  final Map<int, List<DrawMatch>> matchesByHits;
  final List<DrawMatch> futureMatches;
  final int bestHitCount;
  final MegaDraw? bestHitDraw;
  final List<DrawMatch> exactSenaMatches;

  bool get hasAlreadyWonSena => exactSenaMatches.isNotEmpty;
  int countFor(int hits) => countsByHits[hits] ?? 0;

  // Backward-compatible Mega-Sena getters
  int get senaCount => countsByHits[6] ?? 0;
  int get quinaCount => countsByHits[5] ?? 0;
  int get quadraCount => countsByHits[4] ?? 0;
  int get ternoCount => countsByHits[3] ?? 0;
}

class OddsRow {
  const OddsRow({
    required this.count,
    required this.equivalentSimpleBets,
    required this.price,
    required this.oddsByHits,
  });

  final int count;
  final int equivalentSimpleBets;
  final double price;
  final Map<int, double> oddsByHits;

  double get senaOdds => oddsByHits[6] ?? 0;
  double get quinaOdds => oddsByHits[5] ?? 0;
  double get quadraOdds => oddsByHits[4] ?? 0;
}

class ReplacementSuggestion {
  const ReplacementSuggestion({
    required this.removeNumber,
    required this.addNumber,
    required this.stat,
    required this.newNumbers,
    required this.isUnseen,
    required this.quadraCount,
    required this.quinaCount,
    required this.ternoCount,
    required this.reason,
  });

  final int removeNumber;
  final int addNumber;
  final NumberStat stat;
  final List<int> newNumbers;
  final bool isUnseen;
  final int quadraCount;
  final int quinaCount;
  final int ternoCount;
  final String reason;
}

enum GeneratorMode {
  randomUnseen('Aleatório Inédito', 'Combinação ao acaso, nunca sorteada'),
  balanced('Equilibrado', 'Pares/ímpares e soma na faixa mais comum'),
  coldLeastFrequent(
    'Menos Sorteadas',
    'Prioriza dezenas que saíram menos no histórico',
  ),
  mostDelayed('Mais Atrasadas', 'Prioriza dezenas há mais concursos sem sair'),
  hotMostFrequent(
    'Mais Sorteadas',
    'Prioriza dezenas com maior frequência histórica',
  );

  const GeneratorMode(this.label, this.subtitle);
  final String label;
  final String subtitle;
}

enum StatsPeriod {
  all('Tudo'),
  last30('Últ. 30'),
  last100('Últ. 100'),
  last500('Últ. 500'),
  d2020('2020+'),
  d2010('2010–19'),
  d2000('2000–09'),
  d1990('1996–99');

  const StatsPeriod(this.label);
  final String label;

  List<MegaDraw> filter(List<MegaDraw> draws) {
    if (this == StatsPeriod.all) return draws;
    final ordered = List<MegaDraw>.from(draws)
      ..sort((a, b) => b.concurso.compareTo(a.concurso));
    return switch (this) {
      StatsPeriod.all => ordered,
      StatsPeriod.last30 => ordered.take(30).toList(),
      StatsPeriod.last100 => ordered.take(100).toList(),
      StatsPeriod.last500 => ordered.take(500).toList(),
      StatsPeriod.d2020 =>
        ordered.where((d) => parseYearFromBrDate(d.date) >= 2020).toList(),
      StatsPeriod.d2010 => ordered.where((d) {
        final y = parseYearFromBrDate(d.date);
        return y >= 2010 && y <= 2019;
      }).toList(),
      StatsPeriod.d2000 => ordered.where((d) {
        final y = parseYearFromBrDate(d.date);
        return y >= 2000 && y <= 2009;
      }).toList(),
      StatsPeriod.d1990 => ordered.where((d) {
        final y = parseYearFromBrDate(d.date);
        return y >= 1990 && y <= 1999;
      }).toList(),
    };
  }
}

class HistoryStats {
  const HistoryStats({
    required this.lottery,
    required this.totalDraws,
    required this.latestConcurso,
    required this.oldestConcurso,
    required this.accumulatedCount,
    required this.specialCount,
    required this.byNumber,
    required this.mostFrequent,
    required this.leastFrequent,
    required this.mostDelayed,
    required this.evenOddDistribution,
    required this.avgSum,
    required this.minSum,
    required this.maxSum,
    required this.sumBuckets,
    required this.bandCounts,
    required this.topPairs,
    required this.topTriplets,
    required this.recentPrizeTrend,
    required this.biggestPrize,
    required this.biggestPrizeDraw,
  });

  final LotteryType lottery;
  final int totalDraws;
  final int latestConcurso;
  final int oldestConcurso;
  final int accumulatedCount;
  final int specialCount;
  final Map<int, NumberStat> byNumber;
  final List<NumberStat> mostFrequent;
  final List<NumberStat> leastFrequent;
  final List<NumberStat> mostDelayed;
  final Map<int, int> evenOddDistribution;
  final double avgSum;
  final int minSum;
  final int maxSum;
  final Map<String, int> sumBuckets;
  final Map<String, int> bandCounts;
  final List<ComboFrequency> topPairs;
  final List<ComboFrequency> topTriplets;
  final List<PrizePoint> recentPrizeTrend;
  final double biggestPrize;
  final MegaDraw? biggestPrizeDraw;

  factory HistoryStats.empty({LotteryType lottery = LotteryType.megasena}) =>
      HistoryStats(
        lottery: lottery,
        totalDraws: 0,
        latestConcurso: 0,
        oldestConcurso: 0,
        accumulatedCount: 0,
        specialCount: 0,
        byNumber: {
          for (var i = 1; i <= lottery.poolSize; i++)
            i: NumberStat(
              number: i,
              frequency: 0,
              percentage: 0,
              lastConcurso: 0,
              delay: 0,
              recent30Count: 0,
              totalDraws: 0,
            ),
        },
        mostFrequent: const [],
        leastFrequent: const [],
        mostDelayed: const [],
        evenOddDistribution: const {},
        avgSum: 0,
        minSum: 0,
        maxSum: 0,
        sumBuckets: const {},
        bandCounts: const {},
        topPairs: const [],
        topTriplets: const [],
        recentPrizeTrend: const [],
        biggestPrize: 0,
        biggestPrizeDraw: null,
      );
}

class AnalyticsService {
  AnalyticsService._();

  static int computeMask(Iterable<int> numbers) {
    var mask = 0;
    for (final n in numbers) {
      if (n >= 1 && n <= 60) {
        mask |= (1 << (n - 1));
      }
    }
    return mask;
  }

  static HistoryStats computeStats(
    List<MegaDraw> draws, {
    LotteryType lottery = LotteryType.megasena,
  }) {
    if (draws.isEmpty) return HistoryStats.empty(lottery: lottery);

    final ordered = List<MegaDraw>.from(draws)
      ..sort((a, b) => b.concurso.compareTo(a.concurso));

    final pool = lottery.poolSize;
    final bandSize = lottery.bandSize;
    final freq = List<int>.filled(pool + 1, 0);
    final recent30 = List<int>.filled(pool + 1, 0);
    final lastConcurso = List<int>.filled(pool + 1, 0);
    final lastSeenIdx = List<int>.filled(pool + 1, -1);

    final evenOdd = <int, int>{};
    final bandCounts = <String, int>{};
    for (var start = 1; start <= pool; start += bandSize) {
      final end = (start + bandSize - 1).clamp(start, pool);
      bandCounts['${pad2(start)}–${pad2(end)}'] = 0;
    }

    final sumBuckets = lottery == LotteryType.megasena
        ? <String, int>{
            'Até 120': 0,
            '121–155': 0,
            '156–185': 0,
            '186–215': 0,
            '216–250': 0,
            '251+': 0,
          }
        : <String, int>{
            'Até 165': 0,
            '166–185': 0,
            '186–200': 0,
            '201–215': 0,
            '216–235': 0,
            '236+': 0,
          };

    final pairCounts = <int, int>{};
    final tripletCounts = <int, int>{};
    final computeTriplets = ordered.length <= 1200 || lottery == LotteryType.megasena;

    var sumTotal = 0;
    var minSum = 99999;
    var maxSum = 0;
    var accumulated = 0;
    var special = 0;
    var biggestPrize = 0.0;
    MegaDraw? biggestPrizeDraw;

    for (var i = 0; i < ordered.length; i++) {
      final d = ordered[i];
      if (d.accumulated) accumulated++;
      if (d.isSpecial) special++;

      final jackpot = d.prizeForHits(lottery.jackpotHits, lottery: lottery);
      if (jackpot != null &&
          jackpot.winners > 0 &&
          jackpot.prizeValue > biggestPrize) {
        biggestPrize = jackpot.prizeValue;
        biggestPrizeDraw = d;
      }

      var evens = 0;
      var drawSum = 0;
      final nums = d.numbers;
      for (final n in nums) {
        if (n < 1 || n > pool) continue;
        freq[n]++;
        if (i < 30) recent30[n]++;
        if (lastSeenIdx[n] == -1) {
          lastSeenIdx[n] = i;
          lastConcurso[n] = d.concurso;
        }
        if (n.isEven) evens++;
        drawSum += n;

        final bStart = ((n - 1) ~/ bandSize) * bandSize + 1;
        final bEnd = (bStart + bandSize - 1).clamp(bStart, pool);
        final bKey = '${pad2(bStart)}–${pad2(bEnd)}';
        bandCounts[bKey] = (bandCounts[bKey] ?? 0) + 1;
      }

      // Count pairs (always fast even for Lotofácil with 15 choose 2 = 105!)
      for (var a = 0; a < nums.length; a++) {
        final na = nums[a];
        if (na > pool) continue;
        for (var b = a + 1; b < nums.length; b++) {
          final nb = nums[b];
          if (nb > pool) continue;
          final pKey = na * 100 + nb;
          pairCounts[pKey] = (pairCounts[pKey] ?? 0) + 1;
          if (computeTriplets && i < 600) {
            for (var c = b + 1; c < nums.length; c++) {
              final nc = nums[c];
              if (nc > pool) continue;
              final tKey = (na * 10000) + (nb * 100) + nc;
              tripletCounts[tKey] = (tripletCounts[tKey] ?? 0) + 1;
            }
          }
        }
      }

      evenOdd[evens] = (evenOdd[evens] ?? 0) + 1;
      sumTotal += drawSum;
      if (drawSum < minSum) minSum = drawSum;
      if (drawSum > maxSum) maxSum = drawSum;

      if (lottery == LotteryType.megasena) {
        if (drawSum <= 120) {
          sumBuckets['Até 120'] = sumBuckets['Até 120']! + 1;
        } else if (drawSum <= 155) {
          sumBuckets['121–155'] = sumBuckets['121–155']! + 1;
        } else if (drawSum <= 185) {
          sumBuckets['156–185'] = sumBuckets['156–185']! + 1;
        } else if (drawSum <= 215) {
          sumBuckets['186–215'] = sumBuckets['186–215']! + 1;
        } else if (drawSum <= 250) {
          sumBuckets['216–250'] = sumBuckets['216–250']! + 1;
        } else {
          sumBuckets['251+'] = sumBuckets['251+']! + 1;
        }
      } else {
        if (drawSum <= 165) {
          sumBuckets['Até 165'] = sumBuckets['Até 165']! + 1;
        } else if (drawSum <= 185) {
          sumBuckets['166–185'] = sumBuckets['166–185']! + 1;
        } else if (drawSum <= 200) {
          sumBuckets['186–200'] = sumBuckets['186–200']! + 1;
        } else if (drawSum <= 215) {
          sumBuckets['201–215'] = sumBuckets['201–215']! + 1;
        } else if (drawSum <= 235) {
          sumBuckets['216–235'] = sumBuckets['216–235']! + 1;
        } else {
          sumBuckets['236+'] = sumBuckets['236+']! + 1;
        }
      }
    }

    final total = ordered.length;
    final byNumber = <int, NumberStat>{};
    for (var n = 1; n <= pool; n++) {
      byNumber[n] = NumberStat(
        number: n,
        frequency: freq[n],
        percentage: (freq[n] / total) * 100.0,
        lastConcurso: lastConcurso[n],
        delay: lastSeenIdx[n] == -1 ? total : lastSeenIdx[n],
        recent30Count: recent30[n],
        totalDraws: total,
      );
    }

    final allStats = byNumber.values.toList();
    final mostFreq = List<NumberStat>.from(allStats)
      ..sort((a, b) {
        final cmp = b.frequency.compareTo(a.frequency);
        return cmp != 0 ? cmp : a.number.compareTo(b.number);
      });
    final leastFreq = List<NumberStat>.from(allStats)
      ..sort((a, b) {
        final cmp = a.frequency.compareTo(b.frequency);
        return cmp != 0 ? cmp : a.number.compareTo(b.number);
      });
    final mostDelayed = List<NumberStat>.from(allStats)
      ..sort((a, b) {
        final cmp = b.delay.compareTo(a.delay);
        return cmp != 0 ? cmp : a.number.compareTo(b.number);
      });

    final topPairsEntries = pairCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topPairs = topPairsEntries.take(8).map((e) {
      final a = e.key ~/ 100;
      final b = e.key % 100;
      return ComboFrequency(numbers: [a, b], count: e.value);
    }).toList();

    final topTripletEntries = tripletCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topTriplets = topTripletEntries.take(6).map((e) {
      final a = e.key ~/ 10000;
      final rem = e.key % 10000;
      final b = rem ~/ 100;
      final c = rem % 100;
      return ComboFrequency(numbers: [a, b, c], count: e.value);
    }).toList();

    // Recent 25 draws prize trend (oldest -> newest)
    final trendSource = ordered.take(25).toList().reversed.toList();
    final trend = <PrizePoint>[];
    for (final d in trendSource) {
      final jp = d.prizeForHits(lottery.jackpotHits, lottery: lottery);
      final val = d.nextEstimatedPrize > 0 && d.accumulated
          ? d.nextEstimatedPrize
          : (jp?.prizeValue ?? d.nextEstimatedPrize);
      if (val > 0) {
        trend.add(
          PrizePoint(
            concurso: d.concurso,
            label: '${d.concurso}',
            value: val,
            accumulated: d.accumulated,
          ),
        );
      }
    }

    return HistoryStats(
      lottery: lottery,
      totalDraws: total,
      latestConcurso: ordered.first.concurso,
      oldestConcurso: ordered.last.concurso,
      accumulatedCount: accumulated,
      specialCount: special,
      byNumber: byNumber,
      mostFrequent: mostFreq,
      leastFrequent: leastFreq,
      mostDelayed: mostDelayed,
      evenOddDistribution: evenOdd,
      avgSum: sumTotal / total,
      minSum: minSum == 99999 ? 0 : minSum,
      maxSum: maxSum,
      sumBuckets: sumBuckets,
      bandCounts: bandCounts,
      topPairs: topPairs,
      topTriplets: topTriplets,
      recentPrizeTrend: trend,
      biggestPrize: biggestPrize,
      biggestPrizeDraw: biggestPrizeDraw,
    );
  }

  static GameCheckResult checkNumbers(
    List<int> numbers,
    List<MegaDraw> draws, {
    LotteryType lottery = LotteryType.megasena,
    int? registeredAfterConcurso,
    int? targetConcurso,
    bool trackAllFuture = true,
  }) {
    final sorted = List<int>.from(numbers)..sort();
    final mask = computeMask(sorted);
    final jackpot = lottery.jackpotHits;
    final minTracked = lottery.trackedHits.reduce(min);

    final counts = <int, int>{for (var i = 0; i <= jackpot; i++) i: 0};
    final matchesByHits = <int, List<DrawMatch>>{
      for (final h in lottery.trackedHits) h: [],
    };
    final futureMatches = <DrawMatch>[];
    final exactMatches = <DrawMatch>[];

    var bestHit = 0;
    MegaDraw? bestDraw;

    for (final d in draws) {
      final hits = d.countMatchesWithMask(mask);
      final clamped = hits > jackpot ? jackpot : hits;
      counts[clamped] = (counts[clamped] ?? 0) + 1;

      if (clamped > bestHit ||
          (clamped == bestHit &&
              (bestDraw == null || d.concurso > bestDraw.concurso))) {
        bestHit = clamped;
        bestDraw = d;
      }

      final isFuture =
          (targetConcurso != null && d.concurso == targetConcurso) ||
          (trackAllFuture &&
              registeredAfterConcurso != null &&
              d.concurso > registeredAfterConcurso);

      if (clamped >= minTracked || isFuture) {
        final matched = d.numbers
            .where((n) => (mask & (1 << (n - 1))) != 0)
            .toList();
        final prize = lottery.prizeHits.contains(clamped)
            ? (d.prizeForHits(clamped, lottery: lottery)?.prizeValue ?? 0)
            : 0.0;
        final dm = DrawMatch(
          draw: d,
          hitCount: clamped,
          matchedNumbers: matched,
          estimatedPrize: prize,
        );
        if (matchesByHits.containsKey(clamped)) {
          matchesByHits[clamped]!.add(dm);
        }
        if (clamped == jackpot) {
          exactMatches.add(dm);
        }
        if (isFuture) {
          futureMatches.add(dm);
        }
      }
    }

    futureMatches.sort((a, b) => b.draw.concurso.compareTo(a.draw.concurso));
    exactMatches.sort((a, b) => b.draw.concurso.compareTo(a.draw.concurso));

    return GameCheckResult(
      lottery: lottery,
      numbers: sorted,
      totalDrawsChecked: draws.length,
      countsByHits: counts,
      matchesByHits: matchesByHits,
      futureMatches: futureMatches,
      bestHitCount: bestHit,
      bestHitDraw: bestDraw,
      exactSenaMatches: exactMatches,
    );
  }

  static GameCheckResult checkSavedGame(SavedGame game, List<MegaDraw> draws) {
    return checkNumbers(
      game.numbers,
      draws,
      lottery: game.lottery,
      registeredAfterConcurso: game.registeredAfterConcurso,
      targetConcurso: game.targetConcurso,
      trackAllFuture: game.trackAllFuture,
    );
  }

  static MegaDraw? findFirstSenaMatch(
    List<int> numbers,
    List<MegaDraw> draws, {
    LotteryType lottery = LotteryType.megasena,
  }) {
    if (numbers.length < lottery.minPick) return null;
    final mask = computeMask(numbers);
    final jackpot = lottery.jackpotHits;
    for (final d in draws) {
      if (d.countMatchesWithMask(mask) == jackpot) {
        return d;
      }
    }
    return null;
  }

  static List<({SavedGame game, DrawMatch match})> checkDrawAgainstGames(
    MegaDraw draw,
    List<SavedGame> games, {
    LotteryType lottery = LotteryType.megasena,
  }) {
    final results = <({SavedGame game, DrawMatch match})>[];
    for (final g in games) {
      if (g.lottery != lottery) continue;
      final hits = draw.countMatchesWithMask(g.numberMask);
      final matched = draw.numbers
          .where((n) => (g.numberMask & (1 << (n - 1))) != 0)
          .toList();
      final prize = lottery.prizeHits.contains(hits)
          ? (draw.prizeForHits(hits, lottery: lottery)?.prizeValue ?? 0)
          : 0.0;
      results.add((
        game: g,
        match: DrawMatch(
          draw: draw,
          hitCount: hits,
          matchedNumbers: matched,
          estimatedPrize: prize,
        ),
      ));
    }
    results.sort((a, b) => b.match.hitCount.compareTo(a.match.hitCount));
    return results;
  }

  static List<ReplacementSuggestion> suggestReplacements({
    required List<int> currentNumbers,
    required int removeNumber,
    required List<MegaDraw> draws,
    required HistoryStats stats,
    int limit = 8,
  }) {
    final lottery = stats.lottery;
    final pool = lottery.poolSize;
    final base = currentNumbers.where((n) => n != removeNumber).toSet();
    final candidates = <int>[
      for (var n = 1; n <= pool; n++)
        if (!base.contains(n) && n != removeNumber) n,
    ];

    final chosen = <int>[];
    final reasons = <int, String>{};

    void addCandidate(int n, String reason) {
      if (chosen.length >= limit || chosen.contains(n)) return;
      chosen.add(n);
      reasons[n] = reason;
    }

    for (final s in stats.leastFrequent.take(6)) {
      if (candidates.contains(s.number)) {
        addCandidate(s.number, 'Menos sorteada (${s.frequency}x)');
      }
    }
    for (final s in stats.mostDelayed.take(6)) {
      if (candidates.contains(s.number)) {
        addCandidate(s.number, 'Atrasada (${s.delay} concursos)');
      }
    }
    for (final s in stats.mostFrequent.take(4)) {
      if (candidates.contains(s.number)) {
        addCandidate(s.number, 'Mais sorteada (${s.frequency}x)');
      }
    }

    final suggestions = <ReplacementSuggestion>[];
    final h1 = lottery.trackedHits[1];
    final h2 = lottery.trackedHits[2];
    final h3 = lottery.trackedHits[3];

    for (final addNum in chosen) {
      final newNums = [...base, addNum]..sort();
      final res = checkNumbers(newNums, draws, lottery: lottery);
      suggestions.add(
        ReplacementSuggestion(
          removeNumber: removeNumber,
          addNumber: addNum,
          stat: stats.byNumber[addNum]!,
          newNumbers: newNums,
          isUnseen: !res.hasAlreadyWonSena,
          quinaCount: res.countFor(h1),
          quadraCount: res.countFor(h2),
          ternoCount: res.countFor(h3),
          reason: reasons[addNum] ?? 'Alternativa',
        ),
      );
    }

    suggestions.sort((a, b) {
      if (a.isUnseen != b.isUnseen) return a.isUnseen ? -1 : 1;
      return a.stat.frequency.compareTo(b.stat.frequency);
    });
    return suggestions;
  }

  static List<List<int>> generateUnseenGames({
    required int count,
    required int numbersPerGame,
    required GeneratorMode mode,
    required List<MegaDraw> draws,
    required HistoryStats stats,
    List<int> fixedNumbers = const [],
    Random? random,
  }) {
    final lottery = stats.lottery;
    final pool = lottery.poolSize;
    final rng = random ?? Random();
    final safeSize = numbersPerGame.clamp(lottery.minPick, lottery.maxPick);
    final fixed = fixedNumbers
        .where((n) => n >= 1 && n <= pool)
        .toSet()
        .take(safeSize - 1)
        .toList();

    final weights = _buildWeights(mode, stats);
    final results = <List<int>>[];
    final seenMasks = <int>{};

    for (var g = 0; g < count; g++) {
      List<int>? best;
      for (var attempt = 0; attempt < 250; attempt++) {
        final pick = _weightedSample(
          pool: pool,
          targetSize: safeSize,
          fixed: fixed,
          weights: weights,
          rng: rng,
        );
        pick.sort();
        final mask = computeMask(pick);
        if (seenMasks.contains(mask)) continue;

        final alreadyJackpot =
            findFirstSenaMatch(pick, draws, lottery: lottery) != null;
        if (alreadyJackpot) continue;

        if (mode == GeneratorMode.balanced && attempt < 180) {
          if (!_isBalanced(pick, lottery)) continue;
        }

        best = pick;
        seenMasks.add(mask);
        break;
      }

      if (best != null) {
        results.add(best);
      }
    }
    return results;
  }

  static List<double> _buildWeights(GeneratorMode mode, HistoryStats stats) {
    final pool = stats.lottery.poolSize;
    final w = List<double>.filled(pool + 1, 1.0);
    if (stats.totalDraws == 0) return w;

    switch (mode) {
      case GeneratorMode.randomUnseen:
      case GeneratorMode.balanced:
        return w;
      case GeneratorMode.coldLeastFrequent:
        final maxF = stats.mostFrequent.first.frequency.toDouble();
        final minF = stats.leastFrequent.first.frequency.toDouble();
        final span = (maxF - minF).clamp(1.0, 99999.0);
        for (var n = 1; n <= pool; n++) {
          final f = stats.byNumber[n]!.frequency.toDouble();
          final norm = (maxF - f) / span;
          w[n] = 0.25 + pow(norm, 2.2) * 6.0;
        }
        return w;
      case GeneratorMode.mostDelayed:
        final maxD = stats.mostDelayed.first.delay.toDouble().clamp(1.0, 999.0);
        for (var n = 1; n <= pool; n++) {
          final d = stats.byNumber[n]!.delay.toDouble();
          final norm = d / maxD;
          w[n] = 0.2 + pow(norm, 2.0) * 8.0;
        }
        return w;
      case GeneratorMode.hotMostFrequent:
        final maxF = stats.mostFrequent.first.frequency.toDouble();
        final minF = stats.leastFrequent.first.frequency.toDouble();
        final span = (maxF - minF).clamp(1.0, 99999.0);
        for (var n = 1; n <= pool; n++) {
          final f = stats.byNumber[n]!.frequency.toDouble();
          final norm = (f - minF) / span;
          w[n] = 0.25 + pow(norm, 2.2) * 6.0;
        }
        return w;
    }
  }

  static List<int> _weightedSample({
    required int pool,
    required int targetSize,
    required List<int> fixed,
    required List<double> weights,
    required Random rng,
  }) {
    final chosen = Set<int>.from(fixed);
    final candidates = <int>[
      for (var n = 1; n <= pool; n++)
        if (!chosen.contains(n)) n,
    ];

    while (chosen.length < targetSize && candidates.isNotEmpty) {
      var totalWeight = 0.0;
      for (final n in candidates) {
        totalWeight += weights[n];
      }
      var r = rng.nextDouble() * totalWeight;
      var pickedIdx = candidates.length - 1;
      for (var i = 0; i < candidates.length; i++) {
        r -= weights[candidates[i]];
        if (r <= 0) {
          pickedIdx = i;
          break;
        }
      }
      chosen.add(candidates.removeAt(pickedIdx));
    }
    return chosen.toList();
  }

  static bool _isBalanced(List<int> sorted, LotteryType lottery) {
    final k = sorted.length;
    final evens = sorted.where((n) => n.isEven).length;
    if (lottery == LotteryType.megasena) {
      final minEven = (k * 0.3).floor();
      final maxEven = (k * 0.7).ceil();
      if (evens < minEven || evens > maxEven) return false;
      final avg = sorted.reduce((a, b) => a + b) / k;
      if (avg < 22 || avg > 39) return false;
      final rows = sorted.map((n) => (n - 1) ~/ 10).toSet();
      if (rows.length < (k >= 6 ? 4 : 3)) return false;
      var consec = 1;
      for (var i = 1; i < sorted.length; i++) {
        if (sorted[i] == sorted[i - 1] + 1) {
          consec++;
          if (consec >= 3) return false;
        } else {
          consec = 1;
        }
      }
      return true;
    } else {
      // Lotofácil: 15..20 of 25 -> balanced ~40%-60% evens, mean around 12..14
      final ratio = evens / k;
      if (ratio < 0.38 || ratio > 0.62) return false;
      final avg = sorted.reduce((a, b) => a + b) / k;
      if (avg < 11.2 || avg > 14.8) return false;
      final rows = sorted.map((n) => (n - 1) ~/ 5).toSet();
      if (rows.length < 5) return false;
      return true;
    }
  }

  static List<OddsRow> buildOddsTable(
    double singleBetPrice, {
    LotteryType lottery = LotteryType.megasena,
  }) {
    final totalCombos = lottery.totalCombinations;
    final rows = <OddsRow>[];
    for (var m = lottery.minPick; m <= lottery.maxPick; m++) {
      final equiv = binomial(m, lottery.drawSize);
      final oddsMap = <int, double>{};
      for (final h in lottery.prizeHits) {
        final fav =
            binomial(m, h) *
            binomial(lottery.poolSize - m, lottery.drawSize - h);
        oddsMap[h] = fav > 0 ? totalCombos / fav : 0;
      }
      rows.add(
        OddsRow(
          count: m,
          equivalentSimpleBets: equiv,
          price: equiv * singleBetPrice,
          oddsByHits: oddsMap,
        ),
      );
    }
    return rows;
  }
}
