import 'package:flutter_test/flutter_test.dart';
import 'package:megacheck/main.dart';
import 'package:megacheck/models/bolao.dart';
import 'package:megacheck/models/draw.dart';
import 'package:megacheck/models/lottery_type.dart';
import 'package:megacheck/models/saved_game.dart';
import 'package:megacheck/models/settings.dart';
import 'package:megacheck/services/storage_service.dart';
import 'package:megacheck/state/app_controller.dart';

class _FakeStorageService extends StorageService {
  @override
  Future<List<MegaDraw>> loadDraws(LotteryType lottery) async {
    if (lottery == LotteryType.lotofacil) {
      return [
        MegaDraw(
          concurso: 3861,
          date: '22/12/2026',
          numbers: [2, 3, 4, 5, 8, 9, 10, 11, 12, 15, 16, 17, 18, 19, 20],
          accumulated: true,
          prizes: const [
            PrizeTier(tier: 1, winners: 0, prizeValue: 0),
            PrizeTier(tier: 2, winners: 301, prizeValue: 1658.19),
            PrizeTier(tier: 3, winners: 8475, prizeValue: 35.0),
          ],
          nextConcurso: 3862,
          nextDate: '23/12/2026',
          nextEstimatedPrize: 5000000,
        ),
      ];
    }
    return [
      MegaDraw(
        concurso: 3099,
        date: '15/12/2026',
        numbers: [28, 30, 33, 43, 51, 57],
        accumulated: false,
        prizes: const [
          PrizeTier(tier: 1, winners: 1, prizeValue: 15317036.35),
        ],
        nextConcurso: 3100,
        nextDate: '01/01/2027',
        nextEstimatedPrize: 1000000000,
      ),
    ];
  }

  @override
  Future<List<SavedGame>> loadGames() async => [];

  @override
  Future<List<Bolao>> loadBoloes() async => [];

  @override
  Future<AppSettings> loadSettings() async => const AppSettings(
    autoUpdateOnOpen: false,
    notificationsEnabled: false,
  );

  @override
  Future<void> saveGames(List<SavedGame> games) async {}

  @override
  Future<void> saveBoloes(List<Bolao> boloes) async {}

  @override
  Future<void> saveSettings(AppSettings settings) async {}
}

void main() {
  test('importar o mesmo backup duas vezes não duplica', () async {
    final controller = AppController(storage: _FakeStorageService());
    const raw = '{"games":[{"id":"a","numbers":[1,2,3,4,5,6]}],'
        '"boloes":[{"id":"b","games":[[1,2,3,4,5,6]]}]}';

    final first = await controller.importBackupJson(raw);
    final second = await controller.importBackupJson(raw);

    expect((first.gamesAdded, first.boloesAdded), (1, 1));
    expect((second.gamesAdded, second.boloesAdded), (0, 0));
  });

  test('backup ignora jogos inválidos de bolão', () async {
    final controller = AppController(storage: _FakeStorageService());
    const raw = '{"boloes":[{"id":"x","games":[[1,2,3,4,5,99]]},'
        '{"id":"y","games":[[1,1,2,3,4,5],[1,2,3,4,5,6]]}]}';

    final res = await controller.importBackupJson(raw);

    expect(res.boloesAdded, 1);
    expect(controller.allBoloes.single.games.length, 1);
  });

  testWidgets('MegaCheck v2.0 switches smoothly between Mega-Sena and Lotofácil', (
    WidgetTester tester,
  ) async {
    final controller = AppController(storage: _FakeStorageService());
    await tester.pumpWidget(MegaCheckApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Mega-Sena'), findsOneWidget);
    expect(find.text('Lotofácil'), findsOneWidget);
    expect(find.text('Concurso 3099'), findsOneWidget);
    expect(find.text('Bolões'), findsOneWidget);

    await tester.tap(find.text('Lotofácil'));
    await tester.pumpAndSettle();

    expect(find.text('Concurso 3861'), findsOneWidget);
  });
}
