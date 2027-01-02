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

class LineCheck {
  const LineCheck({
    required this.count,
    required this.repeated,
    required this.outOfRange,
    required this.marks,
  });

  /// Dezenas válidas e diferentes.
  final int count;
  final List<int> repeated;
  final List<int> outOfRange;

  /// Trechos da linha a pintar de vermelho.
  final List<({int start, int end})> marks;
}

class BulkGameParser {
  BulkGameParser._();

  static final RegExp _numbering = RegExp(
    r'^(?:(?:jogo|aposta|cart[aã]o|bilhete)\s*\d{1,3}(?:\s*[).]|\s+[-–—])\s*'
    r'|\d{1,3}\s*\)\s*'
    r'|\d{1,3}\.\s+(?=\d{1,2}(?![\d.])))',
    caseSensitive: false,
  );

  /// Separa o rótulo ("Jogo 1:", "2)") das dezenas de uma linha já sem espaços
  /// nas pontas. [start] é onde as dezenas começam.
  static ({String label, int start}) _locate(
    String trimmed,
    LotteryType lottery,
  ) {
    final numRegex = RegExp(r'\d{1,3}');
    var label = '';
    var start = 0;

    final colonIdx = trimmed.indexOf(':');
    if (colonIdx > 0 && colonIdx < trimmed.length - 1) {
      final rhs = trimmed.substring(colonIdx + 1);
      // Only treat prefix before ":" as a label if the RHS has numbers.
      if (numRegex.hasMatch(rhs)) {
        label = trimmed.substring(0, colonIdx).trim();
        start = trimmed.length - rhs.trimLeft().length;
      }
    }

    // "Jogo 2 - 04 12..." ou "2) 04 12...": o 2 é numeração, não dezena.
    // Só remove se ainda sobrar um jogo completo.
    final portion = trimmed.substring(start);
    final prefix = _numbering.firstMatch(portion);
    if (prefix != null) {
      final left = numRegex
          .allMatches(portion.substring(prefix.end))
          .map((m) => int.parse(m.group(0)!))
          .where((v) => v >= 1 && v <= lottery.poolSize)
          .toSet();
      if (left.length >= lottery.minPick) {
        if (label.isEmpty) {
          label = prefix.group(0)!.replaceAll(RegExp(r'[\s).\-–—]+$'), '');
          if (RegExp(r'^\d+$').hasMatch(label)) label = 'Jogo $label';
        }
        start += prefix.end;
      }
    }

    return (label: label, start: start);
  }

  /// Analisa uma linha enquanto é digitada: dezenas válidas, repetidas e fora
  /// do volante, com a posição de cada trecho a destacar. [cursor] evita acusar
  /// o primeiro dígito de uma dezena que ainda está sendo escrita.
  static LineCheck checkLine(String line, LotteryType lottery, {int? cursor}) {
    final trimmed = line.trim();
    final offset = line.length - line.trimLeft().length;
    final start = offset + _locate(trimmed, lottery).start;
    final matches = <({int value, int start, int end})>[
      for (final m in RegExp(r'\d{1,3}').allMatches(line))
        if (m.start >= start)
          (value: int.parse(m.group(0)!), start: m.start, end: m.end),
    ];

    final count = <int, int>{};
    for (final m in matches) {
      count[m.value] = (count[m.value] ?? 0) + 1;
    }
    bool invalid(int v) => v < 1 || v > lottery.poolSize;

    if (matches.isNotEmpty) {
      final last = matches.last;
      if (cursor == last.end &&
          last.end == line.length &&
          last.end - last.start == 1 &&
          (invalid(last.value) || count[last.value]! > 1)) {
        matches.removeLast();
        count[last.value] = count[last.value]! - 1;
      }
    }

    final valid = <int>{};
    final repeated = <int>{};
    final outOfRange = <int>{};
    final marks = <({int start, int end})>[];
    for (final m in matches) {
      if (invalid(m.value)) {
        outOfRange.add(m.value);
        marks.add((start: m.start, end: m.end));
      } else {
        valid.add(m.value);
        if (count[m.value]! > 1) {
          repeated.add(m.value);
          marks.add((start: m.start, end: m.end));
        }
      }
    }

    return LineCheck(
      count: valid.length,
      repeated: repeated.toList()..sort(),
      outOfRange: outOfRange.toList()..sort(),
      marks: marks,
    );
  }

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

      final located = _locate(trimmed, lottery);
      final label = located.label;
      final numbersPortion = trimmed.substring(located.start);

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
