import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/lottery_type.dart';
import '../models/saved_game.dart';
import '../services/analytics_service.dart';
import '../services/formatters.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/lottery_ball.dart';
import '../widgets/number_grid_picker.dart';

class GameEditorScreen extends StatefulWidget {
  const GameEditorScreen({
    super.key,
    required this.controller,
    this.existingGame,
    this.initialNumbers,
  });

  final AppController controller;
  final SavedGame? existingGame;
  final List<int>? initialNumbers;

  @override
  State<GameEditorScreen> createState() => _GameEditorScreenState();
}

class _GameEditorScreenState extends State<GameEditorScreen> {
  final _nameCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final Set<int> _selected = {};
  GridHintMode _hintMode = GridHintMode.none;
  bool _trackAllFuture = true;
  late final LotteryType _lottery;

  @override
  void initState() {
    super.initState();
    final ex = widget.existingGame;
    _lottery = ex?.lottery ?? widget.controller.activeLottery;
    if (ex != null) {
      _nameCtrl.text = ex.name;
      _notesCtrl.text = ex.notes;
      _selected.addAll(ex.numbers);
      _trackAllFuture = ex.trackAllFuture;
      if (ex.targetConcurso != null) {
        _targetCtrl.text = ex.targetConcurso.toString();
      }
    } else if (widget.initialNumbers != null) {
      _selected.addAll(widget.initialNumbers!);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _targetCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _toggle(int n) {
    setState(() {
      if (_selected.contains(n)) {
        _selected.remove(n);
      } else if (_selected.length < _lottery.maxPick) {
        _selected.add(n);
      }
    });
  }

  void _completeRandom() {
    final minPick = _lottery.minPick;
    final draws = widget.controller.drawsFor(_lottery);
    final stats = widget.controller.statsFor(_lottery);

    if (_selected.length >= minPick) {
      final generated = AnalyticsService.generateUnseenGames(
        count: 1,
        numbersPerGame: minPick,
        mode: GeneratorMode.randomUnseen,
        draws: draws,
        stats: stats,
      );
      if (generated.isNotEmpty) {
        setState(() {
          _selected
            ..clear()
            ..addAll(generated.first);
        });
      }
      return;
    }

    final generated = AnalyticsService.generateUnseenGames(
      count: 1,
      numbersPerGame: minPick,
      mode: GeneratorMode.randomUnseen,
      draws: draws,
      stats: stats,
      fixedNumbers: _selected.toList(),
    );
    if (generated.isNotEmpty) {
      setState(() => _selected.addAll(generated.first));
      return;
    }

    final rng = Random();
    setState(() {
      while (_selected.length < minPick) {
        _selected.add(1 + rng.nextInt(_lottery.poolSize));
      }
    });
  }

  Future<void> _openQuickSwapSheet(int removeNum) async {
    final suggestions = AnalyticsService.suggestReplacements(
      currentNumbers: _selected.toList()..sort(),
      removeNumber: removeNum,
      draws: widget.controller.drawsFor(_lottery),
      stats: widget.controller.statsFor(_lottery),
    );
    final chosen = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        shrinkWrap: true,
        children: [
          Text(
            'Trocar a dezena ${pad2(removeNum)}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            'Escolha uma alternativa abaixo (verificamos na hora se fica inédita):',
            style: TextStyle(
              fontSize: 12.5,
              color: Theme.of(ctx).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          for (final s in suggestions)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: LotteryBall(
                number: s.addNumber,
                size: 38,
                variant: s.isUnseen
                    ? (_lottery == LotteryType.lotofacil
                          ? BallVariant.purple
                          : BallVariant.emerald)
                    : BallVariant.danger,
                showShadow: false,
              ),
              title: Text(
                '${s.reason} • ${s.isUnseen ? 'Inédita!' : 'Já saiu prêmio máx.'}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              subtitle: Text(
                '${_lottery.hitLabel(_lottery.trackedHits[1])}: ${s.quinaCount} • ${_lottery.hitLabel(_lottery.trackedHits[2])}: ${s.quadraCount}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.swap_horiz_rounded),
              onTap: () => Navigator.pop(ctx, s.addNumber),
            ),
        ],
      ),
    );
    if (chosen != null) {
      setState(() {
        _selected.remove(removeNum);
        _selected.add(chosen);
      });
    }
  }

  Future<void> _save() async {
    if (_selected.length < _lottery.minPick) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Escolha pelo menos ${_lottery.minPick} dezenas.'),
        ),
      );
      return;
    }

    final sorted = _selected.toList()..sort();
    final parsedTarget = int.tryParse(_targetCtrl.text.trim());
    final existing = widget.existingGame;

    if (existing != null) {
      await widget.controller.updateGame(
        existing.copyWith(
          name: _nameCtrl.text.trim().isEmpty
              ? existing.name
              : _nameCtrl.text.trim(),
          numbers: sorted,
          targetConcurso: parsedTarget,
          clearTargetConcurso: parsedTarget == null,
          trackAllFuture: _trackAllFuture,
          notes: _notesCtrl.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context, existing.id);
    } else {
      final created = await widget.controller.addGame(
        name: _nameCtrl.text.trim(),
        numbers: sorted,
        lottery: _lottery,
        targetConcurso: parsedTarget,
        trackAllFuture: _trackAllFuture,
        notes: _notesCtrl.text.trim(),
      );
      if (mounted) Navigator.pop(context, created.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _selected.toList()..sort();
    final hasEnough = sorted.length >= _lottery.minPick;
    final liveCheck = hasEnough
        ? widget.controller.checkRawNumbers(sorted, lottery: _lottery)
        : null;
    final equivBets = hasEnough ? binomial(sorted.length, _lottery.drawSize) : 0;
    final estimatedCost =
        equivBets * widget.controller.settings.betPriceFor(_lottery);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final latestDraws = widget.controller.drawsFor(_lottery);
    final nextConcurso = latestDraws.isNotEmpty
        ? (latestDraws.first.nextConcurso ?? (latestDraws.first.concurso + 1))
        : 1;
    final ballVariant = _lottery == LotteryType.lotofacil
        ? BallVariant.purple
        : BallVariant.emerald;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingGame == null
              ? 'Novo Jogo (${_lottery.displayName})'
              : 'Editar Jogo',
        ),
        actions: [
          if (_selected.isNotEmpty)
            TextButton(
              onPressed: () => setState(() => _selected.clear()),
              child: const Text('Limpar'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
        children: [
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nome do jogo (opcional)',
              hintText: 'Ex: Jogo da família, Aniversários...',
              prefixIcon: Icon(Icons.label_outline_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Dezenas (${sorted.length}/${_lottery.minPick} a ${_lottery.maxPick})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _completeRandom,
                        icon: const Icon(Icons.casino_outlined, size: 17),
                        label: Text(
                          sorted.length < _lottery.minPick
                              ? 'Completar'
                              : 'Sortear outro',
                        ),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (sorted.isEmpty)
                    Text(
                      'Toque nos números abaixo para montar sua aposta.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        for (final n in sorted)
                          LotteryBall(
                            number: n,
                            size: _lottery == LotteryType.lotofacil ? 31 : 36,
                            variant: liveCheck?.hasAlreadyWonSena == true
                                ? BallVariant.danger
                                : ballVariant,
                            showShadow: false,
                            onTap: () {
                              if (hasEnough) {
                                _openQuickSwapSheet(n);
                              } else {
                                _toggle(n);
                              }
                            },
                          ),
                      ],
                    ),
                  if (equivBets > 0) ...[
                    const Divider(height: 18),
                    Row(
                      children: [
                        Text(
                          equivBets == 1
                              ? 'Aposta simples (1 combinação)'
                              : '${formatInt(equivBets)} apostas simples equivalentes',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          formatCurrency(estimatedCost),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (liveCheck != null) ...[
            const SizedBox(height: 12),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: liveCheck.hasAlreadyWonSena
                    ? (isDark
                          ? const Color(0xFF3A1614)
                          : MegaColors.dangerSoft)
                    : _lottery.brandColor.withValues(alpha: isDark ? 0.2 : 0.09),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: liveCheck.hasAlreadyWonSena
                      ? MegaColors.danger.withValues(alpha: 0.6)
                      : _lottery.brandColor.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        liveCheck.hasAlreadyWonSena
                            ? Icons.warning_amber_rounded
                            : Icons.verified_rounded,
                        color: liveCheck.hasAlreadyWonSena
                            ? MegaColors.danger
                            : (isDark
                                  ? _lottery.brandLightColor
                                  : _lottery.brandDarkColor),
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              liveCheck.hasAlreadyWonSena
                                  ? 'Atenção: combinação já sorteada!'
                                  : 'Combinação inédita na ${_lottery.displayName}!',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: liveCheck.hasAlreadyWonSena
                                    ? (isDark
                                          ? const Color(0xFFFF8A80)
                                          : MegaColors.danger)
                                    : (isDark
                                          ? _lottery.brandLightColor
                                          : _lottery.brandDarkColor),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              liveCheck.hasAlreadyWonSena
                                  ? 'Saiu no Concurso ${liveCheck.exactSenaMatches.first.draw.concurso} (${liveCheck.exactSenaMatches.first.draw.date}).'
                                  : 'Nunca saiu nos ${formatInt(liveCheck.totalDrawsChecked)} concursos registrados.',
                              style: const TextStyle(fontSize: 12.2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final h in _lottery.trackedHits)
                        _PreviewBadge(
                          _lottery.hitLabel(h),
                          liveCheck.countFor(h),
                        ),
                    ],
                  ),
                  if (liveCheck.hasAlreadyWonSena) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        _openQuickSwapSheet(sorted.first);
                      },
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text('Sugerir troca'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: MegaColors.danger,
                        side: const BorderSide(color: MegaColors.danger),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                'Volante 01–${_lottery.poolSize}',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              SegmentedButton<GridHintMode>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  textStyle: WidgetStateProperty.all(
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                segments: const [
                  ButtonSegment(
                    value: GridHintMode.none,
                    label: Text('Limpo'),
                  ),
                  ButtonSegment(
                    value: GridHintMode.frequency,
                    label: Text('Freq.'),
                  ),
                  ButtonSegment(
                    value: GridHintMode.delay,
                    label: Text('Atraso'),
                  ),
                ],
                selected: {_hintMode},
                onSelectionChanged: (s) => setState(() => _hintMode = s.first),
              ),
            ],
          ),
          const SizedBox(height: 10),
          NumberGridPicker(
            selected: _selected,
            onToggle: _toggle,
            lottery: _lottery,
            maxSelection: _lottery.maxPick,
            stats: widget.controller.statsFor(_lottery),
            hintMode: _hintMode,
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Acompanhamento futuro',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                  const SizedBox(height: 4),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Conferir em todos os próximos sorteios',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    value: _trackAllFuture,
                    onChanged: (v) => setState(() => _trackAllFuture = v),
                  ),
                  TextField(
                    controller: _targetCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Concurso específico (opcional)',
                      hintText: 'Ex: $nextConcurso',
                      prefixIcon: const Icon(Icons.event_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Anotações (opcional)',
                      hintText: 'Ex: Bolão com 4 amigos, R\$ 10 cada...',
                      prefixIcon: Icon(Icons.notes_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _lottery.brandColor),
            onPressed: hasEnough ? _save : null,
            icon: const Icon(Icons.save_rounded),
            label: Text(
              widget.existingGame == null
                  ? 'Salvar jogo (${sorted.length} dezenas)'
                  : 'Salvar alterações',
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewBadge extends StatelessWidget {
  const _PreviewBadge(this.label, this.count);
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.black.withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $count',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }
}
