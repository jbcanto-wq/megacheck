import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import '../widgets/game_card.dart';
import 'bulk_import_sheet.dart';
import 'game_detail_screen.dart';
import 'game_editor_screen.dart';

enum _GameFilter { all, withFuture, unseenOnly, repeatedJackpot }

class MyGamesScreen extends StatefulWidget {
  const MyGamesScreen({
    super.key,
    required this.controller,
    required this.onOpenGenerator,
  });

  final AppController controller;
  final VoidCallback onOpenGenerator;

  @override
  State<MyGamesScreen> createState() => _MyGamesScreenState();
}

class _MyGamesScreenState extends State<MyGamesScreen> {
  _GameFilter _filter = _GameFilter.all;

  @override
  Widget build(BuildContext context) {
    final lottery = widget.controller.activeLottery;
    final allGames = widget.controller.games;

    final filtered = allGames.where((g) {
      final res = widget.controller.checkForGame(g);
      return switch (_filter) {
        _GameFilter.all => true,
        _GameFilter.withFuture => res.futureMatches.isNotEmpty,
        _GameFilter.unseenOnly => !res.hasAlreadyWonSena,
        _GameFilter.repeatedJackpot => res.hasAlreadyWonSena,
      };
    }).toList();

    return Scaffold(
      body: allGames.isEmpty
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: lottery.brandColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.confirmation_number_outlined,
                        size: 42,
                        color: lottery.brandColor,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Nenhum jogo da ${lottery.displayName}',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cadastre suas apostas (${lottery.minPick} a ${lottery.maxPick} dezenas) ou cole vários jogos de uma vez para conferir no histórico e nos próximos concursos.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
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
                              GameEditorScreen(controller: widget.controller),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Cadastrar jogo no volante'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final added = await showBulkImportSheet(
                          context,
                          widget.controller,
                        );
                        if (added > 0 && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('$added jogo(s) salvo(s)!'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.content_paste_go_rounded),
                      label: const Text('Colar vários jogos'),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: widget.onOpenGenerator,
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('Gerar jogo inédito'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                    children: [
                      ChoiceChip(
                        label: Text('Todos (${allGames.length})'),
                        selected: _filter == _GameFilter.all,
                        onSelected: (_) =>
                            setState(() => _filter = _GameFilter.all),
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        avatar: const Icon(
                          Icons.content_paste_go_rounded,
                          size: 16,
                        ),
                        label: const Text('Colar vários'),
                        onPressed: () async {
                          final added = await showBulkImportSheet(
                            context,
                            widget.controller,
                          );
                          if (added > 0 && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('$added jogo(s) salvo(s)!'),
                              ),
                            );
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Com resultado novo'),
                        selected: _filter == _GameFilter.withFuture,
                        onSelected: (_) =>
                            setState(() => _filter = _GameFilter.withFuture),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Inéditos'),
                        selected: _filter == _GameFilter.unseenOnly,
                        onSelected: (_) =>
                            setState(() => _filter = _GameFilter.unseenOnly),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(
                          'Já saiu ${lottery.hitLabel(lottery.jackpotHits)}',
                        ),
                        selected: _filter == _GameFilter.repeatedJackpot,
                        onSelected: (_) => setState(
                          () => _filter = _GameFilter.repeatedJackpot,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => widget.controller.syncNow(),
                    child: filtered.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 80),
                              Text(
                                'Nenhum jogo neste filtro.',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final g = filtered[index];
                              final check = widget.controller.checkForGame(g);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: GameCard(
                                  game: g,
                                  checkResult: check,
                                  latestConcurso:
                                      widget.controller.latestConcurso,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => GameDetailScreen(
                                        controller: widget.controller,
                                        gameId: g.id,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
      floatingActionButton: allGames.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      GameEditorScreen(controller: widget.controller),
                ),
              ),
              backgroundColor: lottery.brandColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                'Novo ${lottery.shortName}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
    );
  }
}
