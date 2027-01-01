import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/lottery_type.dart';
import '../models/saved_game.dart';
import '../services/analytics_service.dart';
import '../services/formatters.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/draw_card.dart';
import '../widgets/lottery_ball.dart';
import 'game_editor_screen.dart';

class GameDetailScreen extends StatefulWidget {
  const GameDetailScreen({
    super.key,
    required this.controller,
    required this.gameId,
  });

  final AppController controller;
  final String gameId;

  @override
  State<GameDetailScreen> createState() => _GameDetailScreenState();
}

class _GameDetailScreenState extends State<GameDetailScreen> {
  int? _selectedHitFilter;

  SavedGame? _findGame() {
    for (final g in widget.controller.allGames) {
      if (g.id == widget.gameId) return g;
    }
    return null;
  }

  Future<void> _shareGame(SavedGame game, GameCheckResult res) async {
    final l = game.lottery;
    final status = res.hasAlreadyWonSena
        ? 'Já saiu prêmio máximo no Conc. ${res.exactSenaMatches.first.draw.concurso}'
        : 'Combinação INÉDITA';
    final lines = l.trackedHits
        .map((h) => '• ${l.hitFullLabel(h)}: ${res.countFor(h)}x')
        .join('\n');
    final text =
        '🎯 ${game.name} (${l.displayName})\n'
        'Números: ${formatNumbersLine(game.numbers)}\n'
        'Status: $status\n'
        'Histórico (${res.totalDrawsChecked} sorteios):\n$lines';

    final ok = await PlatformBridge.shareText(text, subject: game.name);
    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resumo do jogo copiado!')),
        );
      }
    }
  }

  Future<void> _openSwapStudio(SavedGame game, int numberToReplace) async {
    final l = game.lottery;
    final stats = widget.controller.statsFor(l);
    final suggestions = AnalyticsService.suggestReplacements(
      currentNumbers: game.numbers,
      removeNumber: numberToReplace,
      draws: widget.controller.drawsFor(l),
      stats: stats,
      limit: 10,
    );

    final selectedReplacement = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final curStat = stats.byNumber[numberToReplace]!;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.68,
          maxChildSize: 0.9,
          builder: (ctx, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              Row(
                children: [
                  LotteryBall(
                    number: numberToReplace,
                    size: 42,
                    variant: BallVariant.danger,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Trocar a dezena ${pad2(numberToReplace)}',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'Saiu ${curStat.frequency}x • atraso de ${curStat.delay} concursos',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Sugestões para substituir',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final s in suggestions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: LotteryBall(
                        number: s.addNumber,
                        size: 38,
                        variant: s.isUnseen
                            ? (l == LotteryType.lotofacil
                                  ? BallVariant.purple
                                  : BallVariant.emerald)
                            : BallVariant.danger,
                        showShadow: false,
                      ),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              s.reason,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (s.isUnseen)
                            StatusPill(
                              label: 'Inédito',
                              color: l.brandDarkColor,
                              backgroundColor: l.brandColor.withValues(
                                alpha: 0.14,
                              ),
                              fontSize: 10,
                            ),
                        ],
                      ),
                      subtitle: Text(
                        '${l.hitLabel(l.trackedHits[1])}: ${s.quinaCount} • ${l.hitLabel(l.trackedHits[2])}: ${s.quadraCount}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.check_circle_outline_rounded),
                      onTap: () => Navigator.pop(ctx, s.addNumber),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );

    if (selectedReplacement != null) {
      final newNums = game.numbers
          .map((n) => n == numberToReplace ? selectedReplacement : n)
          .toList()
        ..sort();
      await widget.controller.updateGame(game.copyWith(numbers: newNums));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Dezena ${pad2(numberToReplace)} trocada por ${pad2(selectedReplacement)}!',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final game = _findGame();
        if (game == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Jogo não encontrado')),
            body: const Center(child: Text('Este jogo foi removido.')),
          );
        }

        final l = game.lottery;
        final res = widget.controller.checkForGame(game);
        final activeFilter = _selectedHitFilter ??
            l.trackedHits.firstWhere(
              (h) => res.countFor(h) > 0,
              orElse: () => l.trackedHits.last,
            );
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final matches = res.matchesByHits[activeFilter] ?? const [];
        final stats = widget.controller.statsFor(l);
        final equivBets = binomial(game.numbers.length, l.drawSize);
        final cost = equivBets * widget.controller.settings.betPriceFor(l);
        final normalVariant = l == LotteryType.lotofacil
            ? BallVariant.purple
            : BallVariant.emerald;

        return Scaffold(
          appBar: AppBar(
            title: Text(game.name),
            actions: [
              IconButton(
                tooltip: 'Compartilhar',
                onPressed: () => _shareGame(game, res),
                icon: const Icon(Icons.share_rounded),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'edit') {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GameEditorScreen(
                          controller: widget.controller,
                          existingGame: game,
                        ),
                      ),
                    );
                  } else if (value == 'dup') {
                    final copy = await widget.controller.duplicateGame(game);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Criada cópia "${copy.name}".')),
                      );
                    }
                  } else if (value == 'del') {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Excluir jogo?'),
                        content: Text('Deseja remover "${game.name}"?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: MegaColors.danger,
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Excluir'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true && context.mounted) {
                      await widget.controller.deleteGame(game.id);
                      if (context.mounted) Navigator.pop(context);
                    }
                  }
                },
                itemBuilder: (ctx) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Editar jogo'),
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'dup',
                    child: ListTile(
                      leading: Icon(Icons.copy_rounded),
                      title: Text('Duplicar'),
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'del',
                    child: ListTile(
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: MegaColors.danger,
                      ),
                      title: Text(
                        'Excluir',
                        style: TextStyle(color: MegaColors.danger),
                      ),
                      dense: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: res.hasAlreadyWonSena
                      ? (isDark
                            ? const Color(0xFF3A1614)
                            : MegaColors.dangerSoft)
                      : l.brandColor.withValues(alpha: isDark ? 0.2 : 0.09),
                  border: Border.all(
                    color: res.hasAlreadyWonSena
                        ? MegaColors.danger.withValues(alpha: 0.5)
                        : l.brandColor.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          res.hasAlreadyWonSena
                              ? Icons.warning_amber_rounded
                              : Icons.verified_rounded,
                          color: res.hasAlreadyWonSena
                              ? MegaColors.danger
                              : (isDark
                                    ? l.brandLightColor
                                    : l.brandDarkColor),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            res.hasAlreadyWonSena
                                ? 'Combinação já sorteada!'
                                : 'Combinação inédita na ${l.displayName}!',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: res.hasAlreadyWonSena
                                  ? (isDark
                                        ? const Color(0xFFFF8A80)
                                        : MegaColors.danger)
                                  : (isDark
                                        ? l.brandLightColor
                                        : l.brandDarkColor),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      res.hasAlreadyWonSena
                          ? 'Saiu no Conc. ${res.exactSenaMatches.first.draw.concurso} (${res.exactSenaMatches.first.draw.date}). Toque em qualquer dezena para trocar.'
                          : 'Analisamos todos os ${formatInt(res.totalDrawsChecked)} concursos da história.',
                      style: const TextStyle(fontSize: 12.8, height: 1.38),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final n in game.numbers)
                          LotteryBall(
                            number: n,
                            size: l == LotteryType.lotofacil ? 35 : 42,
                            variant: res.hasAlreadyWonSena
                                ? BallVariant.danger
                                : normalVariant,
                            onTap: () => _openSwapStudio(game, n),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${game.numbers.length} dezenas • ${equivBets == 1 ? 'Aposta simples' : '${formatInt(equivBets)} combinações'} • ${formatCurrency(cost)}',
                      style: TextStyle(
                        fontSize: 11.8,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Conferência de sorteios futuros',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              if (res.futureMatches.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      game.targetConcurso != null
                          ? 'Aguardando Concurso ${game.targetConcurso}.'
                          : 'Cadastrado após o Concurso ${game.registeredAfterConcurso}. Novos sorteios aparecerão aqui automaticamente.',
                      style: const TextStyle(fontSize: 12.8),
                    ),
                  ),
                )
              else
                for (final fm in res.futureMatches)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      color: fm.hitCount >= l.bigHitThreshold
                          ? MegaColors.gold.withValues(
                              alpha: isDark ? 0.16 : 0.14,
                            )
                          : null,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: fm.hitCount >= l.bigHitThreshold
                              ? MegaColors.gold
                              : l.brandColor.withValues(alpha: 0.15),
                          foregroundColor: fm.hitCount >= l.bigHitThreshold
                              ? Colors.black
                              : l.brandDarkColor,
                          child: Text(
                            '${fm.hitCount}',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                        title: Text(
                          'Concurso ${fm.draw.concurso} (${fm.draw.date})',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          fm.hitCount == 0
                              ? 'Nenhum acerto neste concurso'
                              : '${acertosLabel(fm.hitCount)}${fm.estimatedPrize > 0 ? ' • ${formatCurrency(fm.estimatedPrize)}' : ''}',
                        ),
                        onTap: () => showDrawDetailSheet(
                          context: context,
                          draw: fm.draw,
                          savedGames: widget.controller.gamesFor(l),
                          lottery: l,
                        ),
                      ),
                    ),
                  ),
              const SizedBox(height: 18),
              const Text(
                'Desempenho em todo o histórico',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final h in l.trackedHits)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _HitCountTile(
                          label: l.hitLabel(h),
                          count: res.countFor(h),
                          color: h == l.jackpotHits
                              ? MegaColors.danger
                              : (h == l.jackpotHits - 1
                                    ? MegaColors.goldDark
                                    : l.brandColor),
                          selected: activeFilter == h,
                          onTap: () => setState(() => _selectedHitFilter = h),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (matches.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Nenhuma ocorrência de $activeFilter acertos em todos os ${formatInt(res.totalDrawsChecked)} concursos.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                for (final m in matches.take(15))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DrawCard(
                      draw: m.draw,
                      lottery: l,
                      highlightNumbers: m.matchedNumbers.toSet(),
                      onTap: () => showDrawDetailSheet(
                        context: context,
                        draw: m.draw,
                        savedGames: widget.controller.gamesFor(l),
                        lottery: l,
                      ),
                    ),
                  ),
              const SizedBox(height: 18),
              const Text(
                'Raio-X e troca de dezenas',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    for (var i = 0; i < game.numbers.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      Builder(
                        builder: (ctx) {
                          final n = game.numbers[i];
                          final st = stats.byNumber[n]!;
                          return ListTile(
                            leading: LotteryBall(
                              number: n,
                              size: 36,
                              variant: normalVariant,
                              showShadow: false,
                            ),
                            title: Text(
                              'Saiu ${st.frequency}x (${st.percentage.toStringAsFixed(1)}%)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            subtitle: Text(
                              st.delay == 0
                                  ? 'Saiu no último concurso!'
                                  : 'Atraso de ${st.delay} • últ.: Conc. ${st.lastConcurso}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: TextButton.icon(
                              onPressed: () => _openSwapStudio(game, n),
                              icon: const Icon(
                                Icons.swap_horiz_rounded,
                                size: 17,
                              ),
                              label: const Text('Trocar'),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: MegaColors.info.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: MegaColors.info,
                      size: 19,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'Curiosidade matemática: cada sorteio é independente e toda aposta simples da ${l.displayName} tem exatamente 1 chance em ${formatInt(l.totalCombinations)} de acertar todas as dezenas.',
                        style: const TextStyle(fontSize: 11.8, height: 1.38),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HitCountTile extends StatelessWidget {
  const _HitCountTile({
    required this.label,
    required this.count,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayColor =
        (color == MegaColors.goldDark && isDark) ? MegaColors.gold : color;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        constraints: const BoxConstraints(minWidth: 76),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: isDark ? 0.28 : 0.16)
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? displayColor
                : (isDark ? const Color(0xFF233529) : const Color(0xFFE0EAE3)),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: selected
                    ? displayColor
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected
                    ? displayColor
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
