import 'package:material_ui/material_ui.dart';

import 'lottery_type.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.activeLottery = LotteryType.megasena,
    this.autoUpdateOnOpen = true,
    this.notificationsEnabled = true,
    this.notifyOnlyOnPrize = false,
    this.notifyCheckBoloes = true,
    this.singleBetPrice = 6.00,
    this.lotofacilBetPrice = 3.50,
    this.lastSyncAt,
    this.lastLotofacilSyncAt,
    this.lastSyncSource = '',
    this.showDrawOrder = false,
    this.dismissedPrizeMega = 0,
    this.dismissedPrizeLoto = 0,
  });

  final ThemeMode themeMode;
  final LotteryType activeLottery;
  final bool autoUpdateOnOpen;
  final bool notificationsEnabled;

  /// If true, sends notifications ONLY when at least one saved game or bolão won a prize.
  final bool notifyOnlyOnPrize;

  /// If true, background and foreground checks also inspect Bolão games for prizes.
  final bool notifyCheckBoloes;

  final double singleBetPrice; // Mega-Sena
  final double lotofacilBetPrice; // Lotofácil
  final DateTime? lastSyncAt;
  final DateTime? lastLotofacilSyncAt;
  final String lastSyncSource;
  final bool showDrawOrder;

  /// Latest concurso whose in-app prize celebration banner was dismissed.
  final int dismissedPrizeMega;
  final int dismissedPrizeLoto;

  double betPriceFor(LotteryType lottery) => switch (lottery) {
    LotteryType.megasena => singleBetPrice,
    LotteryType.lotofacil => lotofacilBetPrice,
  };

  DateTime? lastSyncFor(LotteryType lottery) => switch (lottery) {
    LotteryType.megasena => lastSyncAt,
    LotteryType.lotofacil => lastLotofacilSyncAt,
  };

  int dismissedPrizeFor(LotteryType lottery) => switch (lottery) {
    LotteryType.megasena => dismissedPrizeMega,
    LotteryType.lotofacil => dismissedPrizeLoto,
  };

  AppSettings copyWith({
    ThemeMode? themeMode,
    LotteryType? activeLottery,
    bool? autoUpdateOnOpen,
    bool? notificationsEnabled,
    bool? notifyOnlyOnPrize,
    bool? notifyCheckBoloes,
    double? singleBetPrice,
    double? lotofacilBetPrice,
    DateTime? lastSyncAt,
    DateTime? lastLotofacilSyncAt,
    String? lastSyncSource,
    bool? showDrawOrder,
    int? dismissedPrizeMega,
    int? dismissedPrizeLoto,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      activeLottery: activeLottery ?? this.activeLottery,
      autoUpdateOnOpen: autoUpdateOnOpen ?? this.autoUpdateOnOpen,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notifyOnlyOnPrize: notifyOnlyOnPrize ?? this.notifyOnlyOnPrize,
      notifyCheckBoloes: notifyCheckBoloes ?? this.notifyCheckBoloes,
      singleBetPrice: singleBetPrice ?? this.singleBetPrice,
      lotofacilBetPrice: lotofacilBetPrice ?? this.lotofacilBetPrice,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastLotofacilSyncAt: lastLotofacilSyncAt ?? this.lastLotofacilSyncAt,
      lastSyncSource: lastSyncSource ?? this.lastSyncSource,
      showDrawOrder: showDrawOrder ?? this.showDrawOrder,
      dismissedPrizeMega: dismissedPrizeMega ?? this.dismissedPrizeMega,
      dismissedPrizeLoto: dismissedPrizeLoto ?? this.dismissedPrizeLoto,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': themeMode.name,
      'activeLottery': activeLottery.id,
      'autoUpdateOnOpen': autoUpdateOnOpen,
      'notificationsEnabled': notificationsEnabled,
      'notifyOnlyOnPrize': notifyOnlyOnPrize,
      'notifyCheckBoloes': notifyCheckBoloes,
      'singleBetPrice': singleBetPrice,
      'lotofacilBetPrice': lotofacilBetPrice,
      'lastSyncAt': lastSyncAt?.toIso8601String(),
      'lastLotofacilSyncAt': lastLotofacilSyncAt?.toIso8601String(),
      'lastSyncSource': lastSyncSource,
      'showDrawOrder': showDrawOrder,
      'dismissedPrizeMega': dismissedPrizeMega,
      'dismissedPrizeLoto': dismissedPrizeLoto,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final modeName = (json['themeMode'] ?? 'system').toString();
    final mode = ThemeMode.values.firstWhere(
      (e) => e.name == modeName,
      orElse: () => ThemeMode.system,
    );
    return AppSettings(
      themeMode: mode,
      activeLottery: LotteryType.fromId(json['activeLottery']?.toString()),
      autoUpdateOnOpen: json['autoUpdateOnOpen'] != false,
      notificationsEnabled: json['notificationsEnabled'] != false,
      notifyOnlyOnPrize: json['notifyOnlyOnPrize'] == true,
      notifyCheckBoloes: json['notifyCheckBoloes'] != false,
      singleBetPrice: (json['singleBetPrice'] as num?)?.toDouble() ?? 6.00,
      lotofacilBetPrice:
          (json['lotofacilBetPrice'] as num?)?.toDouble() ?? 3.50,
      lastSyncAt: DateTime.tryParse((json['lastSyncAt'] ?? '').toString()),
      lastLotofacilSyncAt: DateTime.tryParse(
        (json['lastLotofacilSyncAt'] ?? '').toString(),
      ),
      lastSyncSource: (json['lastSyncSource'] ?? '').toString(),
      showDrawOrder: json['showDrawOrder'] == true,
      dismissedPrizeMega: (json['dismissedPrizeMega'] as num?)?.toInt() ?? 0,
      dismissedPrizeLoto: (json['dismissedPrizeLoto'] as num?)?.toInt() ?? 0,
    );
  }
}
