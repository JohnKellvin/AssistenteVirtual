import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Resultado de uma checagem do token e da licença do modelo offline.
class ResultadoToken {
  final bool ok;
  final String mensagem;
  const ResultadoToken(this.ok, this.mensagem);
}

/// Descobre, antes de baixar, por que o Hugging Face recusaria o download.
/// Não baixa o modelo: só pede o cabeçalho do arquivo (poucos bytes).
class DiagnosticoModelo {
  static const repositorio = 'litert-community/Gemma3-1B-IT';
  static const arquivo = 'Gemma3-1B-IT_multi-prefill-seq_q4_ekv4096.litertlm';
  static const urlArquivo =
      'https://huggingface.co/$repositorio/resolve/main/$arquivo';
  static const paginaModelo = 'https://huggingface.co/$repositorio';
  static const paginaTokens = 'https://huggingface.co/settings/tokens';
  static const paginaCadastro = 'https://huggingface.co/join';

  /// Passo a passo: 1) token válido; 2) licença aceita (arquivo acessível).
  static Future<ResultadoToken> testar(String token) async {
    final t = token.trim();
    if (t.isEmpty) {
      return const ResultadoToken(false, 'Cole o token antes de testar.');
    }
    if (!t.startsWith('hf_')) {
      return const ResultadoToken(false,
          'Isso não parece um token do Hugging Face. Ele começa com "hf_". Confira se você copiou o token inteiro, sem espaços.');
    }
    try {
      final quem = await http.get(
        Uri.parse('https://huggingface.co/api/whoami-v2'),
        headers: {'Authorization': 'Bearer $t'},
      ).timeout(const Duration(seconds: 12));
      if (quem.statusCode == 401) {
        return const ResultadoToken(false,
            'O Hugging Face não reconheceu este token (erro 401). Ele pode ter sido apagado ou copiado errado. Crie outro em Settings > Access Tokens.');
      }
      if (quem.statusCode != 200) {
        return ResultadoToken(false,
            'O Hugging Face respondeu com erro ${quem.statusCode} ao checar o token. Tente de novo em alguns minutos.');
      }
      var usuario = '';
      try {
        final d = jsonDecode(utf8.decode(quem.bodyBytes));
        usuario = '${d['name'] ?? ''}';
      } catch (_) {}

      // Pede só o primeiro byte do arquivo: se a licença não foi aceita, vem 403.
      final r = await http.get(
        Uri.parse(urlArquivo),
        headers: {'Authorization': 'Bearer $t', 'Range': 'bytes=0-0'},
      ).timeout(const Duration(seconds: 20));
      final nome = usuario.isEmpty ? '' : ' (conta $usuario)';
      if (r.statusCode == 200 || r.statusCode == 206) {
        return ResultadoToken(true,
            'Token válido$nome e licença aceita. Pode baixar o modelo.');
      }
      if (r.statusCode == 401) {
        return const ResultadoToken(false,
            'O token foi aceito pela conta, mas o arquivo recusou o acesso (401). Crie um token novo do tipo "Read" (leitura).');
      }
      if (r.statusCode == 403) {
        return ResultadoToken(false,
            'Token válido$nome, mas a licença do Gemma ainda não foi aceita para esta conta (erro 403). Abra a página do modelo, entre com a mesma conta do token e toque em "Acknowledge license". Depois teste de novo.');
      }
      if (r.statusCode == 404) {
        return const ResultadoToken(false,
            'O arquivo do modelo não foi encontrado (erro 404). O repositório pode ter mudado de nome: avise quem mantém o app.');
      }
      return ResultadoToken(false,
          'O Hugging Face respondeu com o erro ${r.statusCode} ao checar o arquivo.');
    } on TimeoutException {
      return const ResultadoToken(false,
          'O Hugging Face demorou demais para responder. Confira a conexão e tente de novo.');
    } on SocketException {
      return const ResultadoToken(false,
          'Sem conexão com o Hugging Face. Conecte-se ao Wi-Fi e tente de novo.');
    } catch (e) {
      return ResultadoToken(false, 'Falha ao testar: ${e.runtimeType}.');
    }
  }
}
