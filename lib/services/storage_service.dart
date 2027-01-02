import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../models/bolao.dart';
import '../models/draw.dart';
import '../models/lottery_type.dart';
import '../models/saved_game.dart';
import '../models/settings.dart';
import 'platform_bridge.dart';

class StorageService {
  StorageService({String? overrideDirectoryPath})
    : _overrideDir = overrideDirectoryPath;

  static const String _gamesFile = 'saved_games.json';
  static const String _boloesFile = 'boloes.json';
  static const String _settingsFile = 'settings.json';

  final String? _overrideDir;
  String? _resolvedDir;

  Future<String?> _getDirPath() async {
    if (_overrideDir != null) return _overrideDir;
    _resolvedDir ??= await PlatformBridge.getFilesDir();
    return _resolvedDir;
  }

  Future<File?> _file(String name) async {
    final dirPath = await _getDirPath();
    if (dirPath == null) return null;
    final dir = Directory(dirPath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}/$name');
  }

  Future<void> _writeAtomically(File target, String content) async {
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsString(content, flush: true);
    await tmp.rename(target.path);
  }

  /// Copia um arquivo ilegível antes que um novo salvamento o sobrescreva.
  Future<void> _preserve(String name) async {
    try {
      final file = await _file(name);
      if (file == null || !await file.exists()) return;
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await file.copy('${file.path}.corrompido-$stamp');
    } catch (_) {}
  }

  /// Loads draws for a given lottery from bundled asset merged with local cache.
  Future<List<MegaDraw>> loadDraws(LotteryType lottery) async {
    final byConcurso = <int, MegaDraw>{};

    // 1. Load bundled baseline history
    try {
      final rawAsset = await rootBundle.loadString(lottery.bundledAssetPath);
      final list = jsonDecode(rawAsset) as List<dynamic>;
      for (final item in list) {
        final d = MegaDraw.fromCompactJson(item as Map<String, dynamic>);
        byConcurso[d.concurso] = d;
      }
    } catch (_) {
      // Ignore if asset missing in synthetic test environments.
    }

    // 2. Overlay locally synced cache
    try {
      final cacheFile = await _file(lottery.cacheFileName);
      if (cacheFile != null && await cacheFile.exists()) {
        final raw = await cacheFile.readAsString();
        final list = jsonDecode(raw) as List<dynamic>;
        for (final item in list) {
          final d = MegaDraw.fromCompactJson(item as Map<String, dynamic>);
          byConcurso[d.concurso] = d;
        }
      }
    } catch (_) {
      // Corrupted cache falls back cleanly to bundled asset.
    }

    final draws = byConcurso.values.toList()
      ..sort((a, b) => b.concurso.compareTo(a.concurso));
    return draws;
  }

  Future<void> saveDraws(LotteryType lottery, List<MegaDraw> draws) async {
    final file = await _file(lottery.cacheFileName);
    if (file == null) return;
    final encoded = jsonEncode(draws.map((d) => d.toCompactJson()).toList());
    await _writeAtomically(file, encoded);
  }

  Future<void> clearDrawsCache(LotteryType lottery) async {
    final file = await _file(lottery.cacheFileName);
    if (file != null && await file.exists()) {
      await file.delete();
    }
  }

  Future<List<SavedGame>> loadGames() async {
    try {
      final file = await _file(_gamesFile);
      if (file == null || !await file.exists()) return [];
      final raw = await file.readAsString();
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => SavedGame.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      await _preserve(_gamesFile);
      return [];
    }
  }

  Future<void> saveGames(List<SavedGame> games) async {
    final file = await _file(_gamesFile);
    if (file == null) return;
    final encoded = jsonEncode(games.map((g) => g.toJson()).toList());
    await _writeAtomically(file, encoded);
  }

  Future<List<Bolao>> loadBoloes() async {
    try {
      final file = await _file(_boloesFile);
      if (file == null || !await file.exists()) return [];
      final raw = await file.readAsString();
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => Bolao.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      await _preserve(_boloesFile);
      return [];
    }
  }

  Future<void> saveBoloes(List<Bolao> boloes) async {
    final file = await _file(_boloesFile);
    if (file == null) return;
    final encoded = jsonEncode(boloes.map((b) => b.toJson()).toList());
    await _writeAtomically(file, encoded);
  }

  Future<AppSettings> loadSettings() async {
    try {
      final file = await _file(_settingsFile);
      if (file == null || !await file.exists()) return const AppSettings();
      final raw = await file.readAsString();
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AppSettings.fromJson(map);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final file = await _file(_settingsFile);
    if (file == null) return;
    await _writeAtomically(file, jsonEncode(settings.toJson()));
  }
}
