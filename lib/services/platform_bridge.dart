import 'package:flutter/services.dart';

class PlatformBridge {
  PlatformBridge._();

  static const MethodChannel _channel = MethodChannel('br.com.megacheck/platform');

  /// Returns Android app private files directory (context.filesDir).
  static Future<String?> getFilesDir() async {
    try {
      final path = await _channel.invokeMethod<String>('getFilesDir');
      return (path != null && path.isNotEmpty) ? path : null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Opens the native Android share sheet; returns true if launched.
  static Future<bool> shareText(String text, {String? subject}) async {
    try {
      final ok = await _channel.invokeMethod<bool>('shareText', {
        'text': text,
        'subject': subject ?? 'MegaCheck',
      });
      return ok == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Abre o seletor do Android para salvar um arquivo.
  /// Retorna false se o usuário cancelar ou der erro.
  static Future<bool> saveFile(String content, String fileName) async {
    try {
      final ok = await _channel.invokeMethod<bool>('saveFile', {
        'content': content,
        'fileName': fileName,
      });
      return ok == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Abre o seletor do Android e lê o arquivo; null se cancelar.
  static Future<String?> openFile() async {
    try {
      return await _channel.invokeMethod<String>('openFile');
    } on MissingPluginException {
      return null;
    }
  }

  /// Requests Android 13+ notification runtime permission if needed.
  static Future<bool> requestNotificationPermission() async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'requestNotificationPermission',
      );
      return ok == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Posts a local notification immediately.
  /// When [isPrize] is true, uses the HIGH priority prize channel with celebration vibration/sound.
  static Future<bool> showNotification({
    required String title,
    required String body,
    int id = 1001,
    bool isPrize = false,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('showNotification', {
        'id': id,
        'title': title,
        'body': body,
        'isPrize': isPrize,
      });
      return ok == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Concursos já notificados pelo serviço em segundo plano.
  static Future<Set<int>> getBackgroundNotified(String lotteryId) async {
    try {
      final list = await _channel.invokeListMethod<int>(
        'getBackgroundNotified',
        {'lotteryId': lotteryId},
      );
      return (list ?? const <int>[]).toSet();
    } on MissingPluginException {
      return {};
    } on PlatformException {
      return {};
    }
  }

  /// Records that a draw concurso was already checked/notified by Flutter,
  /// avoiding duplicate alerts from the background Android JobService.
  static Future<void> markConcursoNotified({
    required String lotteryId,
    required int concurso,
  }) async {
    try {
      await _channel.invokeMethod<bool>('markConcursoNotified', {
        'lotteryId': lotteryId,
        'concurso': concurso,
      });
    } on MissingPluginException {
      // No-op outside Android runtime.
    } on PlatformException {
      // No-op on failure.
    }
  }

  /// Schedules or cancels the background draw-check JobService.
  static Future<bool> setBackgroundChecksEnabled(bool enabled) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'setBackgroundChecksEnabled',
        {'enabled': enabled},
      );
      return ok == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
