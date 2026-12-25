import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/lottery_type.dart';
import '../services/analytics_service.dart';
import '../services/formatters.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/lottery_ball.dart';
import '../widgets/mini_charts.dart';
import '../widgets/number_grid_picker.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({
    super.key,
    required this.controller,
    this.requestedSubTab = 0,
    this.subTabRequestToken = 0,
  });

  final AppController controller;
  final int requestedSubTab;
  final int subTabRequestToken;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.requestedSubTab.clamp(0, 2),
    );
  }

  @override
  void didUpdateWidget(covariant StatsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.subTabRequestToken != oldWidget.subTabRequestToken) {
      _tabCtrl.animateTo(widget.requestedSubTab.clamp(0, 2));
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.controller.activeLottery;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? MegaColors.cardDark : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF233529)
                    : const Color(0xFFE0EAE3),
              ),
            ),
            child: TabBar(
              controller: _tabCtrl,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: l.brandColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              labelColor: isDark ? l.brandLightColor : l.brandDarkColor,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
              tabs: const [
                Tab(text: 'Números'),
                Tab(text: 'Gerador'),
                Tab(text: 'Chances'),
              ],
            ),
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _NumbersAnalyticsTab(controller: widget.controller),
              _GeneratorTab(controller: widget.controller),
              _OddsTab(controller: widget.controller),
            ],
          ),
        ),
      ],
    );
  }
}

enum _RankingMode { most, least, delayed, heatmap }

class _NumbersAnalyticsTab extends StatefulWidget {
  const _NumbersAnalyticsTab({required this.controller});
  final AppController controller;

  @override
  State<_NumbersAnalyticsTab> createState() => _NumbersAnalyticsTabState();
}

class _NumbersAnalyticsTabState extends State<_NumbersAnalyticsTab> {
  _RankingMode _mode = _RankingMode.most;
  GridHintMode _heatmapMode = GridHintMode.frequency;
  StatsPeriod _period = StatsPeriod.all;

  @override
  Widget build(BuildContext context) {
    final lottery = widget.controller.activeLottery;
    final allDraws = widget.controller.draws;
    final filteredDraws = _period.filter(allDraws);
    final stats = _period == StatsPeriod.all
        ? widget.controller.stats
        : AnalyticsService.computeStats(filteredDraws, lottery: lottery);

    if (stats.totalDraws == 0) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildPeriodSelector(lottery),
          const SizedBox(height: 60),
          const Center(
            child: Text('Nenhum sorteio encontrado neste período.'),
          ),
        ],
      );
    }

    final maxFreq = stats.mostFrequent.first.frequency;
    final maxDelay = stats.mostDelayed.first.delay.clamp(1, 999);
    final ranking = switch (_mode) {
      _RankingMode.most => stats.mostFrequent.take(15).toList(),
      _RankingMode.least => stats.leastFrequent.take(15).toList(),
      _RankingMode.delayed => stats.mostDelayed.take(15).toList(),
      _RankingMode.heatmap => const <NumberStat>[],
    };

    final normalVariant = lottery == LotteryType.lotofacil
        ? BallVariant.purple
        : BallVariant.emerald;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        _buildPeriodSelector(lottery),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${lottery.displayName} • ${formatInt(stats.totalDraws)} concursos (${stats.oldestConcurso}–${stats.latestConcurso})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Acumularam: ${formatInt(stats.accumulatedCount)} (${((stats.accumulatedCount / stats.totalDraws) * 100).toStringAsFixed(0)}%) • Soma média: ${stats.avgSum.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (stats.biggestPrizeDraw != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Maior prêmio/aposta: ${formatCurrency(stats.biggestPrize)} (Conc. ${stats.biggestPrizeDraw!.concurso})',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? MegaColors.gold
                          : MegaColors.goldDark,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        // Prize trend line chart
        if (stats.recentPrizeTrend.length >= 2) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Evolução recente de prêmios',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  PrizeTrendChart(
                    points: stats.recentPrizeTrend,
                    accentColor: lottery.brandColor,
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Mais sorteadas'),
                selected: _mode == _RankingMode.most,
                onSelected: (_) => setState(() => _mode = _RankingMode.most),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Menos sorteadas'),
                selected: _mode == _RankingMode.least,
                onSelected: (_) => setState(() => _mode = _RankingMode.least),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Mais atrasadas'),
                selected: _mode == _RankingMode.delayed,
                onSelected: (_) => setState(() => _mode = _RankingMode.delayed),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: Text('Mapa 01–${lottery.poolSize}'),
                selected: _mode == _RankingMode.heatmap,
                onSelected: (_) => setState(() => _mode = _RankingMode.heatmap),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_mode == _RankingMode.heatmap)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Mapa de calor',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      SegmentedButton<GridHintMode>(
                        showSelectedIcon: false,
                        style: ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          textStyle: WidgetStateProperty.all(
                            const TextStyle(fontSize: 11),
                          ),
                        ),
                        segments: const [
                          ButtonSegment(
                            value: GridHintMode.frequency,
                            label: Text('Freq.'),
                          ),
                          ButtonSegment(
                            value: GridHintMode.delay,
                            label: Text('Atraso'),
                          ),
                        ],
                        selected: {_heatmapMode},
                        onSelectionChanged: (s) =>
                            setState(() => _heatmapMode = s.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NumberGridPicker(
                    selected: const {},
                    lottery: lottery,
                    hintMode: _heatmapMode,
                    stats: stats,
                    onToggle: (n) {
                      final st = stats.byNumber[n]!;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 2),
                          content: Text(
                            'Dezena ${pad2(n)}: saiu ${st.frequency}x (${st.percentage.toStringAsFixed(1)}%) • atraso de ${st.delay}',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _mode == _RankingMode.most
                        ? 'Top 15 mais sorteadas'
                        : _mode == _RankingMode.least
                            ? 'Top 15 menos sorteadas'
                            : 'Top 15 mais atrasadas',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < ranking.length; i++)
                    Builder(
                      builder: (ctx) {
                        final st = ranking[i];
                        final ratio = _mode == _RankingMode.delayed
                            ? st.delay / maxDelay
                            : st.frequency / maxFreq;
                        final barColor = _mode == _RankingMode.most
                            ? lottery.brandColor
                            : _mode == _RankingMode.least
                                ? MegaColors.info
                                : MegaColors.danger;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 22,
                                child: Text(
                                  '${i + 1}º',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              LotteryBall(
                                number: st.number,
                                size: 32,
                                variant: _mode == _RankingMode.most
                                    ? normalVariant
                                    : _mode == _RankingMode.least
                                        ? BallVariant.outlined
                                        : BallVariant.gold,
                                showShadow: false,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: LinearProgressIndicator(
                                        value: ratio.clamp(0.05, 1.0),
                                        minHeight: 8,
                                        color: barColor,
                                        backgroundColor: barColor.withValues(
                                          alpha: 0.14,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _mode == _RankingMode.delayed
                                          ? 'Último: Conc. ${st.lastConcurso} • total ${st.frequency}x'
                                          : '${st.percentage.toStringAsFixed(1)}% • atraso ${st.delay}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _mode == _RankingMode.delayed
                                    ? '${st.delay} c.'
                                    : '${st.frequency}x',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        // Band / Decade distribution bar chart
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lottery == LotteryType.megasena
                      ? 'Distribuição por faixa de dezenas'
                      : 'Distribuição por linha do volante (01–25)',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                VerticalBarChart(
                  data: stats.bandCounts,
                  barColor: lottery.brandColor,
                ),
              ],
            ),
          ),
        ),
        // Sum buckets bar chart
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Curva da soma das dezenas sorteadas',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                VerticalBarChart(
                  data: stats.sumBuckets,
                  barColor: MegaColors.gold,
                ),
              ],
            ),
          ),
        ),
        // Top Pairs & Triplets
        if (stats.topPairs.isNotEmpty) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Duplas que mais saíram juntas',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in stats.topPairs)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: lottery.brandColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final n in p.numbers)
                                Padding(
                                  padding: const EdgeInsets.only(right: 4),
                                  child: LotteryBall(
                                    number: n,
                                    size: 24,
                                    variant: normalVariant,
                                    showShadow: false,
                                  ),
                                ),
                              const SizedBox(width: 2),
                              Text(
                                '${p.count}x',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  if (stats.topTriplets.isNotEmpty) ...[
                    const Divider(height: 22),
                    const Text(
                      'Trincas mais frequentes',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in stats.topTriplets)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: MegaColors.gold.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final n in t.numbers)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: LotteryBall(
                                      number: n,
                                      size: 23,
                                      variant: BallVariant.gold,
                                      showShadow: false,
                                    ),
                                  ),
                                Text(
                                  '${t.count}x',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPeriodSelector(LotteryType lottery) {
    final periods = StatsPeriod.values.where((p) {
      if (lottery == LotteryType.lotofacil && p == StatsPeriod.d1990) {
        return false; // Lotofácil started in 2003
      }
      return true;
    }).toList();

    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final p in periods)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                label: Text(p.label, style: const TextStyle(fontSize: 11.5)),
                selected: _period == p,
                onSelected: (_) => setState(() => _period = p),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }
}

class _GeneratorTab extends StatefulWidget {
  const _GeneratorTab({required this.controller});
  final AppController controller;

  @override
  State<_GeneratorTab> createState() => _GeneratorTabState();
}

class _GeneratorTabState extends State<_GeneratorTab> {
  GeneratorMode _mode = GeneratorMode.balanced;
  int _numbersCount = 6;
  int _gamesCount = 3;
  final Set<int> _fixed = {};
  List<List<int>> _generated = const [];
  bool _showFixedPicker = false;
  LotteryType? _lastLottery;

  void _syncDefaults(LotteryType lottery) {
    if (_lastLottery != lottery) {
      _lastLottery = lottery;
      _numbersCount = lottery.minPick;
      _fixed.clear();
      _generated = const [];
    }
  }

  void _generate() {
    HapticFeedback.mediumImpact();
    final l = widget.controller.activeLottery;
    final games = AnalyticsService.generateUnseenGames(
      count: _gamesCount,
      numbersPerGame: _numbersCount,
      mode: _mode,
      draws: widget.controller.draws,
      stats: widget.controller.stats,
      fixedNumbers: _fixed.toList(),
    );
    setState(() => _generated = games);
    if (games.isEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível gerar combinações inéditas da ${l.displayName}.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.controller.activeLottery;
    _syncDefaults(l);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final normalVariant = l == LotteryType.lotofacil
        ? BallVariant.purple
        : BallVariant.emerald;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gerador inédito (${l.displayName})',
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Toda sugestão é conferida contra o histórico completo para garantir que nunca saiu prêmio máximo antes.',
                  style: TextStyle(
                    fontSize: 12.2,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final m in GeneratorMode.values)
                      ChoiceChip(
                        label: Text(m.label),
                        selected: _mode == m,
                        onSelected: (_) => setState(() => _mode = m),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _mode.subtitle,
                  style: TextStyle(
                    fontSize: 11.8,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Dezenas: $_numbersCount',
                            style: const TextStyle(
                              fontSize: 12.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Slider(
                            min: l.minPick.toDouble(),
                            max: l.maxGeneratorPick.toDouble(),
                            divisions: l.maxGeneratorPick - l.minPick,
                            activeColor: l.brandColor,
                            value: _numbersCount
                                .clamp(l.minPick, l.maxGeneratorPick)
                                .toDouble(),
                            onChanged: (v) {
                              final next = v.round();
                              setState(() {
                                _numbersCount = next;
                                while (_fixed.length >= next) {
                                  _fixed.remove(_fixed.last);
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      children: [
                        const Text(
                          'Jogos',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton.outlined(
                              iconSize: 18,
                              visualDensity: VisualDensity.compact,
                              onPressed: _gamesCount > 1
                                  ? () => setState(() => _gamesCount--)
                                  : null,
                              icon: const Icon(Icons.remove_rounded),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              child: Text(
                                '$_gamesCount',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            IconButton.outlined(
                              iconSize: 18,
                              visualDensity: VisualDensity.compact,
                              onPressed: _gamesCount < 5
                                  ? () => setState(() => _gamesCount++)
                                  : null,
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () =>
                      setState(() => _showFixedPicker = !_showFixedPicker),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.push_pin_outlined, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _fixed.isEmpty
                                ? 'Fixar dezenas favoritas (opcional)'
                                : 'Fixas: ${_fixed.toList()..sort()}',
                            style: const TextStyle(
                              fontSize: 12.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(
                          _showFixedPicker
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showFixedPicker) ...[
                  const SizedBox(height: 8),
                  NumberGridPicker(
                    selected: _fixed,
                    lottery: l,
                    maxSelection: _numbersCount - 1,
                    onToggle: (n) {
                      setState(() {
                        if (_fixed.contains(n)) {
                          _fixed.remove(n);
                        } else if (_fixed.length < _numbersCount - 1) {
                          _fixed.add(n);
                        }
                      });
                    },
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: l.brandColor,
                    ),
                    onPressed: _generate,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(
                      _generated.isEmpty
                          ? 'Gerar jogos inéditos'
                          : 'Gerar novas sugestões',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_generated.isNotEmpty) ...[
          const SizedBox(height: 14),
          for (var i = 0; i < _generated.length; i++)
            Builder(
              builder: (ctx) {
                final nums = _generated[i];
                final check = widget.controller.checkRawNumbers(
                  nums,
                  lottery: l,
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Sugestão #${i + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(width: 8),
                              StatusPill(
                                label: 'Inédito',
                                color: isDark
                                    ? l.brandLightColor
                                    : l.brandDarkColor,
                                backgroundColor: l.brandColor.withValues(
                                  alpha: 0.14,
                                ),
                                icon: Icons.verified_rounded,
                                fontSize: 10.5,
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Copiar',
                                visualDensity: VisualDensity.compact,
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(
                                      text: formatNumbersLine(nums),
                                    ),
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Números copiados!'),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.copy_rounded, size: 18),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 5,
                            runSpacing: 5,
                            children: [
                              for (final n in nums)
                                LotteryBall(
                                  number: n,
                                  size: l == LotteryType.lotofacil ? 31 : 38,
                                  variant: _fixed.contains(n)
                                      ? BallVariant.gold
                                      : normalVariant,
                                  showShadow: false,
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${l.hitLabel(l.trackedHits[1])}: ${check.countFor(l.trackedHits[1])} • ${l.hitLabel(l.trackedHits[2])}: ${check.countFor(l.trackedHits[2])}',
                                  style: TextStyle(
                                    fontSize: 11.8,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () async {
                                  await widget.controller.addGame(
                                    name: 'Gerado (${_mode.label})',
                                    numbers: nums,
                                    lottery: l,
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Salvo em Jogos!'),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.bookmark_add_outlined,
                                  size: 17,
                                ),
                                label: const Text('Salvar'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ],
    );
  }
}

class _OddsTab extends StatelessWidget {
  const _OddsTab({required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l = controller.activeLottery;
    final price = controller.settings.betPriceFor(l);
    final rows = AnalyticsService.buildOddsTable(price, lottery: l);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.calculate_outlined, color: l.brandColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${l.displayName}: aposta simples de ${l.minPick} dezenas = ${formatCurrency(price)} (editável em Ajustes).',
                    style: const TextStyle(fontSize: 12.5, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              color: row.count == l.minPick
                  ? l.brandColor.withValues(alpha: isDark ? 0.18 : 0.08)
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(13),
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
                            color: l.brandColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${row.count} dezenas',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? l.brandLightColor
                                  : l.brandDarkColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${formatInt(row.equivalentSimpleBets)} ${row.equivalentSimpleBets == 1 ? 'aposta' : 'apostas'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          formatCurrency(row.price),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        for (final h in l.prizeHits)
                          _OddsCell(
                            l.hitLabel(h),
                            formatOdds(row.oddsByHits[h] ?? 0),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _OddsCell extends StatelessWidget {
  const _OddsCell(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
