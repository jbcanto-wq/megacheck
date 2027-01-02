import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:megacheck/models/lottery_type.dart';
import 'package:megacheck/services/bulk_parser.dart';
import 'package:megacheck/widgets/games_field.dart';

TextEditingValue _value(String text) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: text.length),
);

void main() {
  const loto = LotteryType.lotofacil;

  test('acusa repetidas e conta só as diferentes', () {
    const line = '01 08 03 15 20 21 22 25 13 18 12 21 01 20 23';
    final check = BulkGameParser.checkLine(line, loto);
    expect(check.count, 12);
    expect(check.repeated, [1, 20, 21]);
    expect(check.marks.length, 6);
    expect(gamesProblem(line, loto), contains('repetida'));
  });

  test('rótulo não conta como dezena e 1º dígito não pisca vermelho', () {
    expect(BulkGameParser.checkLine('Jogo 1: 01 02', loto).count, 2);
    final typing = BulkGameParser.checkLine('02 - 2', loto, cursor: 6);
    expect(typing.repeated, isEmpty);
    expect(typing.marks, isEmpty);
  });

  test('separa as dezenas sozinho, sem mexer em texto colado', () {
    const formatter = DezenaSeparatorFormatter();
    final typed = formatter.formatEditUpdate(_value('01'), _value('010'));
    expect(typed.text, '01 - 0');
    expect(typed.selection.end, 6);
    expect(formatter.formatEditUpdate(_value('0'), _value('01')).text, '01');
    expect(formatter.formatEditUpdate(_value(''), _value('010203')).text, '010203');
  });
}
