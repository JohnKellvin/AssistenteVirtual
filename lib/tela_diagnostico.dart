import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'armazenamento_chaves.dart';
import 'guia_chaves.dart';
import 'memoria.dart';
import 'modelo_local.dart';
import 'provedores.dart';
import 'versao.dart';
import 'voz.dart';

class _Linha {
  final String titulo;
  final bool? ok; // null = só informação
  final String detalhe;
  const _Linha(this.titulo, this.ok, this.detalhe);
}

/// Mostra o que está funcionando e o que não está, e gera um relatório para copiar.
/// O relatório nunca inclui chaves nem o conteúdo das suas conversas.
class TelaDiagnostico extends StatefulWidget {
  final SharedPreferences prefs;
  const TelaDiagnostico({super.key, required this.prefs});

  @override
  State<TelaDiagnostico> createState() => _TelaDiagnosticoState();
}

class _TelaDiagnosticoState extends State<TelaDiagnostico> {
  final List<_Linha> _linhas = [];
  final List<_Linha> _testes = [];
  bool _rodando = true;
  bool _testando = false;
  String _msg = '';

  @override
  void initState() {
    super.initState();
    _rodar();
  }

  Future<void> _rodar() async {
    final p = widget.prefs;
    final l = <_Linha>[];
    l.add(_Linha('Versão', null, versaoApp));

    final mic = await Permission.microphone.status;
    l.add(_Linha('Microfone', mic.isGranted,
        mic.isGranted ? 'Permitido.' : 'Sem permissão. Libere em Configurações do Android > Apps > este app.'));

    var voz = false;
    try {
      voz = await SpeechToText().initialize();
    } catch (_) {}
    l.add(_Linha('Reconhecimento de voz', voz,
        voz ? 'Disponível.' : 'Indisponível. Instale ou atualize o app "Google" e o serviço de fala do Android.'));

    final vozes = await Voz.listar(FlutterTts());
    l.add(_Linha('Voz de resposta', vozes.isNotEmpty,
        vozes.isNotEmpty ? '${vozes.length} voz(es) em português.' : 'Nenhuma voz em português instalada.'));

    var net = false;
    try {
      final r = await InternetAddress.lookup('example.com').timeout(const Duration(seconds: 4));
      net = r.isNotEmpty;
    } catch (_) {}
    l.add(_Linha('Internet', net, net ? 'Conectado.' : 'Sem conexão. Só o que funciona offline vai responder.'));

    final notif = await Permission.notification.status;
    l.add(_Linha('Notificações', notif.isGranted,
        notif.isGranted ? 'Permitidas (indicador e lembretes).' : 'Sem permissão: o indicador e os lembretes não aparecem.'));

    final agenda = await Permission.calendar.status;
    l.add(_Linha('Agenda', agenda.isGranted,
        agenda.isGranted ? 'Permitida.' : 'Sem permissão: ele abre a agenda preenchida em vez de gravar direto.'));

    final salvas = <String>[];
    for (final g in guias.where((g) => g.tipo == 'ia')) {
      if (await ArmazenamentoChaves.ler(g.id, prefs: p) != null) salvas.add(g.nome);
    }
    l.add(_Linha('Chaves de IA', salvas.isNotEmpty,
        salvas.isEmpty ? 'Nenhuma salva. Veja Configurações > Chaves de integração.' : '${salvas.length} salva(s): ${salvas.join(', ')}.'));

    final modelo = await ModeloLocal.instalado(p);
    l.add(_Linha('Modelo offline', modelo, modelo ? 'Instalado.' : 'Não instalado.'));

    final cofre = (p.getString(Memoria.chaveCofre) ?? '').isNotEmpty;
    l.add(_Linha('Obsidian', null, cofre ? 'Cofre conectado.' : 'Não conectado.'));

    l.add(_Linha('Confirmar antes de marcar', null, (p.getBool('confirmar_antes') ?? true) ? 'Ligado.' : 'Desligado.'));
    l.add(_Linha('Indicador de ativo', null, (p.getBool('janelinha') ?? true) ? 'Ligado.' : 'Desligado.'));
    l.add(_Linha('Acordar chamando o nome', null, (p.getBool('acordar_por_voz') ?? false) ? 'Ligado.' : 'Desligado.'));

    final erro = p.getString('ultimo_erro') ?? '';
    l.add(_Linha('Último erro de resposta', erro.isEmpty ? true : null, erro.isEmpty ? 'Nenhum.' : erro));

    if (!mounted) return;
    setState(() {
      _linhas
        ..clear()
        ..addAll(l);
      _rodando = false;
    });
  }

  Future<void> _testarChaves() async {
    setState(() {
      _testando = true;
      _testes.clear();
    });
    final nucleo = NucleoPesquisa(widget.prefs);
    final res = <_Linha>[];
    for (final g in guias) {
      final k = await ArmazenamentoChaves.ler(g.id, prefs: widget.prefs);
      if (k == null) continue;
      final (ok, msg) = g.tipo == 'ia'
          ? await nucleo.testarIA(provedoresIA.firstWhere((x) => x.id == g.id), k)
          : await nucleo.testarBusca(g.id, k);
      res.add(_Linha(g.nome, ok, msg));
      if (!mounted) return;
      setState(() {
        _testes
          ..clear()
          ..addAll(res);
      });
    }
    if (!mounted) return;
    setState(() {
      _testando = false;
      if (res.isEmpty) _msg = 'Não há chaves salvas para testar.';
    });
  }

  Future<void> _copiar() async {
    final b = StringBuffer('Relatório do assistente ($versaoApp)\n');
    for (final l in _linhas) {
      final s = l.ok == null ? '-' : (l.ok! ? 'OK' : 'PROBLEMA');
      b.writeln('[$s] ${l.titulo}: ${l.detalhe}');
    }
    for (final l in _testes) {
      b.writeln('[${l.ok == true ? 'OK' : 'PROBLEMA'}] Teste ${l.titulo}: ${l.detalhe}');
    }
    await Clipboard.setData(ClipboardData(text: b.toString()));
    if (mounted) setState(() => _msg = 'Relatório copiado. Cole na conversa para pedir ajuda.');
  }

  Widget _tile(_Linha l) {
    final icone = l.ok == null
        ? const Icon(Icons.info_outline, color: Colors.white54)
        : l.ok!
            ? const Icon(Icons.check_circle, color: Colors.greenAccent)
            : const Icon(Icons.error_outline, color: Colors.amberAccent);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: icone,
      title: Text(l.titulo),
      subtitle: Text(l.detalhe),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnóstico'), backgroundColor: Colors.black),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_rodando) const LinearProgressIndicator(),
          for (final l in _linhas) _tile(l),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: _testando ? null : _testarChaves,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_testando ? 'Testando chaves…' : 'Testar chaves salvas'),
            ),
          ),
          for (final l in _testes) _tile(l),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _rodando ? null : _copiar,
            icon: const Icon(Icons.copy),
            label: const Padding(padding: EdgeInsets.all(12), child: Text('Copiar relatório')),
          ),
          if (_msg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_msg, style: const TextStyle(color: Colors.white60)),
            ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _rodando
                ? null
                : () {
                    setState(() {
                      _rodando = true;
                      _msg = '';
                    });
                    _rodar();
                  },
            child: const Padding(padding: EdgeInsets.all(12), child: Text('Rodar de novo')),
          ),
        ],
      ),
    );
  }
}
