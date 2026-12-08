import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'acoes.dart';
import 'capacidades.dart';
import 'despertar.dart';
import 'entendedor.dart';
import 'tutorial.dart';
import 'voz.dart';
import 'cerebro.dart';
import 'esfera.dart';
import 'janela.dart';
import 'memoria.dart';
import 'modelo_local.dart';
import 'versao.dart';
import 'tela_config.dart';

class TelaPrincipal extends StatefulWidget {
  final SharedPreferences prefs;
  const TelaPrincipal({super.key, required this.prefs});

  @override
  State<TelaPrincipal> createState() => _TelaPrincipalState();
}

class _TelaPrincipalState extends State<TelaPrincipal>
    with WidgetsBindingObserver {
  final SpeechToText _ouvido = SpeechToText();
  final FlutterTts _boca = FlutterTts();
  late final Cerebro _cerebro;
  EstadoAssistente _estado = EstadoAssistente.pronto;
  bool _standby = false;
  String _voce = '';
  String _resposta = '';
  String _aviso = '';
  bool _ouvidoPronto = false;
  bool _enviando = false;
  String _indicadorEnviado = '';
  int _falhasVigia = 0;
  Resposta? _pendente; // ação que espera um "sim" do dono
  DateTime? _pendenteDesde;
  bool _acordando = false;

  String get nome => widget.prefs.getString('nome') ?? 'Jarvis';
  String get tratamento => widget.prefs.getString('tratamento') ?? 'Senhor';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cerebro = Cerebro(widget.prefs);
    Janela.ouvir(
      aoAcao: (a) {
        if (a == 'falar') _falarPeloIndicador();
      },
      aoStandby: (v) {
        if (!mounted) return;
        if (v) {
          _ouvido.cancel();
          _boca.stop();
        }
        setState(() {
          _standby = v;
          if (v) _estado = EstadoAssistente.pronto;
        });
        if (v) _vigiar();
      },
      aoEncerrar: () => SystemNavigator.pop(),
    );
    _iniciar();
  }

  // Ao sair do app, ele para de ouvir (nada fica escutando em segundo plano).
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s != AppLifecycleState.resumed) {
      _ouvido.cancel();
      _boca.stop();
      if (mounted && _estado != EstadoAssistente.pronto) {
        setState(() => _estado = EstadoAssistente.pronto);
      }
    } else if (_standby) {
      _vigiar();
    }
  }

  Future<void> _iniciar() async {
    await Memoria(widget.prefs).carregarDoCofre();
    await Capacidades.sincronizar(widget.prefs);
    await Voz.aplicar(_boca, widget.prefs);
    _boca.setCompletionHandler(() {
      if (mounted) setState(() => _estado = EstadoAssistente.pronto);
      if (_standby) _vigiar();
      // Depois de perguntar "Confirma?", já fica ouvindo a resposta.
      if (_pendente != null && !_standby) _comecarAOuvir();
    });
    final mic = await Permission.microphone.request();
    if (mic.isGranted) {
      _ouvidoPronto = await _ouvido.initialize(
        onStatus: (s) {
          // O Android encerra a escuta sozinho depois de uma pausa na fala: é aí que enviamos.
          if ((s == 'done' || s == 'notListening') &&
              _estado == EstadoAssistente.ouvindo) {
            _enviar();
          } else if ((s == 'done' || s == 'notListening') && _standby) {
            Future.delayed(const Duration(milliseconds: 500), _vigiar);
          }
        },
        onError: (e) {
          if (!mounted) return;
          if (_standby) {
            _falhasVigia++;
            if (_falhasVigia < 6) {
              Future.delayed(const Duration(milliseconds: 1500), _vigiar);
            } else {
              setState(() => _aviso =
                  'Não consegui ouvir o chamado. Toque no botão para acordar.');
            }
            return;
          }
          setState(() {
            _aviso = 'Não ouvi nada. Toque e fale de novo.';
            _estado = EstadoAssistente.pronto;
          });
        },
      );
    }
    if (!_ouvidoPronto && mounted) {
      setState(
          () => _aviso = 'Libere o microfone nas configurações do Android.');
    }
    if (mounted && !(widget.prefs.getBool('tutorial_visto') ?? false)) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => Tutorial(prefs: widget.prefs)),
      );
    }
    if (widget.prefs.getString('nome') == null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _abrirConfig());
    }
    // Android 13 ou mais novo: sem esta permissão o indicador não aparece.
    await Permission.notification.request();
    final pendente = await Janela.acaoPendente();
    if (pendente == 'falar') _falarPeloIndicador();
  }

  // Botão "Falar" da notificação: acorda do stand-by ou começa a ouvir.
  Future<void> _falarPeloIndicador() async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    if (_standby) {
      setState(() {
        _standby = false;
        _aviso = '';
        _resposta = '';
      });
      return;
    }
    if (_estado == EstadoAssistente.pronto) await _comecarAOuvir();
  }

  // Mantém a notificação igual ao estado da tela (só envia quando algo muda).
  void _sincronizarIndicador(String rotulo) {
    final ligado = widget.prefs.getBool('janelinha') ?? true;
    final midia = widget.prefs.getBool('indicador_midia') ?? true;
    final chave = '$ligado|$midia|$nome|$rotulo';
    if (chave == _indicadorEnviado) return;
    _indicadorEnviado = chave;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ligado) {
        Janela.mostrar(
          estado: rotulo == 'stand-by' ? 'standby' : rotulo,
          nome: nome,
          midia: midia,
        );
      } else {
        Janela.esconder();
      }
    });
  }

  // Um toque: começa a ouvir. Outro toque durante a escuta: envia na hora.
  // Toque enquanto ele fala ou pensa: interrompe.
  Future<void> _tocar() async {
    if (_standby) {
      await _ouvido.cancel();
      setState(() {
        _standby = false;
        _aviso = '';
        _resposta = '';
      });
      await _boca.speak('Às ordens, $tratamento.');
      return;
    }
    switch (_estado) {
      case EstadoAssistente.pronto:
        await _comecarAOuvir();
        break;
      case EstadoAssistente.ouvindo:
        await _ouvido.stop();
        await _enviar();
        break;
      case EstadoAssistente.falando:
      case EstadoAssistente.pensando:
        await _boca.stop();
        setState(() => _estado = EstadoAssistente.pronto);
        break;
    }
  }

  Future<void> _comecarAOuvir() async {
    if (!_ouvidoPronto) {
      setState(
          () => _aviso = 'Libere o microfone nas configurações do Android.');
      return;
    }
    await _boca.stop();
    await _ouvido.cancel();
    setState(() {
      _estado = EstadoAssistente.ouvindo;
      _voce = '';
      _aviso = '';
      _enviando = false;
    });
    await _ouvido.listen(
      localeId: 'pt_BR',
      onResult: (r) => setState(() => _voce = r.recognizedWords),
      listenFor: const Duration(seconds: 30),
      pauseFor:
          const Duration(seconds: 3), // para sozinho depois de 3 s de silêncio
      listenOptions: SpeechListenOptions(partialResults: true),
    );
  }

  Future<void> _enviar() async {
    if (_enviando) return;
    _enviando = true;
    final texto = _voce.trim();
    if (texto.isEmpty) {
      if (mounted) setState(() => _estado = EstadoAssistente.pronto);
      _enviando = false;
      return;
    }
    await _processar(texto);
    _enviando = false;
  }

  Future<void> _falarResposta(String fala) async {
    if (!mounted) return;
    setState(() {
      _resposta = fala;
      _estado = EstadoAssistente.falando;
    });
    await _boca.speak(fala);
  }

  Future<void> _processar(String texto) async {
    setState(() {
      _estado = EstadoAssistente.pensando;
      _resposta = '';
    });

    // Resposta a um "Confirma?" feito há pouco.
    final pend = _pendente;
    final desde = _pendenteDesde;
    _pendente = null;
    _pendenteDesde = null;
    if (pend != null && desde != null && DateTime.now().difference(desde) < const Duration(seconds: 90)) {
      final t = Entendedor.normalizar(texto);
      if (RegExp(r'^(sim|confirma|confirmo|pode|pode ser|isso|isso mesmo|certo|ok|claro|manda ver|positivo|fechado)\b').hasMatch(t)) {
        final erro = await Acoes.executar(pend.acao!);
        await _falarResposta(erro ?? pend.feito ?? 'Feito, $tratamento.');
        return;
      }
      if (RegExp(r'^(nao|cancela|cancelar|deixa|esquece|nada|negativo|errado)\b').hasMatch(t)) {
        await _falarResposta('Cancelado, $tratamento.');
        return;
      }
      // Qualquer outra coisa é um comando novo: segue normalmente.
    }

    final r = await _cerebro.responder(texto, nome: nome, tratamento: tratamento);
    String fala = r.fala;
    if (r.confirmar && r.acao != null) {
      _pendente = r;
      _pendenteDesde = DateTime.now();
    } else if (r.acao != null) {
      final erro = await Acoes.executar(r.acao!);
      if (erro != null) fala = erro;
    }
    if (!mounted) return;
    setState(() {
      _resposta = fala;
      _estado = EstadoAssistente.falando;
      if (r.dormir) _standby = true;
    });
    await _boca.speak(fala);
  }

  Future<void> _abrirConfig() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TelaConfig(prefs: widget.prefs)),
    );
    await Voz.aplicar(_boca, widget.prefs);
    if (mounted) setState(() => _indicadorEnviado = '');
  }

  // Stand-by com o app aberto: fica ouvindo só o chamado "<nome>, acorde".
  Future<void> _vigiar() async {
    if (!mounted || !_standby || !_ouvidoPronto) return;
    if (!(widget.prefs.getBool('acordar_por_voz') ?? false)) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    if (_ouvido.isListening) return;
    try {
      await _ouvido.listen(
        localeId: 'pt_BR',
        onResult: (r) {
          _falhasVigia = 0;
          if (_standby && Despertar.chamou(r.recognizedWords, nome)) {
            _acordarPorVoz();
          }
        },
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 6),
        listenOptions: SpeechListenOptions(partialResults: true),
      );
    } catch (_) {
      _falhasVigia++;
    }
  }

  Future<void> _acordarPorVoz() async {
    if (!_standby || _acordando) return;
    _acordando = true;
    _falhasVigia = 0;
    try {
      await _ouvido.cancel();
      if (!mounted) return;
      setState(() {
        _standby = false;
        _aviso = '';
        _resposta = '';
        _voce = '';
      });
      await _boca.speak('Às ordens, $tratamento.');
    } finally {
      _acordando = false;
    }
  }

  @override
  void dispose() {
    Janela.esconder();
    WidgetsBinding.instance.removeObserver(this);
    _ouvido.cancel();
    _boca.stop();
    ModeloLocal.liberar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rotulo = _standby
        ? 'stand-by'
        : {
            EstadoAssistente.pronto: 'ativo',
            EstadoAssistente.ouvindo: 'ouvindo',
            EstadoAssistente.pensando: 'pensando',
            EstadoAssistente.falando: 'falando',
          }[_estado]!;
    _sincronizarIndicador(rotulo);
    final textoBotao = _standby
        ? 'toque\npara acordar'
        : _estado == EstadoAssistente.ouvindo
            ? 'toque\npara enviar'
            : _estado == EstadoAssistente.pronto
                ? 'toque\ne fale'
                : 'toque\npara parar';
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              bottom: 280,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 400),
                opacity: _standby ? 0.18 : 1,
                child: Esfera(
                    estado: _standby ? EstadoAssistente.pronto : _estado),
              ),
            ),
            Positioned(
              top: 12,
              left: 20,
              right: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nome.toUpperCase(),
                            style: const TextStyle(
                                letterSpacing: 4, fontWeight: FontWeight.w600)),
                        Text(versaoApp,
                            style: const TextStyle(
                                color: Colors.white30, fontSize: 10)),
                      ]),
                  Row(children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _standby ? Colors.white24 : Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(rotulo, style: const TextStyle(color: Colors.white54)),
                  ]),
                  IconButton(
                      icon: const Icon(Icons.settings, color: Colors.white54),
                      onPressed: _abrirConfig),
                ],
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 150,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_voce.isNotEmpty && !_standby)
                    Text('“$_voce”',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 15)),
                  const SizedBox(height: 10),
                  Text(_standby ? '' : _resposta,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                          height: 1.3)),
                  if (_aviso.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(_aviso,
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 13)),
                    ),
                ],
              ),
            ),
            Positioned(
              bottom: 36,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _tocar,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: _estado == EstadoAssistente.ouvindo ? 110 : 96,
                    height: _estado == EstadoAssistente.ouvindo ? 110 : 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(
                          _estado == EstadoAssistente.ouvindo ? 0.22 : 0.06),
                      border: Border.all(
                          color: _standby ? Colors.white12 : Colors.white24,
                          width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(textoBotao,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
