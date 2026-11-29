import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

/// Lê e cria compromissos na agenda do celular (precisa da permissão de agenda).
class Agenda {
  static const _canal = MethodChannel('jarvis/agenda');

  static Future<bool> permitida() async {
    final s = await Permission.calendar.status;
    if (s.isGranted) return true;
    return (await Permission.calendar.request()).isGranted;
  }

  static Future<bool> criar(String titulo, DateTime inicio) async {
    try {
      final fim = inicio.add(const Duration(hours: 1));
      return await _canal.invokeMethod<bool>('criar', {
            'titulo': titulo,
            'inicio': inicio.millisecondsSinceEpoch,
            'fim': fim.millisecondsSinceEpoch,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> listar(DateTime ini, DateTime fim) async {
    final r = await _canal.invokeMethod<List<dynamic>>('listar', {
          'inicio': ini.millisecondsSinceEpoch,
          'fim': fim.millisecondsSinceEpoch,
        }) ??
        [];
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static String hora(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final m = d.minute == 0 ? '' : ' e ${d.minute}';
    return '${d.hour}$m';
  }

  /// Texto falado com os compromissos de um período.
  static String falarLista(List<Map<String, dynamic>> l, String quando, String tratamento) {
    if (l.isEmpty) return 'Nenhum compromisso $quando, $tratamento.';
    final itens = l.take(6).map((e) {
      final t = '${e['titulo']}';
      return e['diaInteiro'] == true ? '$t, o dia todo' : '$t às ${hora((e['inicio'] as num).toInt())}';
    }).toList();
    final n = l.length;
    final cab = n == 1 ? 'Um compromisso $quando' : '$n compromissos $quando';
    return '$cab: ${itens.join('; ')}.';
  }
}
