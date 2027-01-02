import '../models/lottery_type.dart';

class ParsedGameCandidate {
  const ParsedGameCandidate({
    required this.name,
    required this.numbers,
    required this.rawLine,
  });

  final String name;
  final List<int> numbers;
  final String rawLine;
}

class BulkParseResult {
  const BulkParseResult({
    required this.games,
    required this.ignoredLines,
  });

  final List<ParsedGameCandidate> games;
  final List<String> ignoredLines;
}

class BulkGameParser {
  BulkGameParser._();

  static final RegExp _numbering = RegExp(
    r'^(?:(?:jogo|aposta|cart[aã]o|bilhete)\s*\d{1,3}(?:\s*[).]|\s+[-–—])\s*'
    r'|\d{1,3}\s*\)\s*'
    r'|\d{1,3}\.\s+(?=\d{1,2}(?![\d.])))',
    caseSensitive: false,
  );

  /// Parses multi-line text pasted from WhatsApp, notes, or email.
  /// Examples:
  ///   04 12 23 35 48 59
  ///   Jogo 1: 01-08-19-27-33-52
  ///   Bolão: 05, 11, 22, 34, 45, 60
  static BulkParseResult parse(String input, LotteryType lottery) {
    final lines = input.split(RegExp(r'\r?\n'));
    final games = <ParsedGameCandidate>[];
    final ignored = <String>[];

    final numRegex = RegExp(r'\d{1,3}');

    for (final raw in lines) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;

      String label = '';
      String numbersPortion = trimmed;

      final colonIdx = trimmed.indexOf(':');
      if (colonIdx > 0 && colonIdx < trimmed.length - 1) {
        final possibleLabel = trimmed.substring(0, colonIdx).trim();
        final afterColon = trimmed.substring(colonIdx + 1).trim();
        // Only treat prefix before ":" as a label if the RHS has numbers.
        if (numRegex.hasMatch(afterColon)) {
          label = possibleLabel;
          numbersPortion = afterColon;
        }
      }

      // "Jogo 2 - 04 12..." ou "2) 04 12...": o 2 é numeração, não dezena.
      // Só remove se ainda sobrar um jogo completo.
      final prefix = _numbering.firstMatch(numbersPortion);
      if (prefix != null) {
        final rest = numbersPortion.substring(prefix.end);
        final left = numRegex
            .allMatches(rest)
            .map((m) => int.parse(m.group(0)!))
            .where((v) => v >= 1 && v <= lottery.poolSize)
            .toSet();
        if (left.length >= lottery.minPick) {
          if (label.isEmpty) {
            label = prefix.group(0)!.replaceAll(RegExp(r'[\s).\-–—]+$'), '');
            if (RegExp(r'^\d+$').hasMatch(label)) label = 'Jogo $label';
          }
          numbersPortion = rest;
        }
      }

      final extracted = <int>[];
      final seen = <int>{};
      for (final match in numRegex.allMatches(numbersPortion)) {
        final value = int.tryParse(match.group(0)!);
        if (value == null) continue;
        if (value >= 1 && value <= lottery.poolSize && seen.add(value)) {
          extracted.add(value);
        }
      }

      if (extracted.length >= lottery.minPick &&
          extracted.length <= lottery.maxPick) {
        extracted.sort();
        games.add(
          ParsedGameCandidate(
            name: label.isNotEmpty ? label : 'Jogo ${games.length + 1}',
            numbers: extracted,
            rawLine: trimmed,
          ),
        );
      } else {
        ignored.add(trimmed);
      }
    }

    return BulkParseResult(games: games, ignoredLines: ignored);
  }
}
