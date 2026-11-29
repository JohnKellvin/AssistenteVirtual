/// Passo a passo de cada serviço. Os sites mudam de tela com frequência:
/// se um botão não existir, procure por "API keys" no painel do serviço.
class GuiaServico {
  final String id;
  final String nome;
  final String tipo; // 'ia' ou 'busca'
  final String url;
  final List<String> passos;
  final String obs;
  final String? comeca;
  final bool recomendado;
  const GuiaServico({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.url,
    required this.passos,
    this.obs = '',
    this.comeca,
    this.recomendado = false,
  });
}

const guias = <GuiaServico>[
  GuiaServico(
    id: 'gemini',
    nome: 'Google Gemini',
    tipo: 'ia',
    url: 'https://aistudio.google.com/apikey',
    recomendado: true,
    comeca: 'AIza',
    passos: [
      'Toque em "Abrir site" e entre com a sua conta Google.',
      'Toque em "Criar chave de API" (Create API key). Se pedir um projeto, escolha o padrão.',
      'Copie a chave que aparecer.',
      'Volte aqui, toque em "Colar" e depois em "Testar".',
    ],
    obs: 'A camada gratuita pode usar o conteúdo das perguntas para melhorar os produtos da Google.',
  ),
  GuiaServico(
    id: 'groq',
    nome: 'Groq',
    tipo: 'ia',
    url: 'https://console.groq.com/keys',
    recomendado: true,
    comeca: 'gsk_',
    passos: [
      'Toque em "Abrir site" e crie a conta (dá para entrar com Google ou e-mail).',
      'Toque em "Create API Key", dê um nome qualquer e confirme.',
      'Copie a chave agora: depois ela não aparece inteira de novo.',
      'Volte aqui, toque em "Colar" e depois em "Testar".',
    ],
    obs: 'É rápida, mas o limite por minuto é baixo.',
  ),
  GuiaServico(
    id: 'mistral',
    nome: 'Mistral',
    tipo: 'ia',
    url: 'https://console.mistral.ai/api-keys',
    passos: [
      'Abra o site, crie a conta e confirme o e-mail.',
      'Se pedir um plano, escolha o gratuito (Experiment). Pode pedir verificação por telefone.',
      'Vá em API Keys e toque em criar uma chave nova.',
      'Copie, volte aqui, toque em "Colar" e depois em "Testar".',
    ],
  ),
  GuiaServico(
    id: 'openrouter',
    nome: 'OpenRouter',
    tipo: 'ia',
    url: 'https://openrouter.ai/keys',
    comeca: 'sk-or-',
    passos: [
      'Abra o site e entre (Google, GitHub ou e-mail).',
      'Toque em "Create Key", dê um nome e confirme.',
      'Copie a chave, volte aqui, toque em "Colar" e depois em "Testar".',
    ],
    obs: 'O app usa um modelo gratuito deles. Sem créditos na conta, o limite por dia é baixo.',
  ),
  GuiaServico(
    id: 'cerebras',
    nome: 'Cerebras',
    tipo: 'ia',
    url: 'https://cloud.cerebras.ai',
    passos: [
      'Abra o site e crie a conta.',
      'No menu, abra "API Keys" e gere uma chave nova.',
      'Copie, volte aqui, toque em "Colar" e depois em "Testar".',
    ],
  ),
  GuiaServico(
    id: 'cohere',
    nome: 'Cohere (chave de teste)',
    tipo: 'ia',
    url: 'https://dashboard.cohere.com/api-keys',
    passos: [
      'Abra o site e crie a conta.',
      'Na página de API Keys já existe uma chave "Trial" (de teste). Copie essa.',
      'Volte aqui, toque em "Colar" e depois em "Testar".',
    ],
    obs: 'A chave de teste tem limite por mês e é só para uso não comercial.',
  ),
  GuiaServico(
    id: 'nvidia',
    nome: 'NVIDIA',
    tipo: 'ia',
    url: 'https://build.nvidia.com',
    comeca: 'nvapi-',
    passos: [
      'Abra o site e crie a conta NVIDIA (pode pedir verificação por telefone).',
      'Abra qualquer modelo de texto e toque em "Get API Key" / "Build with this NIM".',
      'Gere e copie a chave, volte aqui, toque em "Colar" e depois em "Testar".',
    ],
  ),
  GuiaServico(
    id: 'tavily',
    nome: 'Tavily (busca na web)',
    tipo: 'busca',
    url: 'https://app.tavily.com',
    comeca: 'tvly-',
    passos: [
      'Abra o site e crie a conta.',
      'A chave aparece no painel, em "API Keys". Copie.',
      'Volte aqui, toque em "Colar" e depois em "Testar".',
    ],
    obs: 'Cerca de 1.000 buscas grátis por mês.',
  ),
  GuiaServico(
    id: 'serper',
    nome: 'Serper (busca do Google)',
    tipo: 'busca',
    url: 'https://serper.dev',
    passos: [
      'Abra o site e crie a conta.',
      'A chave aparece no painel depois do cadastro. Copie.',
      'Volte aqui, toque em "Colar" e depois em "Testar".',
    ],
    obs: 'Cerca de 2.500 buscas grátis para começar.',
  ),
  GuiaServico(
    id: 'brave',
    nome: 'Brave Search',
    tipo: 'busca',
    url: 'https://brave.com/search/api/',
    passos: [
      'Abra o site e toque em começar (Get started).',
      'O plano gratuito pode pedir um cartão de crédito para cadastro: confira antes de continuar.',
      'Crie um "subscription token", copie, volte aqui e toque em "Colar" e depois em "Testar".',
    ],
    obs: 'Opcional. Sem nenhuma chave de busca, o app usa Wikipedia e DuckDuckGo.',
  ),
];
