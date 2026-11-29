import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Modelo de linguagem que roda dentro do celular, sem internet.
/// Gemma 3 de 1 bilhão de parâmetros, versão compactada (cerca de 584 MB).
/// O download é feito uma vez, com internet, e só quando o dono pedir.
class ModeloLocal {
  static const _urlModelo =
      'https://huggingface.co/litert-community/Gemma3-1B-IT/resolve/d448835d84411a08f577e25f3afebe528402d73b/Gemma3-1B-IT_multi-prefill-seq_q4_ekv4096.litertlm';

  static bool _iniciado = false;

  /// Texto técnico do último erro de download, para mostrar na tela.
  static String ultimoErro = '';
  static InferenceModel? _modelo;

  /// Chamar uma vez no começo do app.
  static Future<void> iniciar() async {
    if (_iniciado) return;
    await FlutterEdgeAi.initialize(inferenceEngines: const [LiteRtLmEngine()]);
    _iniciado = true;
  }

  static Future<bool> instalado(SharedPreferences prefs) async =>
      prefs.getBool('modelo_local_ok') ?? false;

  /// Baixa e instala o modelo. [progresso] recebe de 0 a 100.
  /// O Gemma 3 é um modelo "protegido": é preciso uma conta gratuita no Hugging Face,
  /// aceitar a licença do Gemma e criar um token de leitura.
  static Future<String?> baixar(
    SharedPreferences prefs,
    String token,
    void Function(int) progresso,
  ) async {
    ultimoErro = '';
    final tokenLimpo = token.trim();
    if (tokenLimpo.isEmpty) {
      return 'Cole o token de leitura do Hugging Face antes de baixar o modelo.';
    }
    try {
      await iniciar();
      await FlutterEdgeAi.installModel(
        modelType: ModelType.gemmaIt,
        fileType: ModelFileType.litertlm,
      )
          .fromNetwork(_urlModelo, token: tokenLimpo)
          .withProgress((p) => progresso(p.round()))
          .install();
      await prefs.setBool('modelo_local_ok', true);
      return null;
    } catch (e) {
      final bruto = e.toString();
      final seguro = bruto
          .replaceAll(tokenLimpo, '[TOKEN OCULTO]')
          .replaceAll(RegExp(r'hf_[A-Za-z0-9_-]+'), '[TOKEN OCULTO]');
      final detalhe = bruto.toLowerCase();
      // Guarda o diagnóstico para a tela, removendo qualquer token que a biblioteca inclua no erro.
      ultimoErro = seguro.length > 400 ? seguro.substring(0, 400) : seguro;
      if (detalhe.contains('403') || detalhe.contains('forbidden')) {
        return 'Erro 403: o Hugging Face recusou o arquivo. A causa mais comum é não ter aceito a licença do Gemma com a MESMA conta do token. Use "Testar token" e siga o guia.';
      }
      if (detalhe.contains('401') || detalhe.contains('unauthorized')) {
        return 'Erro 401: o token não foi aceito. Crie um token do tipo Read (leitura) e cole inteiro, começando com hf_.';
      }
      if (detalhe.contains('404') || detalhe.contains('not found')) {
        return 'Erro 404: o arquivo do modelo não foi encontrado. Atualize o app e tente novamente.';
      }
      if (detalhe.contains('space') ||
          detalhe.contains('storage') ||
          detalhe.contains('enospc')) {
        return 'Não há espaço suficiente. O modelo precisa de uns 600 MB livres.';
      }
      if (detalhe.contains('socketexception') ||
          detalhe.contains('connection') ||
          detalhe.contains('network') ||
          detalhe.contains('timeout')) {
        return 'A conexão caiu durante o download. Conecte-se a um Wi-Fi estável e tente de novo.';
      }
      return 'O download falhou por um motivo que o app não reconheceu. Toque em "Testar token" para descobrir se é o token ou a licença. Detalhe técnico abaixo.';
    }
  }

  static Future<InferenceModel> _carregar(SharedPreferences prefs) async {
    await iniciar();
    // Limite de memória pensado em celular de 4 GB: contexto curto, CPU.
    return _modelo ??= await FlutterEdgeAi.getActiveModel(
      maxTokens: 1024,
      preferredBackend: PreferredBackend.cpu,
    );
  }

  /// Responde offline. Devolve null se o modelo não está instalado ou deu erro.
  static Future<String?> responder(
    SharedPreferences prefs, {
    required String sistema,
    required String pergunta,
  }) async {
    if (!await instalado(prefs)) return null;
    try {
      final modelo = await _carregar(prefs);
      final chat = await modelo.openChat(systemInstruction: sistema);
      try {
        await chat.addQueryChunk(Message.text(text: pergunta, isUser: true));
        final r = await chat.generateChatResponse();
        final texto = (r is TextResponse) ? r.token : r.toString();
        return texto.trim().isEmpty ? null : texto.trim();
      } finally {
        await chat.close();
      }
    } catch (_) {
      _modelo = null;
      return null;
    }
  }

  static Future<void> liberar() async {
    try {
      await _modelo?.close();
    } catch (_) {}
    _modelo = null;
  }
}
