import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/draw.dart';
import '../models/lottery_type.dart';
import '../models/saved_game.dart';
import '../services/analytics_service.dart';
import '../services/formatters.dart';
import '../services/platform_bridge.dart';
import '../theme/app_theme.dart';
import 'lottery_ball.dart';

class DrawCard extends StatelessWidget {
  const DrawCard({
    super.key,
    required this.draw,
    this.lottery = LotteryType.megasena,
    this.highlightNumbers = const {},
    this.onTap,
    this.showDrawOrder = false,
  });

  final MegaDraw draw;
  final LotteryType lottery;
  final Set<int> highlightNumbers;
  final VoidCallback? onTap;
  final bool showDrawOrder;

  @override
  Widget build(BuildContext context) {
    final jackpot = draw.prizeForHits(lottery.jackpotHits, lottery: lottery);
    final nums = showDrawOrder ? draw.drawOrder : draw.numbers;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final normalVariant = lottery == LotteryType.lotofacil
        ? BallVariant.purple
        : BallVariant.emerald;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Concurso ${draw.concurso}',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                      if (draw.isSpecial)
                        const StatusPill(
                          label: 'Especial',
                          color: MegaColors.goldDark,
                          backgroundColor: MegaColors.goldSoft,
                          icon: Icons.auto_awesome,
                          fontSize: 10.5,
                        ),
                      if (draw.accumulated)
                        StatusPill(
                          label: 'Acumulou',
                          color: isDark ? MegaColors.gold : const Color(0xFFB4690E),
                          backgroundColor: MegaColors.gold.withValues(alpha: 0.16),
                          fontSize: 10.5,
                        )
                      else if (jackpot != null && jackpot.winners > 0)
                        StatusPill(
                          label:
                              '${jackpot.winners} ${jackpot.winners == 1 ? 'ganhador' : 'ganhadores'}',
                          color: isDark
                              ? lottery.brandLightColor
                              : lottery.brandDarkColor,
                          backgroundColor: lottery.brandColor.withValues(
                            alpha: 0.14,
                          ),
                          fontSize: 10.5,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    draw.date,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (lottery == LotteryType.megasena)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final n in nums)
                      LotteryBall(
                        number: n,
                        size: 40,
                        variant: highlightNumbers.contains(n)
                            ? BallVariant.gold
                            : normalVariant,
                        showShadow: true,
                      ),
                  ],
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final n in nums)
                      LotteryBall(
                        number: n,
                        size: 33,
                        variant: highlightNumbers.contains(n)
                            ? BallVariant.gold
                            : normalVariant,
                        showShadow: false,
                      ),
                  ],
                ),
              if (jackpot != null &&
                  jackpot.winners > 0 &&
                  jackpot.prizeValue > 0) ...[
                const SizedBox(height: 10),
                Text(
                  '${lottery.hitLabel(lottery.jackpotHits)}: ${formatCurrency(jackpot.prizeValue)} por aposta',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ] else if (draw.accumulated && draw.nextEstimatedPrize > 0) ...[
                const SizedBox(height: 10),
                Text(
                  'Prêmio seguinte estimado: ${formatCompactCurrency(draw.nextEstimatedPrize)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

void showDrawDetailSheet({
  required BuildContext context,
  required MegaDraw draw,
  required List<SavedGame> savedGames,
  LotteryType lottery = LotteryType.megasena,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _DrawDetailSheet(
      draw: draw,
      savedGames: savedGames,
      lottery: lottery,
    ),
  );
}

class _DrawDetailSheet extends StatefulWidget {
  const _DrawDetailSheet({
    required this.draw,
    required this.savedGames,
    required this.lottery,
  });

  final MegaDraw draw;
  final List<SavedGame> savedGames;
  final LotteryType lottery;

  @override
  State<_DrawDetailSheet> createState() => _DrawDetailSheetState();
}

class _DrawDetailSheetState extends State<_DrawDetailSheet> {
  bool _showOrder = false;

  @override
  Widget build(BuildContext context) {
    final draw = widget.draw;
    final lottery = widget.lottery;
    final nums = _showOrder ? draw.drawOrder : draw.numbers;
    final comparisons = AnalyticsService.checkDrawAgainstGames(
      draw,
      widget.savedGames,
      lottery: lottery,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ballVariant = lottery == LotteryType.lotofacil
        ? BallVariant.purple
        : BallVariant.emerald;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.74,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${lottery.displayName} • Conc. ${draw.concurso}',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        draw.date,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Compartilhar resultado',
                  onPressed: () async {
                    final text =
                        '${lottery.displayName} Concurso ${draw.concurso} (${draw.date})\n'
                        'Números: ${formatNumbersLine(draw.numbers)}\n'
                        '${draw.accumulated ? "ACUMULOU!" : "Saiu prêmio principal!"}';
                    final shared = await PlatformBridge.shareText(
                      text,
                      subject: '${lottery.displayName} ${draw.concurso}',
                    );
                    if (!shared && context.mounted) {
                      await Clipboard.setData(ClipboardData(text: text));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Resultado copiado!')),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.share_rounded),
                ),
              ],
            ),
            if (draw.isSpecial) ...[
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerLeft,
                child: StatusPill(
                  label: 'Concurso Especial',
                  color: MegaColors.goldDark,
                  backgroundColor: MegaColors.goldSoft,
                  icon: Icons.auto_awesome,
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (lottery == LotteryType.megasena)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final n in nums)
                    LotteryBall(number: n, size: 46, variant: ballVariant),
                ],
              )
            else
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final n in nums)
                    LotteryBall(
                      number: n,
                      size: 38,
                      variant: ballVariant,
                      showShadow: false,
                    ),
                ],
              ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => _showOrder = !_showOrder),
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text(
                  _showOrder ? 'Ver ordem crescente' : 'Ver ordem de sorteio',
                ),
              ),
            ),
            if (draw.location.isNotEmpty) ...[
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      draw.location,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            const Text(
              'Premiação',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Card(
              color: isDark
                  ? MegaColors.cardDarkElevated
                  : const Color(0xFFF6FAF7),
              child: Column(
                children: [
                  for (var i = 0; i < draw.prizes.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: draw.prizes[i].tier == 1
                                  ? MegaColors.gold.withValues(alpha: 0.25)
                                  : lottery.brandColor.withValues(alpha: 0.14),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${draw.prizes[i].hitCountFor(lottery)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: draw.prizes[i].tier == 1
                                    ? (isDark
                                          ? MegaColors.gold
                                          : MegaColors.goldDark)
                                    : (isDark
                                          ? lottery.brandLightColor
                                          : lottery.brandDarkColor),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  draw.prizes[i].labelFor(lottery),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  draw.prizes[i].winners == 0
                                      ? 'Acumulou (sem ganhadores)'
                                      : '${formatInt(draw.prizes[i].winners)} ${draw.prizes[i].winners == 1 ? 'aposta ganhadora' : 'apostas ganhadoras'}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            draw.prizes[i].winners == 0
                                ? '—'
                                : formatCurrency(draw.prizes[i].prizeValue),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (draw.revenue > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Arrecadação total: ${formatCurrency(draw.revenue)}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (comparisons.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'Conferência dos seus jogos',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final item in comparisons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    color: item.match.hitCount >= lottery.bigHitThreshold
                        ? MegaColors.gold.withValues(
                            alpha: isDark ? 0.16 : 0.14,
                          )
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.game.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              StatusPill(
                                label:
                                    '${item.match.hitCount} ${item.match.hitCount == 1 ? 'acerto' : 'acertos'}',
                                color:
                                    item.match.hitCount >=
                                        lottery.bigHitThreshold
                                    ? (isDark
                                          ? MegaColors.gold
                                          : MegaColors.goldDark)
                                    : (lottery.prizeHits.contains(
                                            item.match.hitCount,
                                          )
                                          ? lottery.brandColor
                                          : Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 5,
                            runSpacing: 5,
                            children: [
                              for (final n in item.game.numbers)
                                LotteryBall(
                                  number: n,
                                  size: 30,
                                  variant: item.match.matchedNumbers.contains(n)
                                      ? BallVariant.gold
                                      : BallVariant.muted,
                                  showShadow: false,
                                ),
                            ],
                          ),
                          if (item.match.estimatedPrize > 0) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Prêmio neste concurso: ${formatCurrency(item.match.estimatedPrize)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? MegaColors.gold
                                    : MegaColors.goldDark,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}
