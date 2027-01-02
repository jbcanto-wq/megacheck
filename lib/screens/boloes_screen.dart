import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/bolao.dart';
import '../models/lottery_type.dart';
import '../services/bulk_parser.dart';
import '../services/formatters.dart';
import '../services/platform_bridge.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/games_field.dart';
import '../widgets/lottery_ball.dart';

class BoloesScreen extends StatelessWidget {
  const BoloesScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final lottery = controller.activeLottery;
    final list = controller.boloesFor(lottery);
    final betPrice = controller.settings.betPriceFor(lottery);

    return Scaffold(
      body: list.isEmpty
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        color: lottery.brandColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.groups_rounded,
                        size: 42,
                        color: lottery.brandColor,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Nenhum bolão da ${lottery.displayName}',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Organize apostas em grupo:\n'
                      '• Controle participantes, cotas e quem já pagou\n'
                      '• Calcule automaticamente o valor por cota\n'
                      '• Divida prêmios proporcionalmente e envie no WhatsApp',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: lottery.brandColor,
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              _BolaoEditorScreen(controller: controller),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Criar meu primeiro bolão'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final b = list[i];
                final total = b.totalCost(betPrice);
                final perQuota = b.costPerQuota(betPrice);
                final paidCount = b.participants.where((p) => p.paid).length;
                final allPaid =
                    b.participants.isNotEmpty &&
                    paidCount == b.participants.length;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _BolaoDetailScreen(
                            controller: controller,
                            bolaoId: b.id,
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    b.name,
                                    style: const TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                StatusPill(
                                  label: allPaid
                                      ? 'Tudo pago'
                                      : '$paidCount/${b.participants.length} pagos',
                                  color: allPaid
                                      ? MegaColors.primaryDark
                                      : MegaColors.goldDark,
                                  icon: allPaid
                                      ? Icons.check_circle_rounded
                                      : Icons.pending_outlined,
                                  fontSize: 11,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${b.games.length} ${b.games.length == 1 ? 'jogo' : 'jogos'} • ${b.totalQuotas} ${b.totalQuotas == 1 ? 'cota' : 'cotas'}'
                              '${b.targetConcurso != null ? ' • Conc. ${b.targetConcurso}' : ''}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _MetricMini(
                                    'Total do bolão',
                                    formatCurrency(total),
                                  ),
                                ),
                                Expanded(
                                  child: _MetricMini(
                                    'Valor por cota',
                                    b.totalQuotas > 0
                                        ? formatCurrency(perQuota)
                                        : '—',
                                  ),
                                ),
                                Expanded(
                                  child: _MetricMini(
                                    'Arrecadado',
                                    formatCurrency(b.collectedAmount(betPrice)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: list.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => _BolaoEditorScreen(controller: controller),
                ),
              ),
              backgroundColor: lottery.brandColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Novo bolão',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
    );
  }
}

class _MetricMini extends StatelessWidget {
  const _MetricMini(this.label, this.value);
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
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900),
        ),
      ],
    );
  }
}

class _BolaoEditorScreen extends StatefulWidget {
  const _BolaoEditorScreen({required this.controller, this.existing});

  final AppController controller;
  final Bolao? existing;

  @override
  State<_BolaoEditorScreen> createState() => _BolaoEditorScreenState();
}

class _BolaoEditorScreenState extends State<_BolaoEditorScreen> {
  final _nameCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();
  final _extraCtrl = TextEditingController(text: '0');
  late final GamesTextController _gamesCtrl;
  final _notesCtrl = TextEditingController();
  late final LotteryType _lottery;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _lottery = ex?.lottery ?? widget.controller.activeLottery;
    _gamesCtrl = GamesTextController(_lottery);
    if (ex != null) {
      _nameCtrl.text = ex.name;
      _targetCtrl.text = ex.targetConcurso?.toString() ?? '';
      _extraCtrl.text = ex.extraCost.toStringAsFixed(2).replaceAll('.', ',');
      _notesCtrl.text = ex.notes;
      _gamesCtrl.text = ex.games.map(formatNumbersLine).join('\n');
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _targetCtrl.dispose();
    _extraCtrl.dispose();
    _gamesCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Não salva descartando em silêncio dezenas repetidas ou linhas incompletas.
    final problem = gamesProblem(_gamesCtrl.text, _lottery);
    if (problem != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(problem), backgroundColor: MegaColors.danger),
      );
      return;
    }

    final parsed = BulkGameParser.parse(_gamesCtrl.text, _lottery);
    if (parsed.games.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Adicione pelo menos 1 jogo válido da ${_lottery.displayName} (${_lottery.minPick} a ${_lottery.maxPick} dezenas).',
          ),
        ),
      );
      return;
    }

    final extra =
        double.tryParse(
          _extraCtrl.text.trim().replaceAll('.', '').replaceAll(',', '.'),
        ) ??
        0;
    final target = int.tryParse(_targetCtrl.text.trim());
    final games = parsed.games.map((g) => g.numbers).toList();
    final name = _nameCtrl.text.trim().isEmpty
        ? 'Bolão ${_lottery.shortName}'
        : _nameCtrl.text.trim();

    if (widget.existing != null) {
      await widget.controller.updateBolao(
        widget.existing!.copyWith(
          name: name,
          games: games,
          targetConcurso: target,
          clearTargetConcurso: target == null,
          extraCost: extra,
          notes: _notesCtrl.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context);
    } else {
      final b = Bolao(
        id: '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(99999)}',
        name: name,
        lottery: _lottery,
        games: games,
        participants: const [],
        createdAt: DateTime.now(),
        targetConcurso: target,
        extraCost: extra,
        notes: _notesCtrl.text.trim(),
      );
      await widget.controller.addBolao(b);
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => _BolaoDetailScreen(
              controller: widget.controller,
              bolaoId: b.id,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ex = widget.existing;
    final hint = _lottery == LotteryType.megasena
        ? 'Um jogo por linha:\n04 12 23 35 48 59\n07 14 21 28 35 42'
        : 'Um jogo por linha (15 a 20 dezenas):\n01 02 03 05 06 08 10 12 14 16 17 19 20 23 25';

    return Scaffold(
      appBar: AppBar(
        title: Text(ex == null ? 'Novo Bolão (${_lottery.displayName})' : 'Editar Bolão'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nome do bolão',
              hintText: 'Ex: Bolão da Família / Firma',
              prefixIcon: Icon(Icons.groups_outlined),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _targetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Concurso',
                    hintText:
                        '${widget.controller.latestDraw?.nextConcurso ?? widget.controller.latestConcursoFor(_lottery) + 1}',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _extraCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Tarifa extra (R\$)',
                    hintText: '0,00',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Jogos do bolão (um por linha)',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _gamesCtrl,
            maxLines: 6,
            keyboardType: TextInputType.multiline,
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: const [DezenaSeparatorFormatter()],
            decoration: InputDecoration(
              hintText: hint,
              alignLabelWithHint: true,
            ),
          ),
          GamesCounter(controller: _gamesCtrl, lottery: _lottery),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                final saved = widget.controller.gamesFor(_lottery);
                if (saved.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Você ainda não tem jogos salvos nesta loteria.'),
                    ),
                  );
                  return;
                }
                final lines = saved.map((g) => formatNumbersLine(g.numbers)).join('\n');
                setState(() {
                  _gamesCtrl.text = _gamesCtrl.text.trim().isEmpty
                      ? lines
                      : '${_gamesCtrl.text.trim()}\n$lines';
                });
              },
              icon: const Icon(Icons.playlist_add_rounded, size: 18),
              label: const Text('Importar meus jogos salvos'),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Observações / Chave Pix (opcional)',
              prefixIcon: Icon(Icons.notes_rounded),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _lottery.brandColor,
              foregroundColor: Colors.white,
            ),
            onPressed: _save,
            icon: const Icon(Icons.save_rounded),
            label: const Text('Salvar bolão'),
          ),
        ),
      ),
    );
  }
}

class _BolaoDetailScreen extends StatefulWidget {
  const _BolaoDetailScreen({
    required this.controller,
    required this.bolaoId,
  });

  final AppController controller;
  final String bolaoId;

  @override
  State<_BolaoDetailScreen> createState() => _BolaoDetailScreenState();
}

class _BolaoDetailScreenState extends State<_BolaoDetailScreen> {
  final _prizeCtrl = TextEditingController();

  Bolao? _find() {
    for (final b in widget.controller.allBoloes) {
      if (b.id == widget.bolaoId) return b;
    }
    return null;
  }

  @override
  void dispose() {
    _prizeCtrl.dispose();
    super.dispose();
  }

  Future<void> _addParticipant(Bolao b) async {
    final nameCtrl = TextEditingController();
    int quotas = 1;
    final added = await showDialog<BolaoParticipant>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Adicionar participante'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nome',
                  hintText: 'Ex: Maria Silva',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Cotas:',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Row(
                    children: [
                      IconButton.outlined(
                        onPressed: quotas > 1
                            ? () => setLocal(() => quotas--)
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          '$quotas',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      IconButton.outlined(
                        onPressed: () => setLocal(() => quotas++),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(
                  ctx,
                  BolaoParticipant(
                    id: '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(9999)}',
                    name: nameCtrl.text.trim(),
                    quotas: quotas,
                    paid: false,
                  ),
                );
              },
              child: const Text('Adicionar'),
            ),
          ],
        ),
      ),
    );
    if (added != null) {
      await widget.controller.updateBolao(
        b.copyWith(participants: [...b.participants, added]),
      );
    }
  }

  Future<void> _shareSummary(Bolao b, double betPrice, double totalPrize) async {
    final perQuota = b.costPerQuota(betPrice);
    final buf = StringBuffer()
      ..writeln('🎟️ ${b.name} (${b.lottery.displayName})')
      ..writeln(
        'Total: ${formatCurrency(b.totalCost(betPrice))} • ${b.totalQuotas} cota(s) (${formatCurrency(perQuota)}/cota)',
      )
      ..writeln();

    if (b.targetConcurso != null) {
      buf.writeln('Concurso alvo: ${b.targetConcurso}');
    }
    buf.writeln('📋 Jogos:');
    for (var i = 0; i < b.games.length; i++) {
      buf.writeln('${i + 1}. ${formatNumbersLine(b.games[i])}');
    }
    buf
      ..writeln()
      ..writeln('👥 Participantes:');
    for (final p in b.participants) {
      final status = p.paid ? '✅ Pago' : '⏳ Pendente';
      final cost = formatCurrency(p.quotas * perQuota);
      final prize = totalPrize > 0
          ? ' | Prêmio: ${formatCurrency(b.prizeShareFor(p, totalPrize))}'
          : '';
      buf.writeln('• ${p.name} (${p.quotas} cota${p.quotas > 1 ? 's' : ''}) — $cost [$status]$prize');
    }
    if (b.notes.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('Obs: ${b.notes}');
    }

    final text = buf.toString();
    final ok = await PlatformBridge.shareText(text, subject: b.name);
    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Resumo do bolão copiado!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final b = _find();
        if (b == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Bolão')),
            body: const Center(child: Text('Bolão não encontrado.')),
          );
        }

        final betPrice = widget.controller.settings.betPriceFor(b.lottery);
        final totalCost = b.totalCost(betPrice);
        final perQuota = b.costPerQuota(betPrice);
        final collected = b.collectedAmount(betPrice);
        final pending = b.pendingAmount(betPrice);
        final prizeVal =
            double.tryParse(
              _prizeCtrl.text.trim().replaceAll('.', '').replaceAll(',', '.'),
            ) ??
            b.manualPrizeAmount ??
            0;

        return Scaffold(
          appBar: AppBar(
            title: Text(b.name),
            actions: [
              IconButton(
                tooltip: 'Compartilhar prestação de contas',
                onPressed: () => _shareSummary(b, betPrice, prizeVal),
                icon: const Icon(Icons.share_rounded),
              ),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'edit') {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _BolaoEditorScreen(
                          controller: widget.controller,
                          existing: b,
                        ),
                      ),
                    );
                  } else if (v == 'del') {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Excluir bolão?'),
                        content: Text('Deseja remover "${b.name}"?'),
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
                      await widget.controller.deleteBolao(b.id);
                      if (context.mounted) Navigator.pop(context);
                    }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Editar bolão')),
                  PopupMenuItem(
                    value: 'del',
                    child: Text(
                      'Excluir',
                      style: TextStyle(color: MegaColors.danger),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
            children: [
              Card(
                color: b.lottery.brandColor.withValues(alpha: 0.08),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${b.lottery.displayName} • ${b.games.length} jogo(s) • ${b.totalSimpleBets()} aposta(s) simples',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricMini('Total', formatCurrency(totalCost)),
                          ),
                          Expanded(
                            child: _MetricMini(
                              'Por cota (${b.totalQuotas})',
                              b.totalQuotas > 0
                                  ? formatCurrency(perQuota)
                                  : '—',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricMini(
                              'Arrecadado',
                              formatCurrency(collected),
                            ),
                          ),
                          Expanded(
                            child: _MetricMini(
                              'Falta receber',
                              formatCurrency(pending),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Prize split calculator
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Simulador de divisão de prêmio',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _prizeCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          prefixText: 'R\$ ',
                          labelText: 'Valor do prêmio ganho',
                          hintText: 'Ex: 15000,00',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    'Participantes e cotas',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  FilledButton.tonalIcon(
                    onPressed: () => _addParticipant(b),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text('Adicionar'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (b.participants.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Adicione os participantes do bolão para calcular automaticamente o valor de cada cota.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < b.participants.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        Builder(
                          builder: (ctx) {
                            final p = b.participants[i];
                            final shareCost = p.quotas * perQuota;
                            final prizeShare = b.prizeShareFor(p, prizeVal);
                            return ListTile(
                              leading: Checkbox(
                                value: p.paid,
                                onChanged: (val) async {
                                  final updated = List<BolaoParticipant>.from(
                                    b.participants,
                                  );
                                  updated[i] = p.copyWith(paid: val == true);
                                  await widget.controller.updateBolao(
                                    b.copyWith(participants: updated),
                                  );
                                },
                              ),
                              title: Text(
                                '${p.name} (${p.quotas} ${p.quotas == 1 ? 'cota' : 'cotas'})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${p.paid ? "Pago" : "Pendente"} • ${formatCurrency(shareCost)}'
                                '${prizeShare > 0 ? '\nRecebe de prêmio: ${formatCurrency(prizeShare)}' : ''}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  final updated = List<BolaoParticipant>.from(
                                    b.participants,
                                  )..removeAt(i);
                                  await widget.controller.updateBolao(
                                    b.copyWith(participants: updated),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              const Text(
                'Jogos deste bolão',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < b.games.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Jogo ${i + 1}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 5,
                            runSpacing: 5,
                            children: [
                              for (final n in b.games[i])
                                LotteryBall(
                                  number: n,
                                  size: b.lottery == LotteryType.lotofacil
                                      ? 30
                                      : 35,
                                  variant: b.lottery == LotteryType.lotofacil
                                      ? BallVariant.purple
                                      : BallVariant.emerald,
                                  showShadow: false,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
