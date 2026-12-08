# Assistente para Android, beta 3.3

Assistente de voz em Flutter para Android: esfera, voz em português, janelinha flutuante,
stand-by, memória, pesquisa pela internet e modelo offline dentro do celular.
Nome do assistente e tratamento ("Senhor") configuráveis.

## Novidades da beta 3.3

- **Leitor de horários refeito**: entende "às 7 e meia", "meio-dia", "meia-noite", "quinze para as três",
  "três menos quinze", "15h30", "da manhã/tarde/noite", "daqui a duas horas", "em meia hora",
  "dia 20 de dezembro", "20/12", dias da semana e "semana que vem". Se o horário de hoje já passou, ele usa
  amanhã e avisa; se você disse "hoje" e já passou, ele pede outro horário. Se a frase começar com o nome do
  assistente ("Sexta-feira, marca..."), o nome é ignorado, para não virar dia da semana.
- **Confirmação antes de marcar**: antes de gravar alarme, lembrete ou compromisso, ele repete ("Dentista,
  amanhã às 15 horas. Confirma?") e espera "sim". Já fica ouvindo a resposta. "Não" cancela. Dá para desligar em
  Configurações.
- **IA como intérprete (só com internet e chave)**: se as regras não entenderem a data ou a hora, a IA converte
  a frase em JSON e o app confere cada valor antes de usar. A frase vai para a IA que responder.
- **Lembretes por voz**: "me lembra de ligar para o João às 15" cria uma notificação na hora, mesmo com o app
  fechado. Se o celular reiniciar, os lembretes pendentes são reagendados. Precisa das notificações liberadas.
- **Alarme em data distante**: o alarme do relógio só toca no próximo horário. Acima de 24 horas, o app avisa e
  usa uma notificação.
- **Tela de diagnóstico** (Configurações > Ajuda): mostra microfone, reconhecimento de voz, vozes, internet,
  notificações, agenda, chaves, modelo offline e o último erro, testa as chaves salvas e copia um relatório
  (sem chaves) para colar numa conversa de ajuda.
- **Tutorial** de três telas na primeira abertura, que também abre em Configurações > Rever o tutorial.
- **Respostas das IAs mais firmes**: temperatura menor, o que reduz invenção.
- **Testes automáticos**: o GitHub roda mais de 60 casos de horário, duração e título (`test/entendedor_test.dart`).
  Esses testes nunca rodaram antes, então nesta primeira rodada NÃO bloqueiam o APK. Depois de uma execução verde,
  apague a linha `continue-on-error: true` do passo "Rodar testes do leitor de horários" em
  `.github/workflows/apk.yml`: aí uma falha nos testes impede o APK.

## Novidades da beta 3.2

- **Chaves de integração**: as chaves de IA, de busca e o token do Hugging Face saíram da tela principal de
  Configurações e ficam numa tela só. Cada serviço tem um guia passo a passo, botão para abrir o site certo,
  botão para colar da área de transferência e botão "Testar chave", que diz na hora se funcionou.
  Comece pelo Gemini ou pelo Groq: basta uma chave para o app responder.
- **Modelo offline com diagnóstico**: o guia leva da conta no Hugging Face até o token. "Testar token" confere,
  antes de baixar, se o token é válido e se a licença do Gemma foi aceita (o erro 403 quase sempre é isso). Se o
  download falhar, o app mostra o motivo real (licença, token, espaço ou conexão) e o detalhe técnico.
- **Previsão do tempo**: "previsão do tempo", "vai chover amanhã", "tempo em Recife". Usa o Open-Meteo,
  sem chave, e precisa de internet. Defina a sua cidade em Configurações.
- **Agenda**: "o que tenho hoje / amanhã / na semana" lê os compromissos do celular. "Marca dentista amanhã às 15"
  agora grava direto na agenda (com permissão de agenda). Sem permissão, abre a agenda preenchida.
- **Gastos por voz**: "gastei trinta reais no mercado", "quanto gastei esta semana", "apaga o último gasto".
  Ficam só neste aparelho, sem criptografia, e não passam pela IA. O app não lê banco nem SMS.
- Ficaram de fora: modo silêncio, vozes novas de fora, ler e-mails e silêncio quando o chefe ligar.
- O guia das chaves depende dos sites dos serviços, que mudam de tela. Se um botão não existir, procure por
  "API keys" no painel.

## Novidades da beta 3.1

- **Nota "Assistente - O que eu faço" no Obsidian**: com o cofre conectado, o app grava uma nota com o que
  o assistente faz e não faz na versão instalada, mais o histórico de versões. Ela é reescrita a cada versão
  nova (não edite). Se já existir uma nota com esse nome que não é do app, ela é preservada. O mesmo texto
  orienta a IA a não prometer o que o app não cumpre, e "o que você sabe fazer?" é respondido sem internet.
- **Escolha da voz**: em Configurações, escolha entre as vozes em português instaladas no Android, ajuste
  velocidade e tom e toque em "Ouvir amostra". Para mais opções, instale vozes em Texto para fala, no Android.
- **Acordar chamando o nome** (opcional, desligado por padrão): em stand-by, com o app aberto, ele fica ouvindo
  "Bia, acorde" (com o nome que você escolheu; vale também desperte, ative e volte) e acorda sozinho.
  Gasta bateria, o Android pode tocar um bipe a cada reinício da escuta, e o áudio passa pelo reconhecimento de
  voz do Android (do Google, a menos que o pacote offline esteja instalado). Não funciona com o app fechado
  nem com a tela apagada.

## Novidades da beta 3

- O indicador de ativo agora é uma notificação estilo player de mídia (no lugar da bolinha sobre outros apps).
- Notas do Obsidian como base de conhecimento (opcional): o app procura trechos nas suas notas .md,
  só leitura, e os usa nas respostas. Fica desligado até você ligar em Configurações. Atenção: os trechos
  vão para a IA que responder, inclusive as da internet.
- As configurações são salvas ao sair da tela (seta ou gesto de voltar). Se o salvamento falhar,
  voltar de novo sai mesmo assim.
- Nome do app: **Assistente**. O assistente usa o nome que você escolher no app, na notificação e nas respostas.
  O Android não deixa trocar o nome do ícone principal na hora; em Configurações há o botão
  "Criar ícone na tela inicial com esse nome", que pede ao Android um atalho com o nome atual.

## 1. Gerar e baixar o APK

1. Cada envio para a branch `main` inicia o fluxo **Gerar APK**.
2. Para baixar um build de teste, abra **Actions**, selecione a execução e baixe `jarvis-apk` em **Artifacts**.
3. Depois que a compilação passar, envie a tag `v3.3.0-beta.1` para publicar a versão Beta 3.3:

   ```bash
   git tag v3.3.0-beta.1
   git push origin v3.3.0-beta.1
   ```

   O fluxo compila o APK e o anexa à pré-release **Assistente Beta 3.3** em **Releases**.
4. Instale o `app-release.apk` (o Android pode pedir para liberar fontes desconhecidas).

Se a compilação falhar, abra o passo que ficou vermelho e envie o texto do erro.

## 2. Primeira abertura

1. Escolha o nome do assistente e como ele te chama.
2. Libere o microfone e a permissão de notificações (para o indicador).
3. Para funcionar sem internet, baixe o pacote de português do reconhecimento de voz:
   Configurações do Android > Aplicativos > Google > Reconhecimento de fala offline.

## 3. Como usar

- **Um toque** no botão: começa a ouvir. Depois de 3 s de silêncio ele envia sozinho.
  Outro toque durante a escuta envia na hora. Toque enquanto ele fala ou pensa: ele para.
- **Stand-by**: diga "stand-by" ou "pode parar". A esfera apaga. Toque no botão para acordar.
- **Indicador de ativo**: uma notificação fixa com o nome do assistente, no estilo de um player de mídia
  (cartão com a esfera, título e botões **Falar**, **Stand-by** e **Encerrar**). Em stand-by ela fica cinza,
  com **Acordar**. Em alguns celulares (como Samsung com One UI 8) o sistema também mostra um chip na barra
  de status; isso depende do aparelho e não dá para garantir. Se o botão Falar não abrir o app, toque no cartão.
  Em Configurações dá para trocar para uma notificação simples.
- O stand-by só escuta o chamado pelo nome se você ligar essa opção, e apenas com o app aberto. Com o app fechado
  ou a tela apagada ele não escuta (o Android só permite isso com escuta contínua, que gasta bateria).

## 4. O que ele faz

**Sem internet (por regras, rápido):** alarme, timer, calendário, que horas são, abrir qualquer app
instalado (Play Store, APK ou modificado, pelo nome), abrir configurações (Wi-Fi, Bluetooth, brilho,
bateria, som...), rota no mapa.
Exemplos: "alarme às sete e meia", "timer de cinco minutos", "marca dentista amanhã às 15",
"abre o YouTube", "abre as configurações do Wi-Fi", "como chego em Copacabana".

**Memória (só no aparelho):** "lembra que eu moro em Salvador", "o que você sabe", "esquece Salvador",
"esquece tudo", "conversa nova". Ele também segue o fio das últimas 8 trocas.

Se quiser usar o Obsidian, abra Configurações > Obsidian como memória e escolha a pasta do cofre.
O app cria a nota `Assistente - Memoria.md` com o perfil, fatos lembrados e conversa recente, importa
esses dados ao abrir e continua com a cópia local se a pasta ficar indisponível. As chaves de API ficam
nas configurações do app, fora da nota.

**Perguntas livres com internet:** em Configurações > Chaves de integração, siga o guia e cole a chave de uma ou mais IAs. Ele tenta na ordem
e, se uma falhar, usa a próxima: Gemini (aistudio.google.com), Groq (console.groq.com), Mistral,
OpenRouter, Cerebras, Cohere, NVIDIA. A disponibilidade de planos grátis e modelos muda com o tempo.
Buscadores opcionais: Tavily, Serper, Brave. Sem chave de busca, ele usa Wikipedia e DuckDuckGo,
que respondem menos.

**Perguntas livres sem internet:** modelo Gemma 3 de 1 bilhão de parâmetros dentro do celular
(cerca de 584 MB). Em Configurações > Chaves de integração > Modelo offline, cole um token do Hugging Face e toque em baixar.
O Gemma é um modelo protegido: crie conta grátis em huggingface.co, aceite a licença em
huggingface.co/litert-community/Gemma3-1B-IT e crie um token de leitura.
No A17 de 4 GB de RAM, a resposta pode levar vários segundos e ele erra mais que as IAs da internet.
O token do Hugging Face é diferente das chaves das IAs online. A licença do Gemma precisa ser aceita
na página do modelo antes do download. Se uma chave online falhar, o app informa se ela foi recusada,
se o limite acabou ou se o serviço/modelo está indisponível.

## 5. Avisos

- Limites e modelos das camadas gratuitas mudam. Se um provedor parar, o nome do modelo fica em
  `lib/provedores.dart`.
- Confira o plano antes de usar uma chave: provedores podem mudar limites e cobrar quando a conta
  tem faturamento ativado. Algumas camadas gratuitas usam o conteúdo para melhorar os produtos; não
  envie informações pessoais nas perguntas pela internet.
- As chaves ficam criptografadas no armazenamento protegido do Android. Na primeira abertura, as
  chaves salvas por versões antigas são migradas automaticamente. Ao abrir Configurações, os campos
  ficam vazios: deixar vazio mantém a chave; a lixeira apaga a chave depois de tocar em Salvar.
- O app não inclui suas chaves no código nem no ZIP. Ainda assim, um app móvel que chama APIs
  diretamente não consegue esconder totalmente uma chave de alguém com controle avançado do aparelho.
  Use chaves suas, com limites e restrições ativados; não publique APKs que contenham suas chaves.
- A pergunta enviada pela internet vai ao provedor da chave usada. A memória fica no aparelho ou na pasta Obsidian que
  você escolheu; se essa pasta sincronizar com outros dispositivos, as notas também podem ser enviadas.
  Não coloque chaves de API no cofre e não deixe o celular destravado com outras pessoas.
- Pacotes de IA local mudam de API com frequência. Se o passo do modelo local der erro de compilação,
  o problema provavelmente está em `lib/modelo_local.dart`: me mande o erro.

## 6. O que fica para a próxima versão

- Mexer dentro de outros apps (tocar botões) exige o serviço de acessibilidade.
- Versão para computador, com o Claude Code como núcleo.
