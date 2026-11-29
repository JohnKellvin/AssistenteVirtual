/// Entende valores ditos ou escritos: "30", "12,50", "1.500", "trinta e cinco", "duzentos".
class Numeros {
  static const _un = {
    'zero': 0, 'um': 1, 'uma': 1, 'dois': 2, 'duas': 2, 'tres': 3, 'três': 3,
    'quatro': 4, 'cinco': 5, 'seis': 6, 'sete': 7, 'oito': 8, 'nove': 9,
    'dez': 10, 'onze': 11, 'doze': 12, 'treze': 13, 'catorze': 14, 'quatorze': 14,
    'quinze': 15, 'dezesseis': 16, 'dezessete': 17, 'dezoito': 18, 'dezenove': 19,
    'vinte': 20, 'trinta': 30, 'quarenta': 40, 'cinquenta': 50, 'sessenta': 60,
    'setenta': 70, 'oitenta': 80, 'noventa': 90, 'cem': 100, 'cento': 100,
    'duzentos': 200, 'trezentos': 300, 'quatrocentos': 400, 'quinhentos': 500,
    'seiscentos': 600, 'setecentos': 700, 'oitocentos': 800, 'novecentos': 900,
  };

  static double? valorFalado(String texto) {
    final t = texto.toLowerCase();
    final d = RegExp(r'(\d{1,3}(?:\.\d{3})+(?:,\d{1,2})?|\d+(?:[.,]\d{1,2})?)').firstMatch(t);
    if (d != null) {
      var s = d.group(1)!;
      if (RegExp(r'^\d{1,3}(\.\d{3})+').hasMatch(s)) {
        s = s.replaceAll('.', '').replaceAll(',', '.');
      } else {
        s = s.replaceAll(',', '.');
      }
      return double.tryParse(s);
    }
    final palavras = t.split(RegExp(r'[^a-zà-ÿ]+')).where((p) => p.isNotEmpty).toList();
    var total = 0, atual = 0;
    var achou = false;
    for (var i = 0; i < palavras.length; i++) {
      final p = palavras[i];
      if (_un.containsKey(p)) {
        atual += _un[p]!;
        achou = true;
      } else if (p == 'mil') {
        total += (atual == 0 ? 1 : atual) * 1000;
        atual = 0;
        achou = true;
      } else if (p == 'e' && achou) {
        final prox = i + 1 < palavras.length ? palavras[i + 1] : '';
        if (!_un.containsKey(prox)) break;
      } else if (achou) {
        break;
      }
    }
    return achou ? (total + atual).toDouble() : null;
  }
}
