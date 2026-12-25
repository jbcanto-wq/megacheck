import 'dart:convert';
import 'dart:io';

import '../models/draw.dart';
import '../models/lottery_type.dart';

class SyncResult {
  const SyncResult({
    required this.lottery,
    required this.draws,
    required this.newDrawsCount,
    required this.latestConcurso,
    required this.source,
    required this.replacedFull,
  });

  final LotteryType lottery;
  final List<MegaDraw> draws;
  final int newDrawsCount;
  final int latestConcurso;
  final String source;
  final bool replacedFull;
}

class MegaApiException implements Exception {
  MegaApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Fetches Mega-Sena & Lotofácil results automatically from two public sources:
/// 1) loteriascaixa-api.herokuapp.com
/// 2) servicebus2.caixa.gov.br (official Caixa API fallback)
class MegaApiService {
  MegaApiService({this.timeout = const Duration(seconds: 12)});

  final Duration timeout;

  String _mirrorBase(LotteryType lottery) =>
      'https://loteriascaixa-api.herokuapp.com/api/${lottery.apiSlug}';

  String _caixaBase(LotteryType lottery) =>
      'https://servicebus2.caixa.gov.br/portaldeloterias/api/${lottery.apiSlug}';

  Future<dynamic> _getJson(String url) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.getUrl(Uri.parse(url)).timeout(timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'MegaCheck-Android/2.0',
      );
      final response = await request.close().timeout(timeout);
      if (response.statusCode != 200) {
        throw MegaApiException('Servidor retornou código ${response.statusCode}.');
      }
      final body = await response.transform(utf8.decoder).join().timeout(timeout);
      if (body.trim().isEmpty || body.trimLeft().startsWith('<')) {
        throw MegaApiException('Resposta inválida do servidor.');
      }
      return jsonDecode(body);
    } on SocketException {
      throw MegaApiException('Sem conexão com a internet.');
    } on HandshakeException {
      throw MegaApiException('Falha de segurança na conexão (TLS).');
    } on FormatException {
      throw MegaApiException('Não foi possível ler os dados recebidos.');
    } finally {
      client.close(force: true);
    }
  }

  Future<SyncResult> syncDraws({
    required LotteryType lottery,
    required List<MegaDraw> currentDraws,
    bool forceFull = false,
  }) async {
    final byConcurso = <int, MegaDraw>{
      for (final d in currentDraws) d.concurso: d,
    };
    final currentMax = byConcurso.isEmpty
        ? 0
        : byConcurso.keys.reduce((a, b) => a > b ? a : b);

    final mirrorBase = _mirrorBase(lottery);
    final caixaBase = _caixaBase(lottery);

    if (forceFull || currentMax == 0) {
      return _fetchFullMirror(lottery, mirrorBase, byConcurso, currentMax);
    }

    MegaDraw? latest;
    String source = '';
    var useCaixa = false;
    final errors = <String>[];

    try {
      final json = await _getJson('$mirrorBase/latest') as Map<String, dynamic>;
      latest = MegaDraw.fromLoteriasApiJson(json);
      source = 'API Pública Loterias';
    } catch (e) {
      errors.add(e.toString());
      try {
        final json = await _getJson('$caixaBase/') as Map<String, dynamic>;
        latest = MegaDraw.fromCaixaApiJson(json);
        source = 'API Oficial Caixa';
        useCaixa = true;
      } catch (e2) {
        errors.add(e2.toString());
      }
    }

    if (latest == null) {
      throw MegaApiException(
        errors.firstOrNull ?? 'Não foi possível conectar aos resultados agora.',
      );
    }

    final gap = latest.concurso - currentMax;
    var addedCount = 0;

    if (gap > 25 && !useCaixa) {
      try {
        return await _fetchFullMirror(
          lottery,
          mirrorBase,
          byConcurso,
          currentMax,
        );
      } catch (_) {
        // Fall back to incremental fetch below.
      }
    }

    if (gap <= 0) {
      byConcurso[latest.concurso] = latest;
      final sorted = byConcurso.values.toList()
        ..sort((a, b) => b.concurso.compareTo(a.concurso));
      return SyncResult(
        lottery: lottery,
        draws: sorted,
        newDrawsCount: 0,
        latestConcurso: sorted.first.concurso,
        source: source,
        replacedFull: false,
      );
    }

    if (!byConcurso.containsKey(latest.concurso)) {
      addedCount++;
    }
    byConcurso[latest.concurso] = latest;

    for (var c = currentMax + 1; c < latest.concurso; c++) {
      try {
        final draw = useCaixa
            ? MegaDraw.fromCaixaApiJson(
                await _getJson('$caixaBase/$c') as Map<String, dynamic>,
              )
            : MegaDraw.fromLoteriasApiJson(
                await _getJson('$mirrorBase/$c') as Map<String, dynamic>,
              );
        if (!byConcurso.containsKey(draw.concurso)) {
          addedCount++;
        }
        byConcurso[draw.concurso] = draw;
      } catch (_) {
        try {
          final draw = useCaixa
              ? MegaDraw.fromLoteriasApiJson(
                  await _getJson('$mirrorBase/$c') as Map<String, dynamic>,
                )
              : MegaDraw.fromCaixaApiJson(
                  await _getJson('$caixaBase/$c') as Map<String, dynamic>,
                );
          if (!byConcurso.containsKey(draw.concurso)) {
            addedCount++;
          }
          byConcurso[draw.concurso] = draw;
        } catch (_) {
          // Skip temporarily; next sync will retry.
        }
      }
    }

    final sorted = byConcurso.values.toList()
      ..sort((a, b) => b.concurso.compareTo(a.concurso));
    return SyncResult(
      lottery: lottery,
      draws: sorted,
      newDrawsCount: addedCount,
      latestConcurso: sorted.first.concurso,
      source: source,
      replacedFull: false,
    );
  }

  Future<SyncResult> _fetchFullMirror(
    LotteryType lottery,
    String mirrorBase,
    Map<int, MegaDraw> existing,
    int currentMax,
  ) async {
    final jsonList = await _getJson(mirrorBase) as List<dynamic>;
    var added = 0;
    for (final item in jsonList) {
      final d = MegaDraw.fromLoteriasApiJson(item as Map<String, dynamic>);
      if (!existing.containsKey(d.concurso) && d.concurso > currentMax) {
        added++;
      }
      existing[d.concurso] = d;
    }
    final sorted = existing.values.toList()
      ..sort((a, b) => b.concurso.compareTo(a.concurso));
    return SyncResult(
      lottery: lottery,
      draws: sorted,
      newDrawsCount: added,
      latestConcurso: sorted.isEmpty ? 0 : sorted.first.concurso,
      source: 'API Pública Loterias (completo)',
      replacedFull: true,
    );
  }
}
