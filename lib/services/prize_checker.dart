import '../models/bolao.dart';
import '../models/draw.dart';
import '../models/lottery_type.dart';
import '../models/saved_game.dart';
import 'analytics_service.dart';
import 'formatters.dart';

class PrizeTierWin {
  const PrizeTierWin({
    required this.hitCount,
    required this.winningCombos,
    required this.unitPrize,
  });

  final int hitCount;
  final int winningCombos;
  final double unitPrize;

  double get subtotal => winningCombos * unitPrize;
}

class WinningEntry {
  const WinningEntry({
    required this.name,
    required this.lottery,
    required this.concurso,
    required this.bestHitCount,
    required this.totalPrize,
    required this.tierWins,
    required this.isBolao,
    this.totalQuotas = 0,
  });

  final String name;
  final LotteryType lottery;
  final int concurso;
  final int bestHitCount;
  final double totalPrize;
  final List<PrizeTierWin> tierWins;
  final bool isBolao;
  final int totalQuotas;

  double get prizePerQuota =>
      isBolao && totalQuotas > 0 ? totalPrize / totalQuotas : 0;
}

class PrizeChecker {
  PrizeChecker._();

  /// Computes exact official Caixa prize breakdown for a single OR multiple bet.
  /// Example: Mega-Sena 7 numbers hitting 5 -> 2 Quinas + 5 Quadras.
  static List<PrizeTierWin> calculateMultiBetBreakdown({
    required int ticketSize,
    required int hits,
    required MegaDraw draw,
    required LotteryType lottery,
  }) {
    final wins = <PrizeTierWin>[];
    for (final k in lottery.prizeHits) {
      final count =
          binomial(hits, k) * binomial(ticketSize - hits, lottery.drawSize - k);
      if (count > 0) {
        final tier = draw.prizeForHits(k, lottery: lottery);
        wins.add(
          PrizeTierWin(
            hitCount: k,
            winningCombos: count,
            unitPrize: tier?.prizeValue ?? 0,
          ),
        );
      }
    }
    return wins;
  }

  static List<WinningEntry> findWinnersForDraw({
    required MegaDraw draw,
    required LotteryType lottery,
    required List<SavedGame> games,
    required List<Bolao> boloes,
    bool includeBoloes = true,
  }) {
    final winners = <WinningEntry>[];
    final minPrizeHit = lottery.prizeHits.reduce((a, b) => a < b ? a : b);

    for (final g in games) {
      if (g.lottery != lottery || !g.participatesIn(draw.concurso)) continue;
      final hits = draw.countMatchesWithMask(g.numberMask);
      if (hits >= minPrizeHit) {
        final breakdown = calculateMultiBetBreakdown(
          ticketSize: g.numbers.length,
          hits: hits,
          draw: draw,
          lottery: lottery,
        );
        final total = breakdown.fold<double>(0, (s, w) => s + w.subtotal);
        winners.add(
          WinningEntry(
            name: g.name,
            lottery: lottery,
            concurso: draw.concurso,
            bestHitCount: hits > lottery.drawSize ? lottery.drawSize : hits,
            totalPrize: total,
            tierWins: breakdown,
            isBolao: false,
          ),
        );
      }
    }

    if (includeBoloes) {
      for (final b in boloes) {
        if (b.lottery != lottery) continue;
        if (b.targetConcurso != null && b.targetConcurso != draw.concurso) {
          continue;
        }
        var bestHit = 0;
        var totalPrize = 0.0;
        final combined = <int, PrizeTierWin>{};

        for (final nums in b.games) {
          final mask = AnalyticsService.computeMask(nums);
          final hits = draw.countMatchesWithMask(mask);
          if (hits >= minPrizeHit) {
            if (hits > bestHit) bestHit = hits;
            final breakdown = calculateMultiBetBreakdown(
              ticketSize: nums.length,
              hits: hits,
              draw: draw,
              lottery: lottery,
            );
            for (final w in breakdown) {
              totalPrize += w.subtotal;
              final prev = combined[w.hitCount];
              if (prev == null) {
                combined[w.hitCount] = w;
              } else {
                combined[w.hitCount] = PrizeTierWin(
                  hitCount: w.hitCount,
                  winningCombos: prev.winningCombos + w.winningCombos,
                  unitPrize: w.unitPrize,
                );
              }
            }
          }
        }

        if (bestHit >= minPrizeHit) {
          final sortedTiers = combined.values.toList()
            ..sort((a, b) => b.hitCount.compareTo(a.hitCount));
          winners.add(
            WinningEntry(
              name: b.name,
              lottery: lottery,
              concurso: draw.concurso,
              bestHitCount: bestHit > lottery.drawSize
                  ? lottery.drawSize
                  : bestHit,
              totalPrize: totalPrize,
              tierWins: sortedTiers,
              isBolao: true,
              totalQuotas: b.totalQuotas,
            ),
          );
        }
      }
    }

    winners.sort((a, b) {
      final hitCmp = b.bestHitCount.compareTo(a.bestHitCount);
      return hitCmp != 0 ? hitCmp : b.totalPrize.compareTo(a.totalPrize);
    });
    return winners;
  }

  static ({String title, String body}) formatPrizeNotification({
    required LotteryType lottery,
    required int concurso,
    required List<WinningEntry> winners,
  }) {
    final totalPrize = winners.fold<double>(0, (s, w) => s + w.totalPrize);
    final lines = <String>[];
    for (final w in winners.take(6)) {
      final prefix = w.isBolao ? 'Bolão ${w.name}' : w.name;
      final label = lottery.hitLabel(w.bestHitCount).toUpperCase();
      final valStr = w.totalPrize > 0 ? ' — ${formatCurrency(w.totalPrize)}' : '';
      final quotaStr = w.isBolao && w.totalQuotas > 0 && w.totalPrize > 0
          ? ' (${formatCurrency(w.prizePerQuota)}/cota)'
          : '';
      lines.add('• $prefix: $label (${acertosLabel(w.bestHitCount)})$valStr$quotaStr');
    }
    if (winners.length > 6) {
      lines.add('• +${winners.length - 6} outro(s) jogo(s) premiado(s)!');
    }
    if (totalPrize > 0 && winners.length > 1) {
      lines.add('Total estimado: ${formatCurrency(totalPrize)}');
    }
    return (
      title: '🎉 Você ganhou na ${lottery.displayName}! (Conc. $concurso)',
      body: lines.join('\n'),
    );
  }
}
