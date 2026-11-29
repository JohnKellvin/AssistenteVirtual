import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'armazenamento_chaves.dart';
import 'diagnostico_modelo.dart';
import 'guia_chaves.dart';
import 'modelo_local.dart';
import 'provedores.dart';

/// Todas as chaves e o guia de como consegui-las, numa tela só.
class TelaChaves extends StatefulWidget {
  final SharedPreferences prefs;
  const TelaChaves({super.key, required this.prefs});

  @override
  State<TelaChaves> createState() => _TelaChavesState();
}

class _TelaChavesState extends State<TelaChaves> {
  final Map<String, TextEditingController> _c = {};
  final Set<String> _salvas = {};
  final Set<String> _remover = {};
  final Map<String, bool> _mostrar = {};
  final Map<String, String> _teste = {};
  final Map<String, bool> _testeOk = {};
  final Set<String> _testando = {};
  bool _carregado = false;
  bool _salvando = false;
  int _tentativasSair = 0;
  String? _erro;

  bool _modeloOk = false;
  int? _progresso;
  String _msgModelo = '';
  bool _tokenOk = false;
  bool _testandoToken = false;

  @override
  void initState() {
    super.initState();
    for (final id in ArmazenamentoChaves.ids) {
      _c[id] = TextEditingController();
    }
    ModeloLocal.instalado(widget.prefs).then((v) {
      if (mounted) setState(() => _modeloOk = v);
    });
    _carregar();
  }

  Future<void> _carregar() async {
    final salvas = <String>{};
    for (final id in ArmazenamentoChaves.ids) {
      if (await ArmazenamentoChaves.ler(id, prefs: widget.prefs) != null) {
        salvas.add(id);
      }
    }
    if (!mounted) return;
    setState(() {
      _salvas
        ..clear()
        ..addAll(salvas);
      _carregado = true;
      if (ArmazenamentoChaves.falhaMigracao) {
        _erro = 'O Android não conseguiu proteger todas as chaves antigas. Tente salvar de novo.';
      }
    });
  }

  Future<void> _salvar() async {
    if (!_carregado || _salvando) return;
    setState(() => _salvando = true);
    try {
      for (final id in ArmazenamentoChaves.ids) {
        final v = _c[id]!.text.trim();
        if (v.isNotEmpty) {
          await ArmazenamentoChaves.salvar(id, v, prefs: widget.prefs);
        } else if (_remover.contains(id)) {
          await ArmazenamentoChaves.apagar(id, prefs: widget.prefs);
        }
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = 'Não consegui proteger uma das chaves. Confira o bloqueio do aparelho e tente de novo.';
          _salvando = false;
        });
      }
    }
  }

  Future<void> _abrirSite(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) setState(() => _erro = 'Não consegui abrir o site. Endereço: $url');
    }
  }

  Future<void> _colar(String id) async {
    final d = await Clipboard.getData('text/plain');
    final t = d?.text?.trim() ?? '';
    if (!mounted) return;
    if (t.isEmpty) {
      setState(() => _teste[id] = 'A área de transferência está vazia. Copie a chave primeiro.');
      _testeOk[id] = false;
      return;
    }
    setState(() {
      _c[id]!.text = t;
      _remover.remove(id);
      _teste.remove(id);
    });
  }

  Future<String?> _chaveDe(String id) async {
    final d = _c[id]!.text.trim();
    if (d.isNotEmpty) return d;
    if (_remover.contains(id)) return null;
    return ArmazenamentoChaves.ler(id, prefs: widget.prefs);
  }

  Future<void> _testar(GuiaServico g) async {
    final chave = await _chaveDe(g.id);
    if (!mounted) return;
    if (chave == null) {
      setState(() {
        _teste[g.id] = 'Cole a chave antes de testar.';
        _testeOk[g.id] = false;
      });
      return;
    }
    setState(() => _testando.add(g.id));
    final nucleo = NucleoPesquisa(widget.prefs);
    final (ok, msg) = g.tipo == 'ia'
        ? await nucleo.testarIA(provedoresIA.firstWhere((p) => p.id == g.id), chave)
        : await nucleo.testarBusca(g.id, chave);
    if (!mounted) return;
    setState(() {
      _testando.remove(g.id);
      _teste[g.id] = msg;
      _testeOk[g.id] = ok;
    });
  }

  Future<void> _limpar(String id, String nome) async {
    final salva = _salvas.contains(id);
    if (salva) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Apagar chave salva?'),
          content: Text('A chave de $nome será removida deste aparelho.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Apagar')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() {
      _c[id]!.clear();
      if (salva) _remover.add(id);
      _teste.remove(id);
    });
  }

  // ---------------------------------------------------------- modelo offline
  Future<void> _testarToken() async {
    final token = await _chaveDe('huggingface');
    if (!mounted) return;
    if (token == null) {
      setState(() {
        _msgModelo = 'Cole o token do Hugging Face antes de testar.';
        _tokenOk = false;
      });
      return;
    }
    setState(() => _testandoToken = true);
    final r = await DiagnosticoModelo.testar(token);
    if (!mounted) return;
    setState(() {
      _testandoToken = false;
      _tokenOk = r.ok;
      _msgModelo = r.mensagem;
    });
  }

  Future<void> _baixar() async {
    if (!_carregado || _progresso != null) return;
    try {
      final digitado = _c['huggingface']!.text.trim();
      if (digitado.isNotEmpty) {
        await ArmazenamentoChaves.salvar('huggingface', digitado, prefs: widget.prefs);
        _c['huggingface']!.clear();
        _salvas.add('huggingface');
      }
      final token = _remover.contains('huggingface')
          ? null
          : await ArmazenamentoChaves.ler('huggingface', prefs: widget.prefs);
      if (token == null) {
        setState(() => _msgModelo = 'Cole o token do Hugging Face antes de baixar.');
        return;
      }
      setState(() {
        _progresso = 0;
        _msgModelo = '';
      });
      final erro = await ModeloLocal.baixar(widget.prefs, token, (p) {
        if (mounted) setState(() => _progresso = p);
      });
      if (!mounted) return;
      final ok = await ModeloLocal.instalado(widget.prefs);
      setState(() {
        _progresso = null;
        _modeloOk = ok;
        _msgModelo = erro ?? 'Modelo instalado. Ele já responde sem internet.';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _progresso = null;
          _msgModelo = 'Não consegui proteger o token neste aparelho. Confira o bloqueio e tente de novo.';
        });
      }
    }
  }

  // ------------------------------------------------------------------- UI
  Widget _campoChave(String id, String nome, {String? comeca}) {
    final salva = _salvas.contains(id) && !_remover.contains(id);
    return TextField(
      controller: _c[id],
      obscureText: !(_mostrar[id] ?? false),
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.visiblePassword,
      enabled: _carregado && !_salvando,
      onChanged: (v) {
        if (v.isNotEmpty && _remover.contains(id)) setState(() => _remover.remove(id));
      },
      decoration: InputDecoration(
        labelText: 'Chave de $nome',
        helperText: salva
            ? 'Já salva com proteção. Deixe vazio para manter.'
            : (comeca == null ? 'Cole a chave aqui.' : 'Costuma começar com $comeca.'),
        helperMaxLines: 2,
        border: const OutlineInputBorder(),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Mostrar ou ocultar',
              onPressed: () => setState(() => _mostrar[id] = !(_mostrar[id] ?? false)),
              icon: Icon((_mostrar[id] ?? false) ? Icons.visibility_off : Icons.visibility),
            ),
            IconButton(
              tooltip: 'Limpar ou apagar',
              onPressed: (!salva && _c[id]!.text.isEmpty) ? null : () => _limpar(id, nome),
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passos(List<String> passos) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < passos.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('${i + 1}. ${passos[i]}', style: const TextStyle(height: 1.35)),
            ),
        ],
      );

  Widget _cartao(GuiaServico g) {
    final salva = _salvas.contains(g.id) && !_remover.contains(g.id);
    final msg = _teste[g.id];
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Row(
        children: [
          Flexible(child: Text(g.nome)),
          if (g.recomendado)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Chip(
                label: Text('comece por aqui', style: TextStyle(fontSize: 11)),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
      subtitle: Text(
        salva ? 'Chave salva' : 'Sem chave',
        style: TextStyle(color: salva ? Colors.greenAccent : Colors.white54, fontSize: 12),
      ),
      children: [
        _passos(g.passos),
        if (g.obs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(g.obs, style: const TextStyle(color: Colors.white60, fontSize: 12)),
          ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _abrirSite(g.url),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Abrir site'),
            ),
            OutlinedButton.icon(
              onPressed: () => _colar(g.id),
              icon: const Icon(Icons.content_paste, size: 18),
              label: const Text('Colar'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _campoChave(g.id, g.nome, comeca: g.comeca),
        const SizedBox(height: 8),
        FilledButton.tonal(
          onPressed: _testando.contains(g.id) ? null : () => _testar(g),
          child: Text(_testando.contains(g.id) ? 'Testando…' : 'Testar chave'),
        ),
        if (msg != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              msg,
              style: TextStyle(color: (_testeOk[g.id] ?? false) ? Colors.greenAccent : Colors.amberAccent),
            ),
          ),
      ],
    );
  }

  Widget _titulo(String t, [String? sub]) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            if (sub != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(sub, style: const TextStyle(color: Colors.white54, fontSize: 13)),
              ),
          ],
        ),
      );

  Widget _cartaoModelo() {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: const Text('Modelo offline (Hugging Face)'),
      subtitle: Text(
        _modeloOk ? 'Modelo instalado' : 'Não instalado',
        style: TextStyle(color: _modeloOk ? Colors.greenAccent : Colors.white54, fontSize: 12),
      ),
      children: [
        const Text(
          'O Gemma 3 (1 bilhão de parâmetros, cerca de 584 MB) baixa uma vez e depois responde sem internet. '
          'O Gemma é protegido: é preciso conta, aceitar a licença e um token de leitura, todos gratuitos.',
          style: TextStyle(color: Colors.white60, fontSize: 13, height: 1.35),
        ),
        const SizedBox(height: 12),
        _passos(const [
          'Crie uma conta gratuita no Hugging Face.',
          'Abra a página do modelo, entre com ESSA mesma conta e aceite a licença (botão "Acknowledge license" ou "Agree and access repository").',
          'Crie um token do tipo Read (leitura): Settings > Access Tokens > Create new token > Read.',
          'Cole o token abaixo (ele começa com hf_) e toque em "Testar token". Erro 403 quer dizer que o passo 2 não foi concluído.',
          'Com Wi-Fi e uns 600 MB livres, toque em "Baixar modelo offline".',
        ]),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            OutlinedButton(onPressed: () => _abrirSite(DiagnosticoModelo.paginaCadastro), child: const Text('1. Abrir cadastro')),
            OutlinedButton(onPressed: () => _abrirSite(DiagnosticoModelo.paginaModelo), child: const Text('2. Página do modelo')),
            OutlinedButton(onPressed: () => _abrirSite(DiagnosticoModelo.paginaTokens), child: const Text('3. Criar token')),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _colar('huggingface'),
          icon: const Icon(Icons.content_paste, size: 18),
          label: const Text('Colar token'),
        ),
        const SizedBox(height: 8),
        _campoChave('huggingface', 'Hugging Face', comeca: 'hf_'),
        const SizedBox(height: 8),
        FilledButton.tonal(
          onPressed: _testandoToken ? null : _testarToken,
          child: Text(_testandoToken ? 'Testando…' : 'Testar token'),
        ),
        const SizedBox(height: 8),
        if (_progresso != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LinearProgressIndicator(value: (_progresso! / 100).clamp(0.0, 1.0)),
          ),
        FilledButton(
          onPressed: (!_carregado || _salvando || _progresso != null) ? null : _baixar,
          child: Text(_modeloOk ? 'Baixar de novo o modelo offline' : 'Baixar modelo offline'),
        ),
        if (_msgModelo.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _msgModelo,
              style: TextStyle(color: _tokenOk || _modeloOk ? Colors.greenAccent : Colors.amberAccent),
            ),
          ),
        if (ModeloLocal.ultimoErro.isNotEmpty && _progresso == null && !_modeloOk)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SelectableText(
              'Detalhe técnico: ${ModeloLocal.ultimoErro}',
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        _tentativasSair++;
        if (!_carregado || _tentativasSair > 1) {
          Navigator.of(context).pop();
          return;
        }
        await _salvar();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Chaves de integração'), backgroundColor: Colors.black),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Para responder perguntas livres o app usa IAs gratuitas da internet. '
              'Você só precisa de UMA chave para começar: faça primeiro a do Gemini ou a do Groq, que são as mais simples. '
              'As chaves ficam protegidas neste aparelho e são salvas ao sair desta tela.',
              style: TextStyle(color: Colors.white70, height: 1.4),
            ),
            if (!_carregado)
              const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
            if (_erro != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_erro!, style: const TextStyle(color: Colors.amberAccent)),
              ),
            _titulo('IAs gratuitas', 'Se uma atingir o limite, o app usa a próxima da fila.'),
            for (final g in guias.where((g) => g.tipo == 'ia')) _cartao(g),
            _titulo('Buscadores (opcional)', 'Sem chave, o app usa Wikipedia e DuckDuckGo, que respondem menos.'),
            for (final g in guias.where((g) => g.tipo == 'busca')) _cartao(g),
            _titulo('Modelo offline'),
            _cartaoModelo(),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _salvando ? null : _salvar,
              child: const Padding(padding: EdgeInsets.all(12), child: Text('Salvar')),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }
}
