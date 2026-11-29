import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Previsão do tempo pelo Open-Meteo (gratuito, sem chave). Precisa de internet.
class Tempo {
  static const _codigos = {
    0: 'céu limpo', 1: 'quase limpo', 2: 'parcialmente nublado', 3: 'nublado',
    45: 'neblina', 48: 'neblina', 51: 'garoa fraca', 53: 'garoa', 55: 'garoa forte',
    61: 'chuva fraca', 63: 'chuva', 65: 'chuva forte', 66: 'chuva congelante',
    67: 'chuva congelante forte', 71: 'neve fraca', 73: 'neve', 75: 'neve forte',
    80: 'pancadas de chuva fracas', 81: 'pancadas de chuva', 82: 'pancadas de chuva fortes',
    95: 'trovoadas', 96: 'trovoadas com granizo', 99: 'trovoadas com granizo forte',
  };

  static String _desc(num? c) => _codigos[c?.toInt()] ?? 'tempo variável';

  static Future<String> resumo(
    SharedPreferences prefs,
    String? cidadeFalada, {
    required bool amanha,
    required String tratamento,
  }) async {
    var cidade = (cidadeFalada ?? '').trim();
    if (cidade.isEmpty) cidade = (prefs.getString('cidade') ?? '').trim();
    if (cidade.isEmpty) {
      return 'Não sei a sua cidade, $tratamento. Diga, por exemplo, previsão do tempo em Salvador, ou defina a cidade nas configurações.';
    }
    try {
      final g = await http
          .get(Uri.parse(
              'https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeQueryComponent(cidade)}&count=1&language=pt&format=json'))
          .timeout(const Duration(seconds: 8));
      if (g.statusCode != 200) return 'Não consegui consultar o tempo agora, $tratamento.';
      final achados = (jsonDecode(utf8.decode(g.bodyBytes))['results'] as List?) ?? [];
      if (achados.isEmpty) return 'Não encontrei a cidade $cidade, $tratamento.';
      final c = achados.first as Map;
      final nome = '${c['name']}';
      final r = await http
          .get(Uri.parse(
              'https://api.open-meteo.com/v1/forecast?latitude=${c['latitude']}&longitude=${c['longitude']}'
              '&current=temperature_2m,weather_code'
              '&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max'
              '&timezone=auto&forecast_days=2'))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return 'Não consegui consultar o tempo agora, $tratamento.';
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      final dia = d['daily'];
      final i = amanha ? 1 : 0;
      final max = (dia['temperature_2m_max'][i] as num).round();
      final min = (dia['temperature_2m_min'][i] as num).round();
      final chuva = (dia['precipitation_probability_max'][i] as num?)?.round();
      final desc = _desc(dia['weather_code'][i] as num?);
      final chuvaTxt = chuva == null ? '' : ' Chance de chuva de $chuva por cento.';
      if (amanha) {
        return 'Amanhã em $nome: $desc, máxima de $max e mínima de $min graus.$chuvaTxt';
      }
      final agora = (d['current']['temperature_2m'] as num).round();
      final descAgora = _desc(d['current']['weather_code'] as num?);
      return 'Em $nome agora faz $agora graus, com $descAgora. Hoje a máxima é de $max e a mínima de $min.$chuvaTxt';
    } catch (_) {
      return 'Não consegui consultar o tempo agora, $tratamento. Confira a internet.';
    }
  }
}
