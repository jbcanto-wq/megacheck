import 'package:material_ui/material_ui.dart';

import '../models/draw.dart';
import '../services/formatters.dart';
import '../state/app_controller.dart';
import '../widgets/draw_card.dart';

enum _DrawFilter { all, accumulated, winners, special }

class DrawsScreen extends StatefulWidget {
  const DrawsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<DrawsScreen> createState() => _DrawsScreenState();
}

class _DrawsScreenState extends State<DrawsScreen> {
  final _searchCtrl = TextEditingController();
  _DrawFilter _filter = _DrawFilter.all;
  bool _newestFirst = true;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<MegaDraw> _filteredDraws(Set<int> highlightOut) {
    final lottery = widget.controller.activeLottery;
    final query = _searchCtrl.text.trim();
    final tokens = query
        .split(RegExp(r'[\s,;\-/]+'))
        .where((e) => e.isNotEmpty)
        .toList();

    int? exactConcurso;
    int? yearFilter;
    final numberTokens = <int>[];

    if (tokens.length == 1) {
      final single = int.tryParse(tokens.first);
      if (single != null) {
        if (single >= 1996 && single <= 2100) {
          yearFilter = single;
        } else if (single > lottery.poolSize) {
          exactConcurso = single;
        } else {
          numberTokens.add(single);
        }
      }
    } else if (tokens.length > 1) {
      for (final t in tokens) {
        final n = int.tryParse(t);
        if (n != null && n >= 1 && n <= lottery.poolSize) {
          numberTokens.add(n);
        }
      }
    }

    highlightOut.addAll(numberTokens);

    final out = <MegaDraw>[];
    for (final d in widget.controller.draws) {
      if (_filter == _DrawFilter.accumulated && !d.accumulated) continue;
      if (_filter == _DrawFilter.winners && d.accumulated) continue;
      if (_filter == _DrawFilter.special && !d.isSpecial) continue;

      if (query.isNotEmpty) {
        if (exactConcurso != null) {
          if (d.concurso != exactConcurso &&
              !d.concurso.toString().contains(tokens.first)) {
            continue;
          }
        } else if (yearFilter != null) {
          if (parseYearFromBrDate(d.date) != yearFilter &&
              d.concurso != yearFilter) {
            continue;
          }
        } else if (numberTokens.isNotEmpty) {
          var allPresent = true;
          for (final nt in numberTokens) {
            if (!d.numbers.contains(nt)) {
              allPresent = false;
              break;
            }
          }
          final isConcursoMatch =
              tokens.length == 1 && d.concurso.toString() == tokens.first;
          if (!allPresent && !isConcursoMatch) continue;
        } else {
          final qLower = query.toLowerCase();
          if (!d.concurso.toString().contains(qLower) &&
              !d.date.contains(qLower) &&
              !d.location.toLowerCase().contains(qLower)) {
            continue;
          }
        }
      }
      out.add(d);
    }

    if (!_newestFirst) {
      out.sort((a, b) => a.concurso.compareTo(b.concurso));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final lottery = widget.controller.activeLottery;
    final highlight = <int>{};
    final list = _filteredDraws(highlight);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Concurso, ano (2025) ou dezenas (05 12 20)',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _filterChip('Todos', _DrawFilter.all),
              const SizedBox(width: 8),
              _filterChip('Acumulados', _DrawFilter.accumulated),
              const SizedBox(width: 8),
              _filterChip('Com ganhador', _DrawFilter.winners),
              const SizedBox(width: 8),
              _filterChip('Especiais', _DrawFilter.special),
              const SizedBox(width: 8),
              ActionChip(
                avatar: Icon(
                  _newestFirst
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  size: 16,
                ),
                label: Text(_newestFirst ? 'Recentes' : 'Antigos'),
                onPressed: () => setState(() => _newestFirst = !_newestFirst),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 6),
          child: Row(
            children: [
              Text(
                '${formatInt(list.length)} ${list.length == 1 ? 'sorteio' : 'sorteios'} (${lottery.displayName})',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (highlight.isNotEmpty) ...[
                const Spacer(),
                Text(
                  'Destacando: ${highlight.map(pad2).join(', ')}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: lottery.brandColor,
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => widget.controller.syncNow(),
            child: list.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 80),
                      Icon(
                        Icons.search_off_rounded,
                        size: 52,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Nenhum sorteio corresponde à busca.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final d = list[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: DrawCard(
                          draw: d,
                          lottery: lottery,
                          highlightNumbers: highlight,
                          onTap: () => showDrawDetailSheet(
                            context: context,
                            draw: d,
                            savedGames: widget.controller.games,
                            lottery: lottery,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, _DrawFilter value) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}
