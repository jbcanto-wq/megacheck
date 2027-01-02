import 'package:flutter_test/flutter_test.dart';
import 'package:megacheck/models/bolao.dart';
import 'package:megacheck/models/draw.dart';
import 'package:megacheck/models/lottery_type.dart';
import 'package:megacheck/models/saved_game.dart';
import 'package:megacheck/services/analytics_service.dart';
import 'package:megacheck/services/bulk_parser.dart';
import 'package:megacheck/services/formatters.dart';
import 'package:megacheck/services/prize_checker.dart';

void main() {
  final sampleMegaDraws = [
    MegaDraw(
      concurso: 100,
      date: '15/12/2026',
      numbers: [10, 20, 30, 40, 50, 60],
      accumulated: false,
      prizes: const [
        PrizeTier(tier: 1, winners: 1, prizeValue: 15000000),
        PrizeTier(tier: 2, winners: 20, prizeValue: 45000),
        PrizeTier(tier: 3, winners: 1500, prizeValue: 850),
      ],
    ),
    MegaDraw(
      concurso: 99,
      date: '12/12/2026',
      numbers: [5, 10, 15, 20, 25, 30],
      accumulated: true,
      prizes: const [
        PrizeTier(tier: 1, winners: 0, prizeValue: 0),
        PrizeTier(tier: 2, winners: 30, prizeValue: 32000),
        PrizeTier(tier: 3, winners: 2000, prizeValue: 700),
      ],
    ),
    MegaDraw(
      concurso: 98,
      date: '09/12/2018',
      numbers: [1, 2, 3, 4, 5, 6],
      accumulated: false,
      prizes: const [
        PrizeTier(tier: 1, winners: 2, prizeValue: 5000000),
        PrizeTier(tier: 2, winners: 50, prizeValue: 25000),
        PrizeTier(tier: 3, winners: 3000, prizeValue: 600),
      ],
    ),
  ];

  final sampleLotofacilDraws = [
    MegaDraw(
      concurso: 3861,
      date: '22/12/2026',
      numbers: [2, 3, 4, 5, 8, 9, 10, 11, 12, 15, 16, 17, 18, 19, 20],
      accumulated: true,
      prizes: const [
        PrizeTier(tier: 1, winners: 0, prizeValue: 0),
        PrizeTier(tier: 2, winners: 301, prizeValue: 1658.19),
        PrizeTier(tier: 3, winners: 8475, prizeValue: 35.0),
        PrizeTier(tier: 4, winners: 90418, prizeValue: 14.0),
        PrizeTier(tier: 5, winners: 473032, prizeValue: 7.0),
      ],
    ),
  ];

  test('detects exact 6-number Sena match and future draw hits', () {
    final game = SavedGame(
      id: 'g1',
      name: 'Teste Sena',
      numbers: [1, 2, 3, 4, 5, 6],
      createdAt: DateTime(2026, 12, 10),
      registeredAfterConcurso: 99,
    );

    final res = AnalyticsService.checkSavedGame(game, sampleMegaDraws);
    expect(res.hasAlreadyWonSena, isTrue);
    expect(res.senaCount, 1);
    expect(res.exactSenaMatches.first.draw.concurso, 98);
    expect(res.futureMatches.length, 1);
    expect(res.futureMatches.first.draw.concurso, 100);
    expect(res.futureMatches.first.hitCount, 0);
  });

  test('detects Sena inside a 7-number multiple bet', () {
    final res = AnalyticsService.checkNumbers(
      [5, 10, 15, 20, 25, 30, 59],
      sampleMegaDraws,
    );
    expect(res.hasAlreadyWonSena, isTrue);
    expect(res.exactSenaMatches.first.draw.concurso, 99);
    expect(res.ternoCount, 1);
  });

  test('computes period filters, pairs, and decade bands', () {
    final only2020 = StatsPeriod.d2020.filter(sampleMegaDraws);
    expect(only2020.length, 2);

    final stats = AnalyticsService.computeStats(sampleMegaDraws);
    expect(stats.topPairs, isNotEmpty);
    expect(stats.topPairs.first.count, 2); // 10, 20, 30 appear twice
    expect(stats.bandCounts['01–10'], 9);
  });

  test('Lotofácil checking, odds table, and generator work accurately', () {
    final check = AnalyticsService.checkNumbers(
      [2, 3, 4, 5, 8, 9, 10, 11, 12, 15, 16, 17, 18, 19, 20],
      sampleLotofacilDraws,
      lottery: LotteryType.lotofacil,
    );
    expect(check.hasAlreadyWonSena, isTrue);
    expect(check.countFor(15), 1);

    final odds = AnalyticsService.buildOddsTable(
      3.50,
      lottery: LotteryType.lotofacil,
    );
    expect(odds.length, 6); // 15..20
    final f15 = odds.firstWhere((r) => r.count == 15);
    expect(f15.price, 3.50);
    expect(f15.oddsByHits[15]!.round(), 3268760);
    expect(f15.oddsByHits[14]!.round(), 21792);

    final f16 = odds.firstWhere((r) => r.count == 16);
    expect(f16.equivalentSimpleBets, 16);
    expect(f16.price, 56.00);

    final stats = AnalyticsService.computeStats(
      sampleLotofacilDraws,
      lottery: LotteryType.lotofacil,
    );
    final generated = AnalyticsService.generateUnseenGames(
      count: 2,
      numbersPerGame: 15,
      mode: GeneratorMode.balanced,
      draws: sampleLotofacilDraws,
      stats: stats,
      fixedNumbers: const [1, 25],
    );
    expect(generated.length, 2);
    for (final g in generated) {
      expect(g.length, 15);
      expect(g.contains(1), isTrue);
      expect(g.contains(25), isTrue);
      expect(
        AnalyticsService.findFirstSenaMatch(
          g,
          sampleLotofacilDraws,
          lottery: LotteryType.lotofacil,
        ),
        isNull,
      );
    }
  });

  test('BulkGameParser extracts Mega-Sena and Lotofácil games from text', () {
    final megaRes = BulkGameParser.parse(
      '''
      Jogo A: 04 12 23 35 48 59
      01-08-19-27-33-52
      texto inválido sem dezenas
      05, 11, 22, 34, 45, 60
      ''',
      LotteryType.megasena,
    );
    expect(megaRes.games.length, 3);
    expect(megaRes.games.first.name, 'Jogo A');
    expect(megaRes.games.first.numbers, [4, 12, 23, 35, 48, 59]);
    expect(megaRes.ignoredLines.length, 1);

    final lotoRes = BulkGameParser.parse(
      'Bolão LF: 01 02 03 05 07 08 10 12 13 15 17 19 20 22 25',
      LotteryType.lotofacil,
    );
    expect(lotoRes.games.length, 1);
    expect(lotoRes.games.first.numbers.length, 15);
  });

  test('Bolao computes quota pricing, collected/pending, and prize split', () {
    final b = Bolao(
      id: 'b1',
      name: 'Bolão da Firma',
      lottery: LotteryType.megasena,
      games: const [
        [1, 2, 3, 4, 5, 6],
        [7, 8, 9, 10, 11, 12, 13], // 7 bets
      ],
      participants: const [
        BolaoParticipant(id: 'p1', name: 'Ana', quotas: 2, paid: true),
        BolaoParticipant(id: 'p2', name: 'Bruno', quotas: 1, paid: false),
        BolaoParticipant(id: 'p3', name: 'Carla', quotas: 1, paid: true),
      ],
      createdAt: DateTime(2026, 12, 20),
    );

    // 1 + 7 = 8 simple bets * R$ 6,00 = R$ 48,00
    expect(b.totalSimpleBets(), 8);
    expect(b.totalCost(6.00), 48.00);
    expect(b.totalQuotas, 4);
    expect(b.costPerQuota(6.00), 12.00);
    expect(b.collectedAmount(6.00), 36.00); // 3 paid quotas
    expect(b.pendingAmount(6.00), 12.00); // 1 pending quota
    expect(b.prizeShareFor(b.participants.first, 1000.00), 500.00);
    expect(b.prizeShareFor(b.participants[1], 1000.00), 250.00);
  });

  test('exact combinatorics and BRL formatters match official math', () {
    final rows = AnalyticsService.buildOddsTable(6.00);
    expect(rows.firstWhere((r) => r.count == 6).senaOdds.round(), 50063860);
    expect(rows.firstWhere((r) => r.count == 20).price, 232560.00);
    expect(formatCurrency(15317036.35), 'R\$ 15.317.036,35');
    expect(formatCompactCurrency(1000000000), 'R\$ 1,00 bi');
  });

  test('PrizeChecker calculates exact multi-bet payouts and bolão alerts', () {
    // Mega-Sena draw 100: [10, 20, 30, 40, 50, 60]
    // Multiple bet of 7 numbers hitting 5 -> 2 Quinas + 5 Quadras
    final sevenBet = SavedGame(
      id: 'm7',
      name: 'Múltipla 7',
      numbers: [10, 20, 30, 40, 50, 1, 2],
      createdAt: DateTime(2026, 12, 1),
      registeredAfterConcurso: 99,
    );
    final bolao = Bolao(
      id: 'bp',
      name: 'Família',
      lottery: LotteryType.megasena,
      games: const [
        [10, 20, 30, 40, 1, 2], // Quadra -> R$ 850
      ],
      participants: const [
        BolaoParticipant(id: 'p1', name: 'Ana', quotas: 2, paid: true),
        BolaoParticipant(id: 'p2', name: 'João', quotas: 2, paid: true),
      ],
      createdAt: DateTime(2026, 12, 1),
    );
    final nonWinner = SavedGame(
      id: 'nw',
      name: 'Sem prêmio',
      numbers: [10, 20, 30, 1, 2, 3], // 3 hits (terno != prize)
      createdAt: DateTime(2026, 12, 1),
      registeredAfterConcurso: 99,
    );

    final winners = PrizeChecker.findWinnersForDraw(
      draw: sampleMegaDraws.first,
      lottery: LotteryType.megasena,
      games: [sevenBet, nonWinner],
      boloes: [bolao],
    );

    expect(winners.length, 2); // nonWinner excluded!
    // 2 * 45000 + 5 * 850 = 94250
    expect(winners.first.name, 'Múltipla 7');
    expect(winners.first.totalPrize, 94250.0);
    expect(winners.last.isBolao, isTrue);
    expect(winners.last.totalPrize, 850.0);
    expect(winners.last.prizePerQuota, 212.5);

    final msg = PrizeChecker.formatPrizeNotification(
      lottery: LotteryType.megasena,
      concurso: 100,
      winners: winners,
    );
    expect(msg.title, contains('Você ganhou na Mega-Sena!'));
    expect(msg.body, contains('Múltipla 7'));
    expect(msg.body, contains('Bolão Família'));
    expect(msg.body, contains('cota'));
  });

  test('alerta respeita concurso alvo e acompanhar futuros', () {
    SavedGame game({int? target, bool track = true, int after = 99}) =>
        SavedGame(
          id: 'g',
          name: 'g',
          numbers: [10, 20, 30, 40, 50, 60],
          createdAt: DateTime(2026, 12, 1),
          registeredAfterConcurso: after,
          targetConcurso: target,
          trackAllFuture: track,
        );

    expect(game().participatesIn(100), isTrue);
    expect(game(after: 100).participatesIn(100), isFalse);
    expect(game(track: false).participatesIn(100), isFalse);
    expect(game(track: false, target: 100).participatesIn(100), isTrue);
    expect(game(track: false, target: 101).participatesIn(100), isFalse);
  });

  test('numeração da linha não vira dezena', () {
    final res = BulkGameParser.parse(
      'Jogo 2 - 04 12 23 35 48 59\n'
      '3) 04 12 23 35 48 59\n'
      '1. 04 12 23 35 48 59\n'
      '04. 12. 23. 35. 48. 59',
      LotteryType.megasena,
    );
    expect(res.games.length, 4);
    for (final g in res.games) {
      expect(g.numbers, [4, 12, 23, 35, 48, 59]);
    }
  });
}
