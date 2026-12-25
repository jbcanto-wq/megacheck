import 'package:material_ui/material_ui.dart';

import 'lottery_type.dart';

class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.activeLottery = LotteryType.megasena,
    this.autoUpdateOnOpen = true,
    this.notificationsEnabled = true,
    this.singleBetPrice = 6.00,
    this.lotofacilBetPrice = 3.50,
    this.lastSyncAt,
    this.lastLotofacilSyncAt,
    this.lastSyncSource = '',
    this.showDrawOrder = false,
  });

  final ThemeMode themeMode;
  final LotteryType activeLottery;
  final bool autoUpdateOnOpen;
  final bool notificationsEnabled;
  final double singleBetPrice; // Mega-Sena
  final double lotofacilBetPrice; // Lotofácil
  final DateTime? lastSyncAt;
  final DateTime? lastLotofacilSyncAt;
  final String lastSyncSource;
  final bool showDrawOrder;

  double betPriceFor(LotteryType lottery) => switch (lottery) {
    LotteryType.megasena => singleBetPrice,
    LotteryType.lotofacil => lotofacilBetPrice,
  };

  DateTime? lastSyncFor(LotteryType lottery) => switch (lottery) {
    LotteryType.megasena => lastSyncAt,
    LotteryType.lotofacil => lastLotofacilSyncAt,
  };

  AppSettings copyWith({
    ThemeMode? themeMode,
    LotteryType? activeLottery,
    bool? autoUpdateOnOpen,
    bool? notificationsEnabled,
    double? singleBetPrice,
    double? lotofacilBetPrice,
    DateTime? lastSyncAt,
    DateTime? lastLotofacilSyncAt,
    String? lastSyncSource,
    bool? showDrawOrder,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      activeLottery: activeLottery ?? this.activeLottery,
      autoUpdateOnOpen: autoUpdateOnOpen ?? this.autoUpdateOnOpen,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      singleBetPrice: singleBetPrice ?? this.singleBetPrice,
      lotofacilBetPrice: lotofacilBetPrice ?? this.lotofacilBetPrice,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastLotofacilSyncAt: lastLotofacilSyncAt ?? this.lastLotofacilSyncAt,
      lastSyncSource: lastSyncSource ?? this.lastSyncSource,
      showDrawOrder: showDrawOrder ?? this.showDrawOrder,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'themeMode': themeMode.name,
      'activeLottery': activeLottery.id,
      'autoUpdateOnOpen': autoUpdateOnOpen,
      'notificationsEnabled': notificationsEnabled,
      'singleBetPrice': singleBetPrice,
      'lotofacilBetPrice': lotofacilBetPrice,
      'lastSyncAt': lastSyncAt?.toIso8601String(),
      'lastLotofacilSyncAt': lastLotofacilSyncAt?.toIso8601String(),
      'lastSyncSource': lastSyncSource,
      'showDrawOrder': showDrawOrder,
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
      singleBetPrice: (json['singleBetPrice'] as num?)?.toDouble() ?? 6.00,
      lotofacilBetPrice:
          (json['lotofacilBetPrice'] as num?)?.toDouble() ?? 3.50,
      lastSyncAt: DateTime.tryParse((json['lastSyncAt'] ?? '').toString()),
      lastLotofacilSyncAt: DateTime.tryParse(
        (json['lastLotofacilSyncAt'] ?? '').toString(),
      ),
      lastSyncSource: (json['lastSyncSource'] ?? '').toString(),
      showDrawOrder: json['showDrawOrder'] == true,
    );
  }
}
