import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/lottery_type.dart';
import '../services/bulk_parser.dart';
import '../services/formatters.dart';
import '../theme/app_theme.dart';

/// Põe " - " sozinho quando se digita um terceiro dígito colado a uma dezena.
/// Espaço, vírgula ou traço digitados à mão continuam valendo, e texto colado
/// não é alterado.
class DezenaSeparatorFormatter extends TextInputFormatter {
  const DezenaSeparatorFormatter();

  static final RegExp _digit = RegExp(r'\d');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    final cursor = newValue.selection.end;
    if (text.length != oldValue.text.length + 1 || cursor < 3) return newValue;

    final at = cursor - 1;
    bool isDigit(int i) => i >= 0 && _digit.hasMatch(text[i]);
    if (text.substring(0, at) + text.substring(cursor) != oldValue.text ||
        !isDigit(at) ||
        !isDigit(at - 1) ||
        !isDigit(at - 2) ||
        isDigit(at - 3)) {
      return newValue;
    }

    return TextEditingValue(
      text: '${text.substring(0, at)} - ${text.substring(at)}',
      selection: TextSelection.collapsed(offset: cursor + 3),
    );
  }
}

/// Pinta de vermelho as dezenas repetidas ou fora do volante.
class GamesTextController extends TextEditingController {
  GamesTextController(this.lottery);

  final LotteryType lottery;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    const red = TextStyle(
      color: MegaColors.danger,
      fontWeight: FontWeight.w900,
    );
    final spans = <TextSpan>[];
    var done = 0;
    var lineStart = 0;
    for (final line in text.split('\n')) {
      final check = BulkGameParser.checkLine(
        line,
        lottery,
        cursor: selection.end - lineStart,
      );
      for (final mark in check.marks) {
        final from = lineStart + mark.start;
        final to = lineStart + mark.end;
        spans
          ..add(TextSpan(text: text.substring(done, from)))
          ..add(TextSpan(text: text.substring(from, to), style: red));
        done = to;
      }
      lineStart += line.length + 1;
    }
    spans.add(TextSpan(text: text.substring(done)));
    return TextSpan(style: style, children: spans);
  }
}

/// Primeiro problema que impede salvar os jogos digitados, ou null.
String? gamesProblem(String text, LotteryType lottery) {
  var game = 0;
  for (final line in text.split('\n')) {
    if (line.trim().isEmpty) continue;
    game++;
    final check = BulkGameParser.checkLine(line, lottery);
    if (check.repeated.isNotEmpty) {
      return 'Jogo $game: dezena repetida (${check.repeated.map(pad2).join(', ')}).';
    }
    if (check.outOfRange.isNotEmpty) {
      return 'Jogo $game: dezena fora de 01 a ${lottery.poolSize} (${check.outOfRange.map(pad2).join(', ')}).';
    }
    if (check.count < lottery.minPick || check.count > lottery.maxPick) {
      return 'Jogo $game: tem ${check.count} dezenas, precisa de ${lottery.minPick} a ${lottery.maxPick}.';
    }
  }
  return null;
}

/// Contagem de dezenas de cada jogo, logo abaixo do campo.
class GamesCounter extends StatelessWidget {
  const GamesCounter({
    super.key,
    required this.controller,
    required this.lottery,
  });

  final TextEditingController controller;
  final LotteryType lottery;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final rows = <Widget>[];
        var lineStart = 0;
        for (final line in value.text.split('\n')) {
          final cursor = value.selection.end - lineStart;
          lineStart += line.length + 1;
          if (line.trim().isEmpty) continue;

          final check = BulkGameParser.checkLine(line, lottery, cursor: cursor);
          final problems = [
            if (check.repeated.isNotEmpty)
              'repetido: ${check.repeated.map(pad2).join(', ')}',
            if (check.outOfRange.isNotEmpty)
              'não existe: ${check.outOfRange.map(pad2).join(', ')}',
            if (check.count > lottery.maxPick) 'máximo ${lottery.maxPick}',
          ];
          final total = check.count < lottery.minPick
              ? '${check.count} de ${lottery.minPick} dezenas'
              : '${check.count} dezenas';
          rows.add(
            Text(
              ['Jogo ${rows.length + 1}: $total', ...problems].join(' • '),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: problems.isNotEmpty
                    ? MegaColors.danger
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rows,
          ),
        );
      },
    );
  }
}
