import 'package:material_ui/material_ui.dart';

import '../models/lottery_type.dart';
import '../models/saved_game.dart';
import '../services/analytics_service.dart';
import '../theme/app_theme.dart';
import 'lottery_ball.dart';

class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.game,
    required this.checkResult,
    required this.onTap,
    this.latestConcurso,
  });

  final SavedGame game;
  final GameCheckResult checkResult;
  final VoidCallback onTap;
  final int? latestConcurso;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lottery = game.lottery;
    final hasJackpot = checkResult.hasAlreadyWonSena;
    final latestMatch = checkResult.futureMatches.isNotEmpty
        ? checkResult.futureMatches.first
        : null;
    final ballVariant = hasJackpot
        ? BallVariant.danger
        : (lottery == LotteryType.lotofacil
              ? BallVariant.purple
              : BallVariant.emerald);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      game.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (hasJackpot)
                    StatusPill(
                      label: lottery == LotteryType.lotofacil
                          ? 'Já saiu 15!'
                          : 'Já saiu Sena!',
                      color: MegaColors.danger,
                      backgroundColor: MegaColors.dangerSoft,
                      icon: Icons.warning_amber_rounded,
                      fontSize: 11,
                    )
                  else
                    StatusPill(
                      label: 'Inédito',
                      color: isDark
                          ? lottery.brandLightColor
                          : lottery.brandDarkColor,
                      backgroundColor: lottery.brandColor.withValues(
                        alpha: 0.14,
                      ),
                      icon: Icons.verified_rounded,
                      fontSize: 11,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  for (final n in game.numbers)
                    LotteryBall(
                      number: n,
                      size: lottery == LotteryType.lotofacil ? 30 : 35,
                      variant: ballVariant,
                      showShadow: false,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final h in lottery.trackedHits.take(4))
                    _HitChip(
                      label: lottery.hitLabel(h),
                      count: checkResult.countFor(h),
                      highlight: checkResult.countFor(h) > 0 &&
                          lottery.prizeHits.contains(h),
                      color: h == lottery.jackpotHits
                          ? MegaColors.danger
                          : (h == lottery.jackpotHits - 1
                                ? MegaColors.goldDark
                                : lottery.brandColor),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    latestMatch != null
                        ? Icons.fiber_new_rounded
                        : Icons.schedule_rounded,
                    size: 16,
                    color: latestMatch != null
                        ? MegaColors.goldDark
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      latestMatch != null
                          ? 'Novo: ${acertosLabel(latestMatch.hitCount)} no Conc. ${latestMatch.draw.concurso}'
                          : game.targetConcurso != null
                              ? 'Aguardando Concurso ${game.targetConcurso}'
                              : 'Monitorando próximos sorteios',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: latestMatch != null
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: latestMatch != null
                            ? (isDark ? MegaColors.gold : MegaColors.goldDark)
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Text(
                    '${game.numbers.length} dezenas',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HitChip extends StatelessWidget {
  const _HitChip({
    required this.label,
    required this.count,
    required this.highlight,
    required this.color,
  });

  final String label;
  final int count;
  final bool highlight;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlight
            ? color.withValues(alpha: isDark ? 0.25 : 0.14)
            : (isDark ? MegaColors.cardDarkElevated : const Color(0xFFF2F5F3)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
          color: highlight
              ? (color == MegaColors.goldDark && isDark ? MegaColors.gold : color)
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
