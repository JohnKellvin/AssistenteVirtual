import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'capacidades.dart';
import 'entendedor.dart';
import 'interprete.dart';
import 'cofre_obsidian.dart';
import 'gastos.dart';
import 'memoria.dart';
import 'modelo_local.dart';
import 'numeros.dart';
import 'provedores.dart';
import 'tempo.dart';

/// Uma ação que o app executa no Android.
class AcaoPedida {
  final String tipo; // alarme, timer, evento, ligar, abrir, anotar
  final Map<String, String> dados;
  AcaoPedida(this.tipo, this.dados);
}

class Resposta {
  final String fala;
  final AcaoPedida? acao;
  final bool dormir; // ordem de stand-by
  final bool confirmar; // a [fala] é uma pergunta; só executa a [acao] se o dono disser sim
  final String? feito; // o que dizer depois de executar uma ação confirmada
  Resposta(this.fala, {this.acao, this.dormir = false, this.confirmar = false, this.feito});
}

/// Cérebro do assistente.
///
/// Camada 1 (agora): entende os pedidos mais comuns por regras, rápido e
/// 100% offline. Isso já cobre alarme, timer, calendário e abrir apps.
/// Camada 2: pesquisa na web e IAs online (precisa de internet e de ao menos uma chave).
/// Camada 3: modelo de linguagem local para responder sem internet.
class Cerebro {
  final SharedPreferences prefs;
  Cerebro(this.prefs);

  static const _numeros = {
    'um': 1, 'uma': 1, 'dois': 2, 'duas': 2, 'três': 3, 'tres': 3, 'quatro': 4,
    'cinco': 5, 'seis': 6, 'sete': 7, 'oito': 8, 'nove': 9, 'dez': 10,
    'onze': 11, 'doze': 12, 'quinze': 15, 'vinte': 20, 'trinta': 30,
    'quarenta': 40, 'cinquenta': 50, 'sessenta': 60,
  };

  int? _numeroEm(String t) {
    final m = RegExp(r'\d+').firstMatch(t);
    if (m != null) return int.parse(m.group(0)!);
    for (final p in t.split(RegExp(r'\s+'))) {
      if (_numeros.containsKey(p)) return _numeros[p];
    }
    return null;
  }

  /// Hora falada: "7", "7 e meia", "19:30", "7 e 15", "sete da noite".
  ({int hora, int minuto})? _horaEm(String t) {
    var m = RegExp(r'(\d{1,2})\s*(?::|h|horas?)\s*(\d{2})?').firstMatch(t);
    int? h;
    int min = 0;
    if (m != null) {
      h = int.parse(m.group(1)!);
      if (m.group(2) != null) min = int.parse(m.group(2)!);
    } else {
      m = RegExp(r'às?\s+(\d{1,2})').firstMatch(t);
      if (m != null) {
        h = int.parse(m.group(1)!);
      } else {
        for (final e in _numeros.entries) {
          if (RegExp('\\b${e.key}\\b').hasMatch(t) && e.value <= 12) {
            h = e.value;
            break;
          }
        }
      }
    }
    if (h == null) return null;
    if (t.contains('e meia')) min = 30;
    final e = RegExp(r'e\s+(\d{1,2})\b').firstMatch(t);
    if (e != null && min == 0 && m != null && !t.contains(':')) min = int.parse(e.group(1)!);
    if ((t.contains('noite') || t.contains('tarde')) && h < 12) h += 12;
    if (h > 23 || min > 59) return null;
    return (hora: h, minuto: min);
  }

  DateTime? _dataEm(String t) {
    final hoje = DateTime.now();
    final base = DateTime(hoje.year, hoje.month, hoje.day);
    if (t.contains('depois de amanhã') || t.contains('depois de amanha')) {
      return base.add(const Duration(days: 2));
    }
    if (t.contains('amanhã') || t.contains('amanha')) return base.add(const Duration(days: 1));
    if (t.contains('hoje')) return base;
    const dias = {
      'segunda': 1, 'terça': 2, 'terca': 2, 'quarta': 3, 'quinta': 4,
      'sexta': 5, 'sábado': 6, 'sabado': 6, 'domingo': 7,
    };
    for (final e in dias.entries) {
      if (t.contains(e.key)) {
        var d = (e.value - hoje.weekday) % 7;
        if (d == 0) d = 7;
        return base.add(Duration(days: d));
      }
    }
    final dm = RegExp(r'dia\s+(\d{1,2})').firstMatch(t);
    if (dm != null) {
      final dia = int.parse(dm.group(1)!);
      var d = DateTime(hoje.year, hoje.month, dia);
      if (d.isBefore(base)) d = DateTime(hoje.year, hoje.month + 1, dia);
      return d;
    }
    return null;
  }

  Future<Resposta> responder(String fala, {required String nome, required String tratamento}) async {
    // Se a frase começar com o nome do assistente ("Sexta-feira, marca..."), tira o nome:
    // sem isso "sexta" seria lida como o dia da semana.
    final agora = DateTime.now();
    var original = fala.trim();
    final nomeMin = nome.toLowerCase().trim();
    if (nomeMin.isNotEmpty && original.toLowerCase().startsWith(nomeMin)) {
      original = original.substring(nomeMin.length).replaceFirst(RegExp(r'^[\s,.:!?;-]+'), '');
    }
    final t = original.toLowerCase();

    // Timer: "timer de 5 minutos", "timer de uma hora e meia"
    if (t.contains('timer') || t.contains('cronômetro') || t.contains('cronometro')) {
      final seg = Entendedor.duracao(t);
      if (seg != null && seg > 0) {
        return Resposta('Timer ligado, $tratamento.',
            acao: AcaoPedida('timer', {'segundos': '$seg'}));
      }
      return Resposta('Por quanto tempo, $tratamento? Diga, por exemplo: timer de cinco minutos.');
    }

    // Alarme: "alarme às 7", "me acorda às seis e meia", "alarme meio-dia"
    if (t.contains('alarme') || t.contains('me acorda') || t.contains('despertador')) {
      var ag = Entendedor.quando(t, agora);
      if (ag == null || ag.semHora) ag = await _interpretar(t, agora) ?? ag;
      if (ag == null || ag.semHora) {
        return Resposta('Para que horas, $tratamento? Diga, por exemplo: alarme às sete e meia.');
      }
      if (ag.passado) return Resposta('Esse horário já passou, $tratamento. Diga outro.');
      final quando = Entendedor.falar(ag.quando, agora);
      final aviso = ag.aviso == null ? '' : 'Esse horário já passou hoje, então vou usar amanhã. ';
      // O alarme do relógio só toca no próximo horário. Mais longe que isso, vira lembrete.
      if (ag.quando.difference(agora) > const Duration(hours: 24)) {
        return _confirmavel(
          pergunta: '${aviso}O relógio só toca no próximo horário, então vou te avisar por notificação $quando.',
          feito: 'Combinado, aviso $quando, $tratamento.',
          acao: AcaoPedida('lembrete', {
            'titulo': 'Alarme',
            'inicio': ag.quando.millisecondsSinceEpoch.toString(),
            'tratamento': tratamento,
          }),
        );
      }
      return _confirmavel(
        pergunta: '${aviso}Alarme para $quando.',
        feito: 'Alarme marcado para $quando, $tratamento.',
        acao: AcaoPedida('alarme', {'hora': '${ag.quando.hour}', 'minuto': '${ag.quando.minute}'}),
      );
    }

    // Lembrete por voz: "me lembra de ligar para o João às 3 da tarde"
    if (RegExp(r'\b(me lembra|me lembre|me avisa|me avise|lembrete)\b').hasMatch(t)) {
      var ag = Entendedor.quando(t, agora);
      if (ag == null || ag.semHora) ag = await _interpretar(t, agora) ?? ag;
      if (ag == null || ag.semHora) {
        return Resposta('Para quando, $tratamento? Diga, por exemplo: me lembra de ligar para o João às 3 da tarde.');
      }
      if (ag.passado) return Resposta('Esse horário já passou, $tratamento. Diga outro.');
      final titulo = Entendedor.titulo(original, Entendedor.gatilhoLembrete, 'Lembrete');
      final quando = Entendedor.falar(ag.quando, agora);
      final aviso = ag.aviso == null ? '' : 'Esse horário já passou hoje, então vou usar amanhã. ';
      return _confirmavel(
        pergunta: '${aviso}Lembrar de $titulo $quando.',
        feito: 'Combinado, vou te lembrar $quando, $tratamento.',
        acao: AcaoPedida('lembrete', {
          'titulo': titulo,
          'inicio': ag.quando.millisecondsSinceEpoch.toString(),
          'tratamento': tratamento,
        }),
      );
    }

    // Previsão do tempo (Open-Meteo, precisa de internet)
    if (RegExp(r'\b(previsão do tempo|previsao do tempo|vai chover|como está o tempo|como esta o tempo|temperatura (hoje|amanhã|amanha|em|de|na|no)|clima (hoje|amanhã|amanha|em|de|na|no))').hasMatch(t)) {
      final amanha = t.contains('amanhã') || t.contains('amanha');
      final semDia = t.replaceAll(RegExp(r'\b(hoje|amanhã|amanha)\b'), ' ').trim();
      final c = RegExp(r'\b(?:em|de|para|pra|na|no)\s+([a-zà-ÿ ]{3,40}?)\s*$').firstMatch(semDia);
      var cidade = c?.group(1)?.replaceFirst(RegExp(r'^(a|o|as|os)\s+'), '').trim();
      if (cidade == 'semana' || cidade == 'tarde' || cidade == 'noite') cidade = null;
      return Resposta(await Tempo.resumo(prefs, cidade, amanha: amanha, tratamento: tratamento));
    }

    // Ler a agenda: "o que tenho hoje", "meus compromissos de amanhã"
    if (RegExp(r'\b(minha agenda|meus compromissos|o que (eu )?tenho (hoje|amanhã|amanha|na semana|essa semana|esta semana)|que compromissos|tenho (algum )?compromisso)').hasMatch(t) &&
        !RegExp(r'\b(marca|marcar|agendar|adiciona|adicionar|cria|criar|coloca|colocar)\b').hasMatch(t)) {
      final dia = t.contains('semana') ? 'semana' : (t.contains('amanhã') || t.contains('amanha')) ? 'amanha' : 'hoje';
      return Resposta('Vendo a agenda, $tratamento.',
          acao: AcaoPedida('agenda_ler', {'dia': dia, 'tratamento': tratamento}));
    }

    // Gastos por voz (ficam só neste aparelho)
    final gastos = Gastos(prefs);
    if (RegExp(r'(apaga|apague|remove|remova|desfaz|desfaça).*(último|ultimo).*gasto').hasMatch(t)) {
      final g = await gastos.apagarUltimo();
      return Resposta(g == null
          ? 'Não há gastos registrados, $tratamento.'
          : 'Apaguei o último gasto, de ${Gastos.falado(g.valor)}, $tratamento.');
    }
    if (RegExp(r'quanto (eu )?(gastei|gasto)|meus gastos|total de gastos|resumo (dos )?gastos').hasMatch(t)) {
      final agora = DateTime.now();
      final hoje0 = DateTime(agora.year, agora.month, agora.day);
      final DateTime desde;
      final String periodo;
      if (t.contains('hoje')) {
        desde = hoje0;
        periodo = 'hoje';
      } else if (t.contains('semana')) {
        desde = hoje0.subtract(const Duration(days: 6));
        periodo = 'nos últimos sete dias';
      } else {
        desde = DateTime(agora.year, agora.month, 1);
        periodo = 'neste mês';
      }
      final total = gastos.total(desde);
      if (total <= 0) return Resposta('Nenhum gasto registrado $periodo, $tratamento.');
      final m = gastos.maior(desde);
      final extra = (m == null || m.desc.isEmpty) ? '' : ' O maior foi ${Gastos.falado(m.valor)} em ${m.desc}.';
      return Resposta('Foram ${Gastos.falado(total)} $periodo, $tratamento.$extra');
    }
    if (RegExp(r'\b(gastei|paguei|comprei)\b|(registra|registrar|anota|anotar|adiciona|adicionar)\s+(um\s+)?gasto').hasMatch(t)) {
      final v = Numeros.valorFalado(t);
      if (v == null || v <= 0) {
        return Resposta('Não entendi o valor, $tratamento. Diga, por exemplo: gastei trinta reais no mercado.');
      }
      final desc = _descGasto(t);
      await gastos.registrar(v, desc);
      return Resposta('Anotado: ${Gastos.falado(v)}${desc.isEmpty ? '' : ' em $desc'}, $tratamento.');
    }

    // Calendário: "marca dentista amanhã às 15", "agenda reunião dia 20 às 14h30"
    if (RegExp(r'\b(marca|marcar|agenda|agendar|compromisso|evento)\b').hasMatch(t)) {
      var ag = Entendedor.quando(t, agora);
      ag ??= await _interpretar(t, agora);
      if (ag == null) {
        return Resposta('Para quando, $tratamento? Diga, por exemplo: marca dentista amanhã às 15.');
      }
      if (ag.passado) return Resposta('Esse horário já passou, $tratamento. Diga outro.');
      final titulo = Entendedor.titulo(original, Entendedor.gatilhoEvento, 'Compromisso');
      final quando = Entendedor.falar(ag.quando, agora);
      var aviso = '';
      if (ag.semHora) {
        aviso = 'Sem horário, vou usar 9 horas. ';
      } else if (ag.aviso != null) {
        aviso = 'Esse horário já passou hoje, então vou usar amanhã. ';
      }
      return _confirmavel(
        pergunta: '${aviso}Marcar $titulo $quando.',
        feito: 'Marquei $titulo $quando, $tratamento.',
        acao: AcaoPedida('evento', {
          'titulo': titulo,
          'inicio': ag.quando.millisecondsSinceEpoch.toString(),
          'tratamento': tratamento,
        }),
      );
    }

    // Memória: "lembra que eu moro em Salvador", "esquece isso", "conversa nova"
    final mem = Memoria(prefs);
    final lembrar = RegExp(r'^(lembra|lembre|anota|guarda|memoriza)( que| de que)?\s+(.+)$').firstMatch(t);
    if (lembrar != null && !t.contains('me lembra') && !t.contains('me lembre')) {
      await mem.guardarFato(lembrar.group(3)!);
      return Resposta('Guardado, $tratamento.');
    }
    final esquecer = RegExp(r'^(esquece|esqueça|apaga da memória|esquecer)\s*(.*)$').firstMatch(t);
    if (esquecer != null) {
      final trecho = esquecer.group(2)!.replaceAll(RegExp(r'^(que|sobre|o que|tudo)\s*'), '').trim();
      final n = await mem.esquecer(t.contains('tudo') ? null : trecho);
      return Resposta(n == 0 ? 'Não achei nada disso, $tratamento.' : 'Esquecido, $tratamento.');
    }
    if (t.contains('conversa nova') || t.contains('nova conversa') || t.contains('recomeça')) {
      await mem.novaConversa();
      return Resposta('Conversa nova, $tratamento.');
    }
    if (RegExp(r'o que (você|vc) (sabe|lembra)').hasMatch(t)) {
      final f = mem.fatos;
      return Resposta(f.isEmpty ? 'Ainda não guardei nada, $tratamento.' : 'Sei que ${f.join(', ')}.');
    }

    // Stand-by
    if (RegExp(r'\b(stand ?by|pode parar|fica quieto|vai dormir|desativar|desativa)\b').hasMatch(t)) {
      return Resposta('Entrando em stand-by, $tratamento.', dormir: true);
    }

    // Configurações do aparelho
    const ajustes = {
      'wi-fi': 'wifi', 'wifi': 'wifi', 'bluetooth': 'bluetooth', 'brilho': 'brilho',
      'bateria': 'bateria', 'som': 'som', 'volume': 'som', 'localização': 'localizacao',
      'localizacao': 'localizacao', 'rede': 'rede', 'armazenamento': 'armazenamento',
      'aplicativos': 'apps', 'não perturbe': 'naoperturbe', 'nao perturbe': 'naoperturbe',
    };
    if (RegExp(r'\b(configura|configuração|configuracoes|configurações|ajustes|abre as|abrir as)\b').hasMatch(t) ||
        t.contains('wi-fi') || t.contains('wifi') || t.contains('bluetooth')) {
      for (final e in ajustes.entries) {
        if (t.contains(e.key)) {
          return Resposta('Abrindo as configurações, $tratamento.',
              acao: AcaoPedida('ajuste', {'qual': e.value}));
        }
      }
      return Resposta('Abrindo as configurações, $tratamento.', acao: AcaoPedida('ajuste', {'qual': 'geral'}));
    }

    // Mensagem no WhatsApp: "manda mensagem pro João"
    if (t.contains('whatsapp') && (t.contains('manda') || t.contains('mensagem'))) {
      return Resposta('Abrindo o WhatsApp, $tratamento.', acao: AcaoPedida('abrir', {'nome': 'whatsapp'}));
    }

    // Navegação
    final rota = RegExp(r'(como chego|rota para|rota pra|navegar para|navegar pra|me leva (para|pra))\s+(.+)').firstMatch(t);
    if (rota != null) {
      return Resposta('Abrindo o mapa, $tratamento.', acao: AcaoPedida('mapa', {'destino': rota.group(rota.groupCount)!}));
    }

    // Ligar
    if (t.startsWith('ligar') || t.startsWith('liga para') || t.startsWith('liga pra')) {
      return Resposta('Abrindo o discador, $tratamento.',
          acao: AcaoPedida('ligar', {'busca': t}));
    }

    // Abrir app / site
    final ab = RegExp(r'^(abre|abrir|abra)\s+(o|a)?\s*(.+)$').firstMatch(t);
    if (ab != null) {
      return Resposta('Abrindo, $tratamento.', acao: AcaoPedida('abrir', {'nome': ab.group(3)!.trim()}));
    }

    // O que o assistente sabe fazer (offline, sem modelo)
    if (RegExp(r'o que (você|voce|vc) (sabe|consegue|pode) fazer|quais (são )?(os )?seus comandos|suas funções|suas funcoes').hasMatch(t)) {
      return Resposta(Capacidades.resumoFalado(tratamento));
    }

    // Horas e data (offline, sem modelo)
    if (t.contains('que horas')) {
      final a = DateTime.now();
      final mm = a.minute.toString().padLeft(2, '0');
      return Resposta('São ${a.hour} e $mm, $tratamento.');
    }

    // Camada 2: perguntas livres. Com internet: busca + IAs online. Sem: modelo local.
    final nucleo = NucleoPesquisa(prefs);
    final sobre = prefs.getString('sobre') ?? '';
    final lembrancas = mem.paraPrompt();
    final historico = mem.historicoParaPrompt();

    // Notas do Obsidian (só se o dono ligou a opção): trechos ligados à pergunta.
    var notas = '';
    if (prefs.getBool('usar_notas') ?? false) {
      final cofre = prefs.getString(Memoria.chaveCofre) ?? '';
      final termos = _termosDe(t);
      if (cofre.isNotEmpty && termos.isNotEmpty) {
        try {
          final achados = await CofreObsidian.buscar(cofre, termos)
              .timeout(const Duration(seconds: 6));
          final partes = <String>[];
          var total = 0;
          for (final a in achados) {
            final item = '- ${a['titulo']}: ${a['trecho']}';
            if (total + item.length > 1500) break;
            partes.add(item);
            total += item.length;
          }
          if (partes.isNotEmpty) {
            notas = '\nNotas do dono que podem ajudar (use só se forem relevantes, '
                'e nunca leia inteiras):\n${partes.join('\n')}';
          }
        } catch (_) {
          // sem notas: segue com o resto
        }
      }
    }
    final sistemaBase = 'Você é $nome, assistente de voz brasileiro: sério, preciso, com humor seco ocasional. '
        'Trate o dono por $tratamento. Responda em português, em no máximo 2 frases curtas (até 35 palavras), '
        'sem markdown, lista, emoji ou link, com números do jeito que se fala. Nunca invente dados. '
        '${sobre.isEmpty ? '' : 'Sobre o dono: $sobre. '}$lembrancas'
        '${historico.isEmpty ? '' : '\nConversa recente:\n$historico'}';
    final sistema = '$sistemaBase\n${Capacidades.paraPrompt()}$notas';

    final precisaBuscar = RegExp(
        r'\b(quem|quando|onde|quanto|qual|quais|notícia|noticias|notícias|cotação|clima|tempo|previsão|resultado|jogo|preço|preco|pesquis)')
        .hasMatch(t);

    String? resposta;
    ResultadoIA? diagnosticoIA;
    final temInternet = await _temInternet();
    if (temInternet) {
      final fontes = precisaBuscar ? await nucleo.buscar(fala) : <ResultadoBusca>[];
      diagnosticoIA = await nucleo.perguntar(sistema, fala, fontes: fontes);
      resposta = diagnosticoIA.resposta;
      if (resposta == null && fontes.isNotEmpty) {
        final bruto = '${fontes.first.titulo}: ${fontes.first.trecho}';
        resposta = bruto.substring(0, bruto.length.clamp(0, 280));
      }
    }
    // Sem internet, ou nenhuma IA online respondeu: modelo dentro do celular.
    resposta ??= await ModeloLocal.responder(prefs, sistema: sistema, pergunta: fala);
    if (resposta != null) {
      await mem.anotarTroca(fala, resposta);
      return Resposta(resposta);
    }
    final instalado = await ModeloLocal.instalado(prefs);
    await prefs.setString('ultimo_erro',
        '${DateTime.now().toIso8601String().substring(0, 16)} · ${diagnosticoIA?.falhas.take(3).join('; ') ?? (temInternet ? 'sem resposta' : 'sem internet')}');
    if (!temInternet && !instalado) {
      return Resposta('Estou sem internet, $tratamento, e o modelo offline ainda não foi baixado. Dá para baixar nas configurações.');
    }
    if (temInternet && (diagnosticoIA?.chavesConfiguradas ?? 0) == 0) {
      return Resposta(instalado
          ? 'Não encontrei nenhuma chave de IA salva, $tratamento, e o modelo offline também não respondeu. Revise as configurações.'
          : 'Não encontrei nenhuma chave de IA salva, $tratamento. Cole uma chave nas configurações e toque em Salvar.');
    }
    if (temInternet) {
      final causas = diagnosticoIA?.falhas.take(2).join('; ') ?? '';
      return Resposta(causas.isEmpty
          ? 'As IAs configuradas não responderam, $tratamento. Confira a conexão e as configurações.'
          : 'Encontrei as chaves, $tratamento, mas as IAs falharam: $causas. Revise as configurações.');
    }
    return Resposta('O modelo offline está instalado, mas falhou ao responder. Feche e abra o app e tente novamente.');
  }

  /// Pergunta "Confirma?" antes de marcar, se a opção estiver ligada (padrão: ligada).
  Resposta _confirmavel({required String pergunta, required String feito, required AcaoPedida acao}) {
    if (prefs.getBool('confirmar_antes') ?? true) {
      return Resposta('$pergunta Confirma?', acao: acao, confirmar: true, feito: feito);
    }
    return Resposta(feito, acao: acao);
  }

  /// Usa a IA da internet (se houver chave) quando o leitor de regras não entendeu a data ou a hora.
  Future<Agendamento?> _interpretar(String frase, DateTime agora) async {
    if (!await _temInternet()) return null;
    return Interprete.interpretar(prefs, frase, agora);
  }

  String _descGasto(String t) {
    final ms = RegExp(r'\b(?:no|na|nos|nas|em|com|num|numa|pra|para|de|do|da)\s+([a-zà-ÿ ]{2,40})$')
        .allMatches(t.trim())
        .toList();
    if (ms.isEmpty) return '';
    return ms.first
        .group(1)!
        .replaceAll(RegExp(r'\b(hoje|ontem|agora|reais|real)\b'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<String> _termosDe(String t) {
    const parada = {
      'qual', 'quais', 'quem', 'quando', 'onde', 'quanto', 'como', 'porque', 'sobre',
      'para', 'pelo', 'pela', 'você', 'voce', 'isso', 'esse', 'essa', 'está', 'esta',
      'umas', 'uns', 'dos', 'das', 'nos', 'nas', 'com', 'sem', 'mais', 'meu', 'minha',
      'meus', 'minhas', 'tenho', 'fazer', 'falar', 'diga', 'sabe', 'quero', 'preciso',
    };
    final palavras = t
        .split(RegExp(r'[^a-zA-ZÀ-ÿ0-9]+'))
        .where((w) => w.length >= 4 && !parada.contains(w));
    return palavras.toSet().take(6).toList();
  }

  Future<bool> _temInternet() async {
    try {
      final r = await InternetAddress.lookup('example.com').timeout(const Duration(seconds: 2));
      return r.isNotEmpty && r.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
