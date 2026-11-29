import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class Gasto {
  final double valor;
  final String desc;
  final int quando; // milissegundos
  Gasto(this.valor, this.desc, this.quando);
  Map<String, dynamic> toJson() => {'v': valor, 'd': desc, 'q': quando};
}

/// Controle de gastos por voz. Fica só neste aparelho; não lê banco nem SMS.
class Gastos {
  final SharedPreferences prefs;
  Gastos(this.prefs);
  static const _chave = 'gastos';
  static const _max = 1000;

  List<Gasto> todos() {
    try {
      return (jsonDecode(prefs.getString(_chave) ?? '[]') as List)
          .map((e) => Gasto((e['v'] as num).toDouble(), '${e['d']}', (e['q'] as num).toInt()))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _gravar(List<Gasto> l) async {
    while (l.length > _max) {
      l.removeAt(0);
    }
    await prefs.setString(_chave, jsonEncode(l.map((g) => g.toJson()).toList()));
  }

  Future<void> registrar(double valor, String desc) async {
    final l = todos()..add(Gasto(valor, desc, DateTime.now().millisecondsSinceEpoch));
    await _gravar(l);
  }

  Future<Gasto?> apagarUltimo() async {
    final l = todos();
    if (l.isEmpty) return null;
    final g = l.removeLast();
    await _gravar(l);
    return g;
  }

  double total(DateTime desde) => todos()
      .where((g) => g.quando >= desde.millisecondsSinceEpoch)
      .fold(0.0, (a, g) => a + g.valor);

  /// Maior gasto do período, para o resumo falado.
  Gasto? maior(DateTime desde) {
    final l = todos().where((g) => g.quando >= desde.millisecondsSinceEpoch).toList();
    if (l.isEmpty) return null;
    l.sort((a, b) => b.valor.compareTo(a.valor));
    return l.first;
  }

  static String falado(double v) {
    final reais = v.floor();
    final cent = ((v - reais) * 100).round();
    final r = '$reais ${reais == 1 ? 'real' : 'reais'}';
    return cent == 0 ? r : '$r e $cent centavos';
  }
}
