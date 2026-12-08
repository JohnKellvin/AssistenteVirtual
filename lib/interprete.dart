import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'entendedor.dart';
import 'provedores.dart';

/// Quando o leitor de regras não entende uma data ou hora, pede à IA da internet
/// para transformar a frase em JSON. O app confere cada valor antes de usar.
/// A frase vai para a IA que responder, como nas outras perguntas.
class Interprete {
  static Future<Agendamento?> interpretar(SharedPreferences prefs, String frase, DateTime agora) async {
    const dias = ['segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', 'sexta-feira', 'sábado', 'domingo'];
    String d2(int n) => n.toString().padLeft(2, '0');
    final hoje = '${agora.year}-${d2(agora.month)}-${d2(agora.day)} (${dias[agora.weekday - 1]})';
    final sistema = 'Você extrai data e hora de frases em português do Brasil. Hoje é $hoje e agora são '
        '${d2(agora.hour)}:${d2(agora.minute)}. Responda SOMENTE com um JSON, sem texto antes ou depois, '
        'no formato {"data":"AAAA-MM-DD","hora":"HH:MM"}. Se a frase não disser a hora, use "hora":null. '
        'Se não disser o dia, use a data de hoje; se o horário de hoje já passou, use amanhã. '
        'Use 24 horas ("3 da tarde" é 15:00). Se não houver data nem hora, responda {"erro":true}.';
    try {
      final r = await NucleoPesquisa(prefs).perguntar(sistema, frase, temperatura: 0.0);
      final txt = r.resposta;
      if (txt == null) return null;
      final bloco = RegExp(r'\{[^{}]*\}').firstMatch(txt);
      if (bloco == null) return null;
      final j = jsonDecode(bloco.group(0)!) as Map<String, dynamic>;
      if (j['erro'] == true) return null;
      final dm = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch('${j['data']}');
      if (dm == null) return null;
      final ano = int.parse(dm[1]!), mes = int.parse(dm[2]!), dia = int.parse(dm[3]!);
      final base = DateTime(ano, mes, dia);
      if (base.month != mes || base.day != dia) return null;
      final hoje0 = DateTime(agora.year, agora.month, agora.day);
      if (base.isBefore(hoje0) || base.isAfter(DateTime(hoje0.year, hoje0.month, hoje0.day + 400))) return null;
      if (j['hora'] == null) {
        return Agendamento(DateTime(ano, mes, dia, 9), aviso: 'sem hora', semHora: true);
      }
      final hm = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch('${j['hora']}');
      if (hm == null) return null;
      final h = int.parse(hm[1]!), mi = int.parse(hm[2]!);
      if (h > 23 || mi > 59) return null;
      final c = DateTime(ano, mes, dia, h, mi);
      return Agendamento(c, passado: !c.isAfter(agora));
    } catch (_) {
      return null;
    }
  }
}
