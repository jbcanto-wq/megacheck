import 'package:material_ui/material_ui.dart';

import '../models/lottery_type.dart';
import '../state/app_controller.dart';
import '../theme/app_theme.dart';
import 'boloes_screen.dart';
import 'dashboard_screen.dart';
import 'draws_screen.dart';
import 'my_games_screen.dart';
import 'settings_sheet.dart';
import 'stats_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  int _statsSubTab = 0;
  int _statsSubTabToken = 0;

  void _openGenerator() {
    setState(() {
      _tabIndex = 4;
      _statsSubTab = 1;
      _statsSubTabToken++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        if (!ctrl.isInitialized) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFF1CC56A), MegaColors.primaryDark],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'M',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const CircularProgressIndicator(color: MegaColors.primary),
                  const SizedBox(height: 12),
                  const Text(
                    'Carregando Mega-Sena e Lotofácil...',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          );
        }

        final lottery = ctrl.activeLottery;
        final newFutureCount = ctrl.gamesWithNewFutureResults;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 14,
            title: _LotterySwitcher(
              active: lottery,
              onSelect: (next) => ctrl.setActiveLottery(next),
            ),
            actions: [
              IconButton(
                tooltip: 'Atualizar sorteios',
                onPressed: ctrl.isSyncing
                    ? null
                    : () => ctrl.syncNow(syncAll: true),
                icon: ctrl.isSyncing
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: lottery.brandColor,
                        ),
                      )
                    : const Icon(Icons.sync_rounded),
              ),
              IconButton(
                tooltip: 'Ajustes e backup',
                onPressed: () => showSettingsSheet(context, ctrl),
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: IndexedStack(
            index: _tabIndex,
            children: [
              DashboardScreen(
                controller: ctrl,
                onNavigateTab: (i) => setState(() => _tabIndex = i),
                onOpenGenerator: _openGenerator,
              ),
              MyGamesScreen(
                controller: ctrl,
                onOpenGenerator: _openGenerator,
              ),
              BoloesScreen(controller: ctrl),
              DrawsScreen(controller: ctrl),
              StatsScreen(
                controller: ctrl,
                requestedSubTab: _statsSubTab,
                subTabRequestToken: _statsSubTabToken,
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            indicatorColor: lottery.brandColor.withValues(
              alpha: isDark ? 0.28 : 0.14,
            ),
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: Icon(
                  Icons.home_rounded,
                  color: isDark ? lottery.brandLightColor : lottery.brandColor,
                ),
                label: 'Início',
              ),
              NavigationDestination(
                icon: newFutureCount > 0
                    ? Badge.count(
                        count: newFutureCount,
                        child: const Icon(Icons.confirmation_number_outlined),
                      )
                    : const Icon(Icons.confirmation_number_outlined),
                selectedIcon: newFutureCount > 0
                    ? Badge.count(
                        count: newFutureCount,
                        child: Icon(
                          Icons.confirmation_number_rounded,
                          color: isDark
                              ? lottery.brandLightColor
                              : lottery.brandColor,
                        ),
                      )
                    : Icon(
                        Icons.confirmation_number_rounded,
                        color: isDark
                            ? lottery.brandLightColor
                            : lottery.brandColor,
                      ),
                label: 'Jogos',
              ),
              NavigationDestination(
                icon: const Icon(Icons.groups_outlined),
                selectedIcon: Icon(
                  Icons.groups_rounded,
                  color: isDark ? lottery.brandLightColor : lottery.brandColor,
                ),
                label: 'Bolões',
              ),
              NavigationDestination(
                icon: const Icon(Icons.history_outlined),
                selectedIcon: Icon(
                  Icons.history_rounded,
                  color: isDark ? lottery.brandLightColor : lottery.brandColor,
                ),
                label: 'Sorteios',
              ),
              NavigationDestination(
                icon: const Icon(Icons.insights_outlined),
                selectedIcon: Icon(
                  Icons.insights_rounded,
                  color: isDark ? lottery.brandLightColor : lottery.brandColor,
                ),
                label: 'Estatíst.',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LotterySwitcher extends StatelessWidget {
  const _LotterySwitcher({required this.active, required this.onSelect});

  final LotteryType active;
  final ValueChanged<LotteryType> onSelect;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark ? MegaColors.cardDarkElevated : Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark ? const Color(0xFF2B4133) : const Color(0xFFD4E2D8),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final l in LotteryType.values)
            InkWell(
              onTap: () => onSelect(l),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: active == l ? l.brandColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  l.displayName,
                  style: TextStyle(
                    fontSize: 12.2,
                    fontWeight: FontWeight.w800,
                    color: active == l
                        ? Colors.white
                        : (isDark
                              ? const Color(0xFFB5C7BA)
                              : const Color(0xFF425449)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
