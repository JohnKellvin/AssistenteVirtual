/// Entende horários, datas, durações e títulos ditos em português.
/// Código puro (sem Flutter), para poder ser testado sozinho.
/// A lógica foi validada num protótipo com dezenas de frases; os testes em
/// test/entendedor_test.dart repetem esses casos.
class Agendamento {
  final DateTime quando;
  final String? aviso;
  final bool semHora; // só a data foi dita; a hora é um palpite (9h)
  final bool passado; // a data dita já passou
  const Agendamento(this.quando, {this.aviso, this.semHora = false, this.passado = false});
}

class Entendedor {
  static const _num = <String, int>{
    'zero': 0, 'um': 1, 'uma': 1, 'dois': 2, 'duas': 2, 'tres': 3, 'três': 3,
    'quatro': 4, 'cinco': 5, 'seis': 6, 'sete': 7, 'oito': 8, 'nove': 9,
    'dez': 10, 'onze': 11, 'doze': 12, 'treze': 13, 'catorze': 14, 'quatorze': 14,
    'quinze': 15, 'dezesseis': 16, 'dezessete': 17, 'dezoito': 18, 'dezenove': 19,
    'vinte': 20, 'trinta': 30, 'quarenta': 40, 'cinquenta': 50, 'sessenta': 60,
  };
  static const _palavras =
      r'zero|dois|duas|tr[eê]s|quatro|cinco|seis|sete|oito|nove|dez|onze|doze|treze|[cq]atorze|quinze|dezesseis|dezessete|dezoito|dezenove|vinte|trinta|quarenta|cinquenta|sessenta';
  static const _mesesNorm = [
    'janeiro', 'fevereiro', 'marco', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];
  static const _mesesFala = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];
  static const _semana = [
    'segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo',
  ];
  static const _dias = <String, int>{
    'segunda': 1, 'terca': 2, 'quarta': 3, 'quinta': 4, 'sexta': 5, 'sabado': 6, 'domingo': 7,
  };
  static const _mesRe =
      '(?:janeiro|fevereiro|marco|abril|maio|junho|julho|agosto|setembro|outubro|novembro|dezembro)';
  static const _mesAcento =
      r'(?:janeiro|fevereiro|mar[cç]o|abril|maio|junho|julho|agosto|setembro|outubro|novembro|dezembro)';

  // \b do Dart só conhece letras ASCII. Esta versão também trata letras acentuadas.
  static const _fronteira =
      r'(?:(?<=[A-Za-zÀ-ÿ0-9_])(?![A-Za-zÀ-ÿ0-9_])|(?<![A-Za-zÀ-ÿ0-9_])(?=[A-Za-zÀ-ÿ0-9_]))';
  static RegExp _ri(String p) => RegExp(p.replaceAll(r'\b', _fronteira), caseSensitive: false);

  static int _n(String w) {
    final k = w.toLowerCase();
    return _num[k] ?? _num[k.replaceAll('ê', 'e')]!;
  }

  static String semAcento(String s) {
    const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const para = 'aaaaaeeeeiiiiooooouuuucn';
    final b = StringBuffer();
    for (final c in s.toLowerCase().split('')) {
      final i = de.indexOf(c);
      b.write(i >= 0 ? para[i] : c);
    }
    return b.toString();
  }

  static String normalizar(String t) => semAcento(t)
      .replaceAll(RegExp(r'[^a-z0-9:/ ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Troca números por extenso por dígitos ("sete e meia" vira "7 e meia").
  static String digitizar(String texto) {
    var t = texto;
    t = t.replaceAll(_ri(r'(?<![a-zà-ÿ])às(?![a-zà-ÿ])'), 'as');
    t = t.replaceAll(_ri(r'(?<![a-zà-ÿ])à(?![a-zà-ÿ])'), 'a');
    t = t.replaceAllMapped(
        _ri(r'\b(vinte|trinta|quarenta|cinquenta)\s+e\s+(uma?|dois|duas|tr[eê]s|quatro|cinco|seis|sete|oito|nove)\b'),
        (m) => '${_n(m[1]!) + _n(m[2]!)}');
    t = t.replaceAllMapped(
        _ri(r'\b(as|a|ate as|até as|das|por volta das|depois das|antes das|pras)\s+(uma?)\b'),
        (m) => '${m[1]} 1');
    t = t.replaceAllMapped(_ri(r'\b(uma?)\s+(horas?|minutos?|dias?|quarto)\b'), (m) => '1 ${m[2]}');
    t = t.replaceAllMapped(_ri('\\b($_palavras)\\b'), (m) => '${_n(m[1]!)}');
    t = t.replaceAll(_ri(r'\bmeio[- ]dia\b'), 'as 12');
    t = t.replaceAll(_ri(r'\bmeia[- ]noite\b'), 'as 24');
    return t;
  }

  static final _periodoRe = RegExp(r'\b(?:da|de|pela|na|a|esta)\s+(manha|tarde|noite|madrugada)\b');

  static int _periodo(String t, int h) {
    final m = _periodoRe.firstMatch(t);
    if (m != null) {
      final p = m[1];
      if ((p == 'tarde' || p == 'noite') && h < 12) {
        h += 12;
      } else if (p == 'madrugada' && h == 12) {
        h = 0;
      }
    }
    return h;
  }

  static int _minutosApos(String t, int fim) {
    final m = RegExp(r'^\s*e\s+(meia|1 quarto|(\d{1,2})(?!\d)(?!\s*(?:dias?|reais|real)))')
        .firstMatch(t.substring(fim));
    if (m == null) return 0;
    if (m[1] == 'meia') return 30;
    if (m[1] == '1 quarto') return 15;
    return int.parse(m[2]!);
  }

  static final _relRe = RegExp(
      r'\b(?:daqui a|daqui|dentro de|depois de|em)\s+(meia hora|\d+\s*(?:horas?|hrs?|minutos?|min|dias?)(?:\s*e\s*(?:meia|\d+\s*(?:minutos?|min)))?)\b');

  static String _semRelativo(String t) => t.replaceAll(_relRe, ' ');

  static String? _g(Match m, int i) => i <= m.groupCount ? m.group(i) : null;

  /// Hora e minuto ditos na frase, ou null.
  static ({int hora, int minuto})? hora(String texto) {
    final t = _semRelativo(normalizar(digitizar(texto)));

    // "quinze para as três" e "três menos quinze"
    var m = RegExp(r'\b(\d{1,2})\s+(?:min(?:utos?)?\s+)?(?:para|pra|pras)\s+(?:as\s+|a\s+|o\s+)?(\d{1,2})\b')
        .firstMatch(t);
    if (m != null) {
      final n = int.parse(m[1]!);
      var h = int.parse(m[2]!);
      if (n >= 1 && n <= 59 && h >= 1 && h <= 24) {
        h = _periodo(t, h == 24 ? 0 : h);
        h = (h - 1) % 24;
        return (hora: h, minuto: 60 - n);
      }
    }
    m = RegExp(r'\b(\d{1,2})\s+menos\s+(\d{1,2})\b').firstMatch(t);
    if (m != null) {
      var h = int.parse(m[1]!);
      final n = int.parse(m[2]!);
      if (n >= 1 && n <= 59 && h >= 1 && h <= 24) {
        h = _periodo(t, h == 24 ? 0 : h);
        h = (h - 1) % 24;
        return (hora: h, minuto: 60 - n);
      }
    }

    int? h;
    int? mi;
    m = RegExp(r'\b(\d{1,2}):(\d{2})\b').firstMatch(t);
    if (m != null) {
      h = int.parse(m[1]!);
      mi = int.parse(m[2]!);
    } else {
      m = RegExp(r'\b(\d{1,2})\s*h(?:\s*(\d{2}))?\b').firstMatch(t);
      m ??= RegExp(r'\b(\d{1,2})\s*(?:horas?|hrs?)\b()').firstMatch(t);
      m ??= RegExp(
              r'\b(?:as|a|ate as|por volta das|depois das|antes das|pras)\s+(\d{1,2})\b(?!\s*(?:min|minutos?|segundos?|dias?|reais|real|/|de\s+' +
                  _mesRe +
                  r'))()')
          .firstMatch(t);
      if (m != null) {
        h = int.parse(m[1]!);
        final g2 = _g(m, 2);
        mi = (g2 != null && g2.isNotEmpty) ? int.parse(g2) : null;
      }
    }
    if (h == null || m == null) return null;
    mi ??= _minutosApos(t, m.end);
    if (h == 24) h = 0;
    h = _periodo(t, h);
    if (h > 23 || mi > 59) return null;
    return (hora: h, minuto: mi);
  }

  static DateTime _soma(DateTime base, int dias) => DateTime(base.year, base.month, base.day + dias);

  /// Data dita na frase (hoje, amanhã, dia da semana, "dia 20", "20/12"...), ou null.
  static DateTime? data(String texto, DateTime agora) {
    final t = normalizar(digitizar(texto));
    final base = DateTime(agora.year, agora.month, agora.day);
    if (RegExp(r'\bdepois de amanha\b').hasMatch(t)) return _soma(base, 2);
    if (RegExp(r'\bamanha\b').hasMatch(t)) return _soma(base, 1);
    if (RegExp(r'\bhoje\b').hasMatch(t)) return base;

    DateTime? fixa(int dia, int mes) {
      DateTime? mk(int ano) {
        final d = DateTime(ano, mes, dia);
        return (d.month == mes && d.day == dia) ? d : null;
      }

      var d = mk(base.year);
      if (d == null) return null;
      if (d.isBefore(base)) d = mk(base.year + 1);
      return d;
    }

    var m = RegExp(r'\b(\d{1,2})/(\d{1,2})\b').firstMatch(t);
    if (m != null) return fixa(int.parse(m[1]!), int.parse(m[2]!));
    m = RegExp(r'\b(\d{1,2})\s+de\s+(' + _mesRe + r')\b').firstMatch(t);
    if (m != null) return fixa(int.parse(m[1]!), _mesesNorm.indexOf(m[2]!) + 1);
    m = RegExp(r'\bdia\s+(\d{1,2})\b').firstMatch(t);
    if (m != null) {
      final dia = int.parse(m[1]!);
      var ano = base.year;
      var mes = base.month;
      if (dia < base.day) {
        mes += 1;
        if (mes == 13) {
          mes = 1;
          ano += 1;
        }
      }
      final d = DateTime(ano, mes, dia);
      return (d.month == mes && d.day == dia) ? d : null;
    }
    final proxima = RegExp(r'\b(semana que vem|proxima semana)\b').hasMatch(t);
    for (final e in _dias.entries) {
      if (RegExp('\\b${e.key}\\b').hasMatch(t)) {
        if (proxima) {
          final seg = _soma(base, 8 - base.weekday);
          return _soma(seg, e.value - 1);
        }
        var delta = (e.value - base.weekday) % 7;
        if (delta == 0) delta = 7;
        return _soma(base, delta);
      }
    }
    if (proxima) return _soma(base, 7);
    return null;
  }

  /// Duração em segundos ("5 minutos", "uma hora e meia", "30 segundos"), ou null.
  static int? duracao(String texto) {
    final t = normalizar(digitizar(texto));
    var total = 0;
    var achou = false;
    for (final m in RegExp(r'(\d+)\s*(?:horas?|hrs?)\b').allMatches(t)) {
      total += int.parse(m[1]!) * 3600;
      achou = true;
    }
    for (final m in RegExp(r'(\d+)\s*(?:minutos?|min)\b').allMatches(t)) {
      total += int.parse(m[1]!) * 60;
      achou = true;
    }
    for (final m in RegExp(r'(\d+)\s*(?:segundos?|seg)\b').allMatches(t)) {
      total += int.parse(m[1]!);
      achou = true;
    }
    if (RegExp(r'\bmeia hora\b').hasMatch(t)) {
      total += 1800;
      achou = true;
    } else if (RegExp(r'\bhoras?\s+e\s+meia\b').hasMatch(t)) {
      total += 1800;
      achou = true;
    }
    return achou ? total : null;
  }

  /// Junta data e hora. "daqui a 2 horas", "amanhã às 15", "às 7" (se já passou, amanhã).
  static Agendamento? quando(String texto, DateTime agora) {
    final t = normalizar(digitizar(texto));
    final r = _relRe.firstMatch(t);
    if (r != null) {
      final frag = r[1]!;
      final dias = RegExp(r'(\d+)\s*dias?').firstMatch(frag);
      if (dias != null) {
        final d = _soma(DateTime(agora.year, agora.month, agora.day), int.parse(dias[1]!));
        final h = hora(texto);
        if (h != null) return Agendamento(DateTime(d.year, d.month, d.day, h.hora, h.minuto));
        return Agendamento(DateTime(d.year, d.month, d.day, 9), aviso: 'sem hora', semHora: true);
      }
      final seg = duracao(frag);
      if (seg == null) return null;
      final x = agora.add(Duration(seconds: seg));
      return Agendamento(DateTime(x.year, x.month, x.day, x.hour, x.minute));
    }
    final h = hora(texto);
    final d = data(texto, agora);
    if (h == null && d == null) return null;
    if (h == null) {
      return Agendamento(DateTime(d!.year, d.month, d.day, 9), aviso: 'sem hora', semHora: true);
    }
    if (d == null) {
      final c = DateTime(agora.year, agora.month, agora.day, h.hora, h.minuto);
      if (!c.isAfter(agora)) {
        return Agendamento(DateTime(c.year, c.month, c.day + 1, h.hora, h.minuto),
            aviso: 'esse horário já passou hoje');
      }
      return Agendamento(c);
    }
    final c = DateTime(d.year, d.month, d.day, h.hora, h.minuto);
    return Agendamento(c, passado: !c.isAfter(agora));
  }

  // ----------------------------------------------------------------- título
  static final _remocoes = <RegExp>[
    _ri(r'\b(?:daqui a|daqui|dentro de|depois de|em)\s+(?:meia hora|\d+\s*(?:horas?|hrs?|minutos?|min|dias?)(?:\s*e\s*(?:meia|\d+\s*(?:minutos?|min)))?)\b'),
    _ri(r'\b\d{1,2}\s+(?:min(?:utos?)?\s+)?(?:para|pra|pras)\s+(?:as\s+|a\s+|o\s+)?\d{1,2}\b'),
    _ri(r'\b\d{1,2}\s+menos\s+\d{1,2}\b'),
    _ri(r'\b(?:ate as|até as|por volta das|depois das|antes das|as|a|pras)\s+\d{1,2}(?::\d{2})?\s*(?:h|horas?)?(?:\s*e\s*(?:meia|\d{1,2}|1 quarto))?\b'),
    _ri(r'\b\d{1,2}:\d{2}\b'),
    _ri(r'\b\d{1,2}\s*h(?:\s*\d{2})?\b'),
    _ri(r'\b\d{1,2}\s*horas?\b(?:\s*e\s*meia)?'),
    _ri(r'\b(?:da|de|pela|na|a|esta)\s+(?:manh[aã]|tarde|noite|madrugada)\b'),
    _ri(r'\bdepois de amanh[aã]\b'),
    _ri(r'\bamanh[aã]\b'),
    _ri(r'\bhoje\b'),
    _ri(r'\b(?:segunda|ter[cç]a|quarta|quinta|sexta|s[aá]bado|domingo)(?:[- ]feira)?\b'),
    _ri(r'\b(?:semana que vem|pr[oó]xima semana)\b'),
    _ri(r'\bdia\s+\d{1,2}(?:\s+de\s+' + _mesAcento + r')?\b'),
    _ri(r'\b\d{1,2}/\d{1,2}\b'),
    _ri(r'\b\d{1,2}\s+de\s+' + _mesAcento + r'\b'),
  ];

  static const gatilhoEvento =
      r'\b(?:marca|marcar|agenda|agendar|adiciona|adicionar|cria|criar|coloca|colocar|anota|anotar)\b|\b(?:um|uma)?\s*(?:compromisso|evento)\b|\b(?:na agenda|no calend[aá]rio|minha agenda)\b';
  static const gatilhoLembrete =
      r'\b(?:me lembra|me lembre|me avisa|me avise|lembrete|lembra|lembre|avisa|avise)\b';

  /// O que sobra da frase depois de tirar o horário, a data e o gatilho ("marca", "me lembra"...).
  static String titulo(String texto, String gatilhos, String padrao) {
    var t = digitizar(texto);
    for (final r in _remocoes) {
      t = t.replaceAll(r, ' ');
    }
    t = t.replaceAll(_ri(gatilhos), ' ');
    final bordas = RegExp(r'^[ ,.;:!?-]+|[ ,.;:!?-]+$');
    t = t.replaceAll(RegExp(r'\s+'), ' ').replaceAll(bordas, '');
    t = t.replaceFirst(_ri(r'^(?:de|que|para|pra|do|da|o|a|um|uma)\s+'), '');
    t = t.replaceFirst(_ri(r'\s+(?:de|que|para|pra|do|da|o|a|um|uma|na|no|em|as|às)$'), '');
    t = t.replaceAll(bordas, '');
    if (t.isEmpty) return padrao;
    return t[0].toUpperCase() + t.substring(1);
  }

  /// Frase falada para confirmar: "amanhã às 15 horas", "segunda, dia 14, às 9 e 30".
  static String falar(DateTime d, DateTime agora) {
    final hoje0 = DateTime.utc(agora.year, agora.month, agora.day);
    final dia0 = DateTime.utc(d.year, d.month, d.day);
    final diff = dia0.difference(hoje0).inDays;
    final String dia;
    if (diff == 0) {
      dia = 'hoje';
    } else if (diff == 1) {
      dia = 'amanhã';
    } else if (diff == 2) {
      dia = 'depois de amanhã';
    } else if (diff > 0 && diff < 7) {
      dia = '${_semana[d.weekday - 1]}, dia ${d.day}';
    } else {
      dia = 'dia ${d.day} de ${_mesesFala[d.month - 1]}';
    }
    final String h;
    if (d.hour == 12 && d.minute == 0) {
      h = 'ao meio-dia';
    } else if (d.hour == 0 && d.minute == 0) {
      h = 'à meia-noite';
    } else {
      final prep = d.hour == 1 ? 'à' : 'às';
      h = d.minute == 0
          ? '$prep ${d.hour} ${d.hour == 1 ? 'hora' : 'horas'}'
          : '$prep ${d.hour} e ${d.minute}';
    }
    return '$dia $h';
  }
}
