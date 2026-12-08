import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tela_chaves.dart';

/// Três telas curtas na primeira abertura (e em Configurações > Rever tutorial).
class Tutorial extends StatefulWidget {
  final SharedPreferences prefs;
  const Tutorial({super.key, required this.prefs});

  @override
  State<Tutorial> createState() => _TutorialState();
}

class _TutorialState extends State<Tutorial> {
  final _pagina = PageController();
  int _atual = 0;

  Future<void> _fim() async {
    await widget.prefs.setBool('tutorial_visto', true);
    if (mounted) Navigator.of(context).pop();
  }

  Widget _tela(IconData icone, String titulo, List<Widget> corpo) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 48, 28, 12),
        child: ListView(
          children: [
            Icon(icone, size: 56, color: Colors.white70),
            const SizedBox(height: 24),
            Text(titulo, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            ...corpo,
          ],
        ),
      );

  Widget _texto(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(t, style: const TextStyle(fontSize: 16, height: 1.45, color: Colors.white70)),
      );

  Widget _exemplo(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('•  ', style: TextStyle(color: Colors.white54)),
          Expanded(child: Text('“$t”', style: const TextStyle(fontSize: 15, height: 1.35))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final ultima = _atual == 2;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _fim();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: _fim, child: const Text('Pular')),
              ),
              Expanded(
                child: PageView(
                  controller: _pagina,
                  onPageChanged: (i) => setState(() => _atual = i),
                  children: [
                    _tela(Icons.graphic_eq, 'Seu assistente de voz', [
                      _texto('Eu abro aplicativos, marco alarmes e compromissos, crio lembretes, anoto gastos, digo a previsão do tempo e respondo perguntas.'),
                      _texto('Tudo por voz, e boa parte funciona sem internet.'),
                    ]),
                    _tela(Icons.touch_app_outlined, 'Como falar comigo', [
                      _texto('Toque no botão e fale. Quando você parar de falar, eu envio sozinho.'),
                      _exemplo('Alarme às sete e meia'),
                      _exemplo('Marca dentista amanhã às 3 da tarde'),
                      _exemplo('Me lembra de ligar para o João às 15'),
                      _exemplo('Gastei trinta reais no mercado'),
                      _exemplo('Previsão do tempo'),
                      const SizedBox(height: 8),
                      _texto('Antes de marcar, eu repito o que entendi e pergunto "Confirma?". Responda sim ou não.'),
                    ]),
                    _tela(Icons.vpn_key_outlined, 'Para responder perguntas', [
                      _texto('Alarme, timer, agenda, lembretes, gastos e tempo funcionam sem chave.'),
                      _texto('Para conversar e pesquisar, eu preciso de uma chave gratuita de IA. O guia leva você passo a passo, começando pelo Gemini ou pelo Groq.'),
                      const SizedBox(height: 8),
                      FilledButton.tonal(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => TelaChaves(prefs: widget.prefs)),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Colocar a chave agora'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _texto('Você também pode fazer isso depois, em Configurações > Chaves de integração.'),
                    ]),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      margin: const EdgeInsets.all(4),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _atual ? Colors.white : Colors.white24,
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 12, 28, 24),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: ultima
                        ? _fim
                        : () => _pagina.nextPage(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                            ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(ultima ? 'Começar' : 'Próximo'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pagina.dispose();
    super.dispose();
  }
}
