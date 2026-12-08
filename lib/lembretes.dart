import 'package:flutter/services.dart';

/// Lembretes que aparecem como notificação na hora marcada (feitos em Kotlin).
class Lembretes {
  static const _canal = MethodChannel('jarvis/lembretes');

  static Future<bool> agendar(String titulo, DateTime quando) async {
    try {
      return await _canal.invokeMethod<bool>(
              'agendar', {'titulo': titulo, 'quando': quando.millisecondsSinceEpoch}) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
