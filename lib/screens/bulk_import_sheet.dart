import 'package:material_ui/material_ui.dart';

import '../services/bulk_parser.dart';
import '../services/formatters.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/lottery_ball.dart';

Future<int> showBulkImportSheet(
  BuildContext context,
  AppController controller,
) async {
  final added = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => _BulkImportSheet(controller: controller),
  );
  return added ?? 0;
}

class _BulkImportSheet extends StatefulWidget {
  const _BulkImportSheet({required this.controller});
  final AppController controller;

  @override
  State<_BulkImportSheet> createState() => _BulkImportSheetState();
}

class _BulkImportSheetState extends State<_BulkImportSheet> {
  final _ctrl = TextEditingController();
  BulkParseResult? _parsed;
  final Set<int> _selectedIndices = {};

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _analyze() {
    final res = BulkGameParser.parse(
      _ctrl.text,
      widget.controller.activeLottery,
    );
    setState(() {
      _parsed = res;
      _selectedIndices
        ..clear()
        ..addAll(List.generate(res.games.length, (i) => i));
    });
  }

  Future<void> _import() async {
    final parsed = _parsed;
    if (parsed == null) return;
    final items = <({String name, List<int> numbers})>[];
    for (var i = 0; i < parsed.games.length; i++) {
      if (_selectedIndices.contains(i)) {
        final g = parsed.games[i];
        items.add((name: g.name, numbers: g.numbers));
      }
    }
    final added = await widget.controller.addGamesBulk(items);
    if (mounted) Navigator.pop(context, added);
  }

  @override
  Widget build(BuildContext context) {
    final lottery = widget.controller.activeLottery;
    final example = lottery.poolSize == 60
        ? 'Ex:\nJogo A: 04 12 23 35 48 59\n01-08-19-27-33-52\n05, 11, 22, 34, 45, 60'
        : 'Ex:\nJogo 1: 01 02 04 06 07 09 10 12 14 15 17 19 20 23 25';

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Text(
              'Colar vários jogos (${lottery.displayName})',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              'Cole uma mensagem do WhatsApp ou bloco de notas com um jogo por linha (${lottery.minPick} a ${lottery.maxPick} dezenas de 01 a ${lottery.poolSize}).',
              style: TextStyle(
                fontSize: 12.5,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: example,
                alignLabelWithHint: true,
              ),
              onChanged: (_) => _analyze(),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: _analyze,
              icon: const Icon(Icons.document_scanner_outlined),
              label: const Text('Identificar jogos no texto'),
            ),
            if (_parsed != null) ...[
              const SizedBox(height: 14),
              Text(
                '${_parsed!.games.length} jogo(s) válido(s) identificado(s)'
                '${_parsed!.ignoredLines.isNotEmpty ? ' • ${_parsed!.ignoredLines.length} linha(s) ignorada(s)' : ''}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < _parsed!.games.length; i++)
                Builder(
                  builder: (ctx) {
                    final candidate = _parsed!.games[i];
                    final check = widget.controller.checkRawNumbers(
                      candidate.numbers,
                      lottery: lottery,
                    );
                    final isChecked = _selectedIndices.contains(i);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: CheckboxListTile(
                        value: isChecked,
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              _selectedIndices.add(i);
                            } else {
                              _selectedIndices.remove(i);
                            }
                          });
                        },
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                candidate.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            StatusPill(
                              label: check.hasAlreadyWonSena
                                  ? 'Já saiu!'
                                  : 'Inédito',
                              color: check.hasAlreadyWonSena
                                  ? MegaColors.danger
                                  : lottery.brandColor,
                              fontSize: 10,
                            ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            formatNumbersLine(candidate.numbers),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _selectedIndices.isEmpty ? null : _import,
                icon: const Icon(Icons.playlist_add_check_rounded),
                label: Text(
                  'Salvar ${_selectedIndices.length} jogo(s) selecionado(s)',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
