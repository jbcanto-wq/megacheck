import 'package:material_ui/material_ui.dart';

import '../models/lottery_type.dart';
import '../services/analytics_service.dart';
import '../services/formatters.dart';
import '../services/prize_checker.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/draw_card.dart';
import '../widgets/lottery_ball.dart';
import 'bulk_import_sheet.dart';
import 'game_detail_screen.dart';
import 'game_editor_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onNavigateTab,
    required this.onOpenGenerator,
  });

  final AppController controller;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenGenerator;

  @override
  Widget build(BuildContext context) {
    final lottery = controller.activeLottery;
    final latest = controller.latestDraw;
    final stats = controller.stats;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (latest == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 48),
            const SizedBox(height: 12),
            const Text('Nenhum sorteio carregado.'),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => controller.syncNow(forceFull: true),
              icon: const Icon(Icons.sync_rounded),
              label: const Text('Baixar histórico'),
            ),
          ],
        ),
      );
    }

    final jackpot = latest.prizeForHits(lottery.jackpotHits, lottery: lottery);
    final comparisons = AnalyticsService.checkDrawAgainstGames(
      latest,
      controller.games,
      lottery: lottery,
    );
    final accTotals = controller.accumulatedHitsForActiveLottery;
    final showPrize = controller.shouldShowPrizeCelebration(lottery);
    final winners = showPrize
        ? controller.latestDrawWinnersFor(lottery)
        : const <WinningEntry>[];

    return RefreshIndicator(
      onRefresh: () => controller.syncNow(syncAll: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (showPrize && winners.isNotEmpty)
            _PrizeCelebrationBanner(
              lottery: lottery,
              concurso: latest.concurso,
              winners: winners,
              onDismiss: () => controller.dismissPrizeCelebration(lottery),
            ),
          if (controller.syncSuccessMessage != null)
            _BannerNotice(
              icon: Icons.check_circle_rounded,
              color: lottery.brandColor,
              message: controller.syncSuccessMessage!,
              onClose: controller.clearSyncNotice,
            ),
          if (controller.syncError != null)
            _BannerNotice(
              icon: Icons.wifi_off_rounded,
              color: MegaColors.danger,
              message:
                  'Não foi possível atualizar agora (${controller.syncError}). Exibindo base salva no aparelho.',
              onClose: controller.clearSyncNotice,
            ),
          // Hero Card
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: lottery.heroGradient,
              ),
              boxShadow: [
                BoxShadow(
                  color: lottery.brandColor.withValues(alpha: 0.30),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => showDrawDetailSheet(
                  context: context,
                  draw: latest,
                  savedGames: controller.games,
                  lottery: lottery,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${lottery.displayName.toUpperCase()} • ÚLTIMO SORTEIO',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            latest.date,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            'Concurso ${latest.concurso}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (lottery == LotteryType.megasena)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final n in latest.numbers)
                              LotteryBall(
                                number: n,
                                size: 44,
                                variant: BallVariant.whiteOnGreen,
                              ),
                          ],
                        )
                      else
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            for (final n in latest.numbers)
                              LotteryBall(
                                number: n,
                                size: 35,
                                variant: BallVariant.whiteOnGreen,
                                showShadow: false,
                              ),
                          ],
                        ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    latest.accumulated
                                        ? 'ACUMULOU!'
                                        : '${lottery.hitLabel(lottery.jackpotHits).toUpperCase()} • ${jackpot?.winners ?? 0} ${(jackpot?.winners ?? 0) == 1 ? 'ganhador' : 'ganhadores'}',
                                    style: TextStyle(
                                      color: latest.accumulated
                                          ? MegaColors.gold
                                          : const Color(0xFFD6FFE1),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    latest.accumulated
                                        ? (latest.nextEstimatedPrize > 0
                                              ? 'Próx. estimado: ${formatCompactCurrency(latest.nextEstimatedPrize)}'
                                              : 'Sem ganhadores na faixa principal')
                                        : formatCurrency(
                                            jackpot?.prizeValue ?? 0,
                                          ),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => showDrawDetailSheet(
                                context: context,
                                draw: latest,
                                savedGames: controller.games,
                                lottery: lottery,
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: Colors.white.withValues(
                                  alpha: 0.14,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Detalhes',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Next Draw Card
          if (latest.nextConcurso != null || latest.nextEstimatedPrize > 0) ...[
            const SizedBox(height: 12),
            Card(
              color: isDark
                  ? const Color(0xFF231F10)
                  : const Color(0xFFFFF8E8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: MegaColors.gold.withValues(alpha: isDark ? 0.4 : 0.6),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: MegaColors.gold.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.event_available_rounded,
                        color: isDark ? MegaColors.gold : MegaColors.goldDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Próximo: Concurso ${latest.nextConcurso ?? latest.concurso + 1}${latest.nextDate.isNotEmpty ? ' • ${latest.nextDate}' : ''}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? MegaColors.gold
                                  : MegaColors.goldDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            latest.nextEstimatedPrize > 0
                                ? formatCurrency(latest.nextEstimatedPrize)
                                : 'Estimativa não divulgada',
                            style: const TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          // Quick Actions
          Row(
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.add_circle_rounded,
                  label: 'Novo jogo',
                  subtitle: 'Testar & salvar',
                  color: lottery.brandColor,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GameEditorScreen(controller: controller),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.content_paste_go_rounded,
                  label: 'Colar vários',
                  subtitle: 'Importar lista',
                  color: MegaColors.info,
                  onTap: () async {
                    final n = await showBulkImportSheet(context, controller);
                    if (n > 0 && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('$n jogo(s) importado(s) com sucesso!'),
                        ),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.auto_awesome_rounded,
                  label: 'Gerar',
                  subtitle: 'Jogo inédito',
                  color: MegaColors.goldDark,
                  onTap: onOpenGenerator,
                ),
              ),
            ],
          ),
          // Accumulated hits card if user has saved games
          if (controller.games.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.games.length == 1
                          ? 'Acertos acumulados no seu 1 jogo (histórico)'
                          : 'Acertos acumulados nos seus ${controller.games.length} jogos (histórico)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final h in lottery.trackedHits)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: lottery.brandColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${lottery.hitLabel(h)}: ${accTotals[h] ?? 0}x',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              const Text(
                'Seus jogos no último sorteio',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              if (controller.games.isNotEmpty)
                TextButton(
                  onPressed: () => onNavigateTab(1),
                  child: const Text('Ver todos'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (controller.games.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Icon(
                      Icons.confirmation_number_outlined,
                      size: 38,
                      color: lottery.brandColor.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cadastre seus números da ${lottery.displayName}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Confira automaticamente nos próximos sorteios e compare contra todos os ${formatInt(stats.totalDraws)} concursos anteriores.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: lottery.brandColor,
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              GameEditorScreen(controller: controller),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Cadastrar primeiro jogo'),
                    ),
                  ],
                ),
              ),
            )
          else
            for (final item in comparisons.take(4))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GameDetailScreen(
                          controller: controller,
                          gameId: item.game.id,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.game.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: [
                                    for (final n in item.game.numbers)
                                      LotteryBall(
                                        number: n,
                                        size: lottery == LotteryType.lotofacil
                                            ? 24
                                            : 28,
                                        variant: item.match.matchedNumbers
                                                .contains(n)
                                            ? BallVariant.gold
                                            : BallVariant.muted,
                                        showShadow: false,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            children: [
                              Text(
                                '${item.match.hitCount}',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color:
                                      item.match.hitCount >=
                                          lottery.bigHitThreshold
                                      ? MegaColors.goldDark
                                      : (lottery.prizeHits.contains(
                                              item.match.hitCount,
                                            )
                                            ? lottery.brandColor
                                            : Theme.of(
                                                context,
                                              ).colorScheme.onSurfaceVariant),
                                ),
                              ),
                              Text(
                                item.match.hitCount == 1 ? 'acerto' : 'acertos',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 14),
          const Text(
            'Resumo do histórico',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _MiniStatCard(
                  label: 'Total de sorteios',
                  value: formatInt(stats.totalDraws),
                  sub: 'desde ${controller.draws.last.date.split('/').last}',
                  icon: Icons.format_list_numbered_rounded,
                  color: lottery.brandColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStatCard(
                  label: 'Mais sorteada',
                  value: stats.mostFrequent.isNotEmpty
                      ? pad2(stats.mostFrequent.first.number)
                      : '--',
                  sub: stats.mostFrequent.isNotEmpty
                      ? '${stats.mostFrequent.first.frequency} vezes'
                      : '',
                  icon: Icons.local_fire_department_rounded,
                  color: lottery.brandColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MiniStatCard(
                  label: 'Menos sorteada',
                  value: stats.leastFrequent.isNotEmpty
                      ? pad2(stats.leastFrequent.first.number)
                      : '--',
                  sub: stats.leastFrequent.isNotEmpty
                      ? '${stats.leastFrequent.first.frequency} vezes'
                      : '',
                  icon: Icons.ac_unit_rounded,
                  color: lottery.brandColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStatCard(
                  label: 'Mais atrasada',
                  value: stats.mostDelayed.isNotEmpty
                      ? pad2(stats.mostDelayed.first.number)
                      : '--',
                  sub: stats.mostDelayed.isNotEmpty
                      ? '${stats.mostDelayed.first.delay} concursos'
                      : '',
                  icon: Icons.hourglass_bottom_rounded,
                  color: lottery.brandColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            controller.settings.lastSyncFor(lottery) != null
                ? 'Última verificação: ${formatDateTimeShort(controller.settings.lastSyncFor(lottery)!)} • Puxe para baixo para atualizar.'
                : 'Base offline pronta (até Conc. ${latest.concurso}) • Puxe para baixo para atualizar.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _BannerNotice extends StatelessWidget {
  const _BannerNotice({
    required this.icon,
    required this.color,
    required this.message,
    required this.onClose,
  });

  final IconData icon;
  final Color color;
  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10.2,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String sub;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    sub,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrizeCelebrationBanner extends StatelessWidget {
  const _PrizeCelebrationBanner({
    required this.lottery,
    required this.concurso,
    required this.winners,
    required this.onDismiss,
  });

  final LotteryType lottery;
  final int concurso;
  final List<WinningEntry> winners;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final totalPrize = winners.fold<double>(0, (s, w) => s + w.totalPrize);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFD666), Color(0xFFF5A623)],
        ),
        boxShadow: [
          BoxShadow(
            color: MegaColors.gold.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.32),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emoji_events_rounded,
              color: Color(0xFF422700),
              size: 24,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🎉 Parabéns! Prêmio na ${lottery.displayName} (Conc. $concurso)',
                  style: const TextStyle(
                    color: Color(0xFF2D1B00),
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                for (final w in winners.take(4))
                  Text(
                    '• ${w.isBolao ? "Bolão ${w.name}" : w.name}: '
                    '${lottery.hitLabel(w.bestHitCount)} (${acertosLabel(w.bestHitCount)})'
                    '${w.totalPrize > 0 ? " — ${formatCurrency(w.totalPrize)}" : ""}'
                    '${w.isBolao && w.totalQuotas > 0 && w.totalPrize > 0 ? " (${formatCurrency(w.prizePerQuota)}/cota)" : ""}',
                    style: const TextStyle(
                      color: Color(0xFF3E2600),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                if (totalPrize > 0 && winners.length > 1) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Total estimado: ${formatCurrency(totalPrize)}',
                    style: const TextStyle(
                      color: Color(0xFF261500),
                      fontWeight: FontWeight.w900,
                      fontSize: 12.8,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, color: Color(0xFF422700)),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
