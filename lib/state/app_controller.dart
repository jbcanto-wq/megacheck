import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/bolao.dart';
import '../models/draw.dart';
import '../models/lottery_type.dart';
import '../models/saved_game.dart';
import '../models/settings.dart';
import '../services/analytics_service.dart';
import '../services/mega_api_service.dart';
import '../services/platform_bridge.dart';
import '../services/prize_checker.dart';
import '../services/storage_service.dart';

class AppController extends ChangeNotifier {
  AppController({
    StorageService? storage,
    MegaApiService? api,
  }) : _storage = storage ?? StorageService(),
       _api = api ?? MegaApiService();

  final StorageService _storage;
  final MegaApiService _api;

  bool _isInitialized = false;
  bool _isSyncing = false;
  String? _syncError;
  int _lastNewDrawsCount = 0;
  String? _syncSuccessMessage;

  final Map<LotteryType, List<MegaDraw>> _drawsByLottery = {
    LotteryType.megasena: const [],
    LotteryType.lotofacil: const [],
  };
  final Map<LotteryType, HistoryStats> _statsByLottery = {
    LotteryType.megasena: HistoryStats.empty(lottery: LotteryType.megasena),
    LotteryType.lotofacil: HistoryStats.empty(lottery: LotteryType.lotofacil),
  };

  List<SavedGame> _games = [];
  List<Bolao> _boloes = [];
  AppSettings _settings = const AppSettings();

  final Map<String, GameCheckResult> _checkCache = {};

  bool get isInitialized => _isInitialized;
  bool get isSyncing => _isSyncing;
  String? get syncError => _syncError;
  int get lastNewDrawsCount => _lastNewDrawsCount;
  String? get syncSuccessMessage => _syncSuccessMessage;

  LotteryType get activeLottery => _settings.activeLottery;
  AppSettings get settings => _settings;

  List<MegaDraw> drawsFor(LotteryType lottery) =>
      _drawsByLottery[lottery] ?? const [];
  List<MegaDraw> get draws => drawsFor(activeLottery);
  MegaDraw? get latestDraw => draws.isEmpty ? null : draws.first;
  int latestConcursoFor(LotteryType lottery) {
    final list = drawsFor(lottery);
    return list.isEmpty ? 0 : list.first.concurso;
  }

  int get latestConcurso => latestConcursoFor(activeLottery);

  HistoryStats statsFor(LotteryType lottery) =>
      _statsByLottery[lottery] ?? HistoryStats.empty(lottery: lottery);
  HistoryStats get stats => statsFor(activeLottery);

  List<SavedGame> get allGames => List.unmodifiable(_games);
  List<SavedGame> gamesFor(LotteryType lottery) =>
      _games.where((g) => g.lottery == lottery).toList();
  List<SavedGame> get games => gamesFor(activeLottery);

  List<Bolao> get allBoloes => List.unmodifiable(_boloes);
  List<Bolao> boloesFor(LotteryType lottery) =>
      _boloes.where((b) => b.lottery == lottery).toList();
  List<Bolao> get boloes => boloesFor(activeLottery);

  int get gamesWithNewFutureResults {
    var count = 0;
    for (final g in games) {
      if (checkForGame(g).futureMatches.isNotEmpty) count++;
    }
    return count;
  }

  /// Accumulated hits summary across all saved games of the active lottery.
  Map<int, int> get accumulatedHitsForActiveLottery {
    final totals = <int, int>{
      for (final h in activeLottery.trackedHits) h: 0,
    };
    for (final g in games) {
      final res = checkForGame(g);
      for (final h in activeLottery.trackedHits) {
        totals[h] = (totals[h] ?? 0) + res.countFor(h);
      }
    }
    return totals;
  }

  Future<void> init() async {
    if (_isInitialized) return;

    final results = await Future.wait([
      _storage.loadDraws(LotteryType.megasena),
      _storage.loadDraws(LotteryType.lotofacil),
      _storage.loadGames(),
      _storage.loadBoloes(),
      _storage.loadSettings(),
    ]);

    _drawsByLottery[LotteryType.megasena] = results[0] as List<MegaDraw>;
    _drawsByLottery[LotteryType.lotofacil] = results[1] as List<MegaDraw>;
    _games = List<SavedGame>.from(results[2] as List<SavedGame>);
    _boloes = List<Bolao>.from(results[3] as List<Bolao>);
    _settings = results[4] as AppSettings;

    _recomputeStats(LotteryType.megasena);
    _recomputeStats(LotteryType.lotofacil);
    _isInitialized = true;
    notifyListeners();

    if (_settings.notificationsEnabled) {
      // Android 13+: sem este pedido uma instalação nova nunca recebe alertas.
      PlatformBridge.requestNotificationPermission();
      PlatformBridge.setBackgroundChecksEnabled(true);
    }

    if (_settings.autoUpdateOnOpen) {
      syncNow(silentIfNoNew: true);
    }
  }

  void _recomputeStats(LotteryType lottery) {
    _statsByLottery[lottery] = AnalyticsService.computeStats(
      _drawsByLottery[lottery] ?? const [],
      lottery: lottery,
    );
    _checkCache.clear();
  }

  Future<void> setActiveLottery(LotteryType lottery) async {
    if (_settings.activeLottery == lottery) return;
    _syncError = null;
    _syncSuccessMessage = null;
    _settings = _settings.copyWith(activeLottery: lottery);
    notifyListeners();
    await _storage.saveSettings(_settings);
  }

  GameCheckResult checkForGame(SavedGame game) {
    final l = game.lottery;
    final key =
        '${l.id}|${game.id}|${game.numbers.join(",")}|${game.registeredAfterConcurso}|${game.targetConcurso}|${game.trackAllFuture}|${latestConcursoFor(l)}|${drawsFor(l).length}';
    final cached = _checkCache[key];
    if (cached != null) return cached;
    final result = AnalyticsService.checkSavedGame(game, drawsFor(l));
    _checkCache[key] = result;
    return result;
  }

  GameCheckResult checkRawNumbers(
    List<int> numbers, {
    LotteryType? lottery,
  }) {
    final l = lottery ?? activeLottery;
    return AnalyticsService.checkNumbers(
      numbers,
      drawsFor(l),
      lottery: l,
    );
  }

  void clearSyncNotice() {
    _syncSuccessMessage = null;
    _syncError = null;
    _lastNewDrawsCount = 0;
    notifyListeners();
  }

  Future<bool> syncNow({
    LotteryType? lottery,
    bool forceFull = false,
    bool silentIfNoNew = false,
    bool syncAll = false,
  }) async {
    if (_isSyncing) return false;
    _isSyncing = true;
    _syncError = null;
    _syncSuccessMessage = null;
    notifyListeners();

    final targets = syncAll
        ? LotteryType.values
        : [lottery ?? activeLottery];

    var totalNew = 0;
    final messages = <String>[];
    String? firstError;

    for (final target in targets) {
      try {
        final prevMax = latestConcursoFor(target);
        final known = drawsFor(target).map((d) => d.concurso).toSet();
        final result = await _api.syncDraws(
          lottery: target,
          currentDraws: drawsFor(target),
          forceFull: forceFull,
        );
        _drawsByLottery[target] = result.draws;
        _recomputeStats(target);
        await _storage.saveDraws(target, result.draws);

        final now = DateTime.now();
        _settings = target == LotteryType.megasena
            ? _settings.copyWith(lastSyncAt: now, lastSyncSource: result.source)
            : _settings.copyWith(
                lastLotofacilSyncAt: now,
                lastSyncSource: result.source,
              );
        await _storage.saveSettings(_settings);

        totalNew += result.newDrawsCount;
        if (result.newDrawsCount > 0) {
          final newDraws = result.draws
              .where(
                (d) => !known.contains(d.concurso) && d.concurso > prevMax - 50,
              )
              .toList()
            ..sort((a, b) => a.concurso.compareTo(b.concurso));

          messages.add(
            '${target.displayName}: ${result.newDrawsCount} novo(s) • Conc. ${result.latestConcurso}',
          );

          if (_settings.notificationsEnabled) {
            var notifiedPrize = false;
            final alreadyShown = await PlatformBridge.getBackgroundNotified(
              target.id,
            );
            for (final draw in newDraws) {
              if (alreadyShown.contains(draw.concurso)) continue;
              final winners = PrizeChecker.findWinnersForDraw(
                draw: draw,
                lottery: target,
                games: _games,
                boloes: _boloes,
                includeBoloes: _settings.notifyCheckBoloes,
              );
              if (winners.isNotEmpty) {
                notifiedPrize = true;
                final msg = PrizeChecker.formatPrizeNotification(
                  lottery: target,
                  concurso: draw.concurso,
                  winners: winners,
                );
                await PlatformBridge.showNotification(
                  id: (target == LotteryType.megasena ? 4000 : 5000) +
                      (draw.concurso % 900),
                  title: msg.title,
                  body: msg.body,
                  isPrize: true,
                );
              }
            }

            if (!notifiedPrize &&
                result.latestConcurso > prevMax &&
                !_settings.notifyOnlyOnPrize &&
                !alreadyShown.contains(result.latestConcurso)) {
              final latest = result.draws.first;
              final hitsMsg = _buildBestHitSummary(target, latest);
              await PlatformBridge.showNotification(
                id: target == LotteryType.megasena ? 2001 : 2002,
                title:
                    'Novo resultado da ${target.displayName} (${result.latestConcurso})',
                body: hitsMsg ?? 'Confira as dezenas sorteadas no MegaCheck!',
                isPrize: false,
              );
            }
          }

          await PlatformBridge.markConcursoNotified(
            lotteryId: target.id,
            concurso: result.latestConcurso,
          );
        }
      } catch (e) {
        firstError ??= e.toString().replaceFirst('Exception: ', '');
      }
    }

    _lastNewDrawsCount = totalNew;
    if (totalNew > 0) {
      _syncSuccessMessage = messages.join(' | ');
    } else if (firstError != null && messages.isEmpty) {
      _syncError = firstError;
    } else if (!silentIfNoNew) {
      _syncSuccessMessage =
          'Tudo atualizado! ${activeLottery.displayName}: Conc. $latestConcurso.';
    }

    _isSyncing = false;
    notifyListeners();
    return firstError == null;
  }

  List<WinningEntry> latestDrawWinnersFor(LotteryType lottery) {
    final list = drawsFor(lottery);
    if (list.isEmpty) return const [];
    return PrizeChecker.findWinnersForDraw(
      draw: list.first,
      lottery: lottery,
      games: _games,
      boloes: _boloes,
      includeBoloes: _settings.notifyCheckBoloes,
    );
  }

  bool shouldShowPrizeCelebration(LotteryType lottery) {
    final winners = latestDrawWinnersFor(lottery);
    if (winners.isEmpty) return false;
    final latest = latestConcursoFor(lottery);
    return latest > _settings.dismissedPrizeFor(lottery);
  }

  Future<void> dismissPrizeCelebration(LotteryType lottery) async {
    final latest = latestConcursoFor(lottery);
    _settings = lottery == LotteryType.megasena
        ? _settings.copyWith(dismissedPrizeMega: latest)
        : _settings.copyWith(dismissedPrizeLoto: latest);
    notifyListeners();
    await _storage.saveSettings(_settings);
  }

  String? _buildBestHitSummary(LotteryType lottery, MegaDraw draw) {
    final checks = AnalyticsService.checkDrawAgainstGames(
      draw,
      gamesFor(lottery).where((g) => g.participatesIn(draw.concurso)).toList(),
      lottery: lottery,
    );
    if (checks.isEmpty) return null;
    final best = checks.first;
    final label = lottery.hitLabel(best.match.hitCount);
    return 'Melhor jogo: "${best.game.name}" com ${acertosLabel(best.match.hitCount)} ($label).';
  }

  Future<SavedGame> addGame({
    required String name,
    required List<int> numbers,
    LotteryType? lottery,
    int? targetConcurso,
    bool trackAllFuture = true,
    String notes = '',
  }) async {
    final targetLottery = lottery ?? activeLottery;
    final cleanNums = numbers.toSet().toList()..sort();
    final id =
        '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(99999)}';
    final sameLotteryCount = gamesFor(targetLottery).length;
    final game = SavedGame(
      id: id,
      name: name.trim().isEmpty
          ? 'Jogo ${sameLotteryCount + 1}'
          : name.trim(),
      numbers: cleanNums,
      createdAt: DateTime.now(),
      lottery: targetLottery,
      registeredAfterConcurso: latestConcursoFor(targetLottery),
      targetConcurso: targetConcurso,
      trackAllFuture: trackAllFuture,
      notes: notes.trim(),
    );
    _games = [game, ..._games];
    await _storage.saveGames(_games);
    notifyListeners();
    return game;
  }

  Future<int> addGamesBulk(
    List<({String name, List<int> numbers})> items, {
    LotteryType? lottery,
  }) async {
    final targetLottery = lottery ?? activeLottery;
    final added = <SavedGame>[];
    final afterConcurso = latestConcursoFor(targetLottery);
    final rng = Random();
    for (final item in items) {
      final cleanNums = item.numbers.toSet().toList()..sort();
      if (cleanNums.length < targetLottery.minPick ||
          cleanNums.length > targetLottery.maxPick) {
        continue;
      }
      added.add(
        SavedGame(
          id: '${DateTime.now().microsecondsSinceEpoch}-${rng.nextInt(999999)}',
          name: item.name.trim().isEmpty
              ? 'Jogo ${_games.length + added.length + 1}'
              : item.name.trim(),
          numbers: cleanNums,
          createdAt: DateTime.now(),
          lottery: targetLottery,
          registeredAfterConcurso: afterConcurso,
          trackAllFuture: true,
        ),
      );
    }
    if (added.isNotEmpty) {
      _games = [...added.reversed, ..._games];
      await _storage.saveGames(_games);
      notifyListeners();
    }
    return added.length;
  }

  Future<void> updateGame(SavedGame updated) async {
    final idx = _games.indexWhere((g) => g.id == updated.id);
    if (idx == -1) return;
    _games[idx] = updated;
    _checkCache.clear();
    await _storage.saveGames(_games);
    notifyListeners();
  }

  Future<void> deleteGame(String id) async {
    _games.removeWhere((g) => g.id == id);
    _checkCache.clear();
    await _storage.saveGames(_games);
    notifyListeners();
  }

  Future<SavedGame> duplicateGame(SavedGame original) async {
    return addGame(
      name: '${original.name} (cópia)',
      numbers: original.numbers,
      lottery: original.lottery,
      targetConcurso: original.targetConcurso,
      trackAllFuture: original.trackAllFuture,
      notes: original.notes,
    );
  }

  // ---- Bolões CRUD ----
  Future<Bolao> addBolao(Bolao bolao) async {
    _boloes = [bolao, ..._boloes];
    await _storage.saveBoloes(_boloes);
    notifyListeners();
    return bolao;
  }

  Future<void> updateBolao(Bolao updated) async {
    final idx = _boloes.indexWhere((b) => b.id == updated.id);
    if (idx == -1) return;
    _boloes[idx] = updated;
    await _storage.saveBoloes(_boloes);
    notifyListeners();
  }

  Future<void> deleteBolao(String id) async {
    _boloes.removeWhere((b) => b.id == id);
    await _storage.saveBoloes(_boloes);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings updated) async {
    final notifChanged =
        updated.notificationsEnabled != _settings.notificationsEnabled;
    _settings = updated;
    await _storage.saveSettings(_settings);
    if (notifChanged) {
      if (updated.notificationsEnabled) {
        await PlatformBridge.requestNotificationPermission();
      }
      await PlatformBridge.setBackgroundChecksEnabled(
        updated.notificationsEnabled,
      );
    }
    notifyListeners();
  }

  String exportGamesJson() {
    final payload = {
      'app': 'MegaCheck',
      'version': '2.0.0',
      'exportedAt': DateTime.now().toIso8601String(),
      'games': _games.map((g) => g.toJson()).toList(),
      'boloes': _boloes.map((b) => b.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<({int gamesAdded, int boloesAdded})> importBackupJson(
    String raw,
  ) async {
    final decoded = jsonDecode(raw);
    List<dynamic> gamesList = const [];
    List<dynamic> boloesList = const [];

    if (decoded is Map<String, dynamic>) {
      if (decoded['games'] is List) {
        gamesList = decoded['games'] as List<dynamic>;
      }
      if (decoded['boloes'] is List) {
        boloesList = decoded['boloes'] as List<dynamic>;
      }
    } else if (decoded is List) {
      gamesList = decoded;
    } else {
      throw const FormatException('Formato de backup inválido.');
    }

    final existingGameIds = _games.map((g) => g.id).toSet();
    final addedGames = <SavedGame>[];
    final rng = Random();
    for (final item in gamesList) {
      final g = SavedGame.fromJson(item as Map<String, dynamic>);
      if (g.numbers.length < g.lottery.minPick ||
          g.numbers.length > g.lottery.maxPick) {
        continue;
      }
      if (g.id.isNotEmpty && existingGameIds.contains(g.id)) continue;
      final id = g.id.isEmpty
          ? '${DateTime.now().microsecondsSinceEpoch}-${rng.nextInt(999999)}'
          : g.id;
      existingGameIds.add(id);
      addedGames.add(g.copyWith(id: id));
    }

    final existingBolaoIds = _boloes.map((b) => b.id).toSet();
    final addedBoloes = <Bolao>[];
    for (final item in boloesList) {
      final b = Bolao.fromJson(item as Map<String, dynamic>);
      if (b.id.isNotEmpty && existingBolaoIds.contains(b.id)) continue;
      final validGames = b.games.where((nums) {
        final unique = nums
            .where((n) => n >= 1 && n <= b.lottery.poolSize)
            .toSet();
        return unique.length == nums.length &&
            nums.length >= b.lottery.minPick &&
            nums.length <= b.lottery.maxPick;
      }).toList();
      if (validGames.isEmpty) continue;
      final id = b.id.isEmpty
          ? '${DateTime.now().microsecondsSinceEpoch}-${rng.nextInt(999999)}'
          : b.id;
      existingBolaoIds.add(id);
      addedBoloes.add(b.copyWith(id: id, games: validGames));
    }

    if (addedGames.isNotEmpty) {
      _games = [...addedGames, ..._games];
      await _storage.saveGames(_games);
    }
    if (addedBoloes.isNotEmpty) {
      _boloes = [...addedBoloes, ..._boloes];
      await _storage.saveBoloes(_boloes);
    }
    notifyListeners();
    return (gamesAdded: addedGames.length, boloesAdded: addedBoloes.length);
  }
}
