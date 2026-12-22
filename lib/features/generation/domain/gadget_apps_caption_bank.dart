/// Banco oficial de legendas Gadget Apps (GAT-01…GAT-10).
/// Official Gadget Apps caption bank (GAT-01…GAT-10).
///
/// Pilares: dor real do cliente, dica prática de Inteligência Artificial,
/// orquestração de Inteligência Artificial, processos (antes e depois) e
/// mitos e verdades. O ciclo de entrega aparece só como menção curta e ocasional.
/// Pillars: real client pain, practical AI tip, AI orchestration,
/// processes (before and after), and myths and truths. The delivery cycle
/// appears only as a short, occasional mention.
/// Pilares editoriais GAT (legenda e gancho da arte usam o mesmo pilar).
/// GAT editorial pillars (caption and on-art hook share the same pillar).
enum GatPillar {
  /// Dor real do cliente e como a Inteligência Artificial resolve.
  /// Real client pain and how AI solves it.
  dor('Dor do cliente'),

  /// Dica prática de Inteligência Artificial para gestor/empresa.
  /// Practical AI tip for managers/companies.
  dica('Dica prática de Inteligência Artificial'),

  /// Orquestração de Inteligência Artificial explicada com exemplo.
  /// AI orchestration explained with an example.
  orquestracao('Orquestração de Inteligência Artificial'),

  /// Consultoria de processos: antes e depois.
  /// Process consulting: before and after.
  processos('Processos: antes e depois'),

  /// Mitos e verdades sobre Inteligência Artificial nas empresas.
  /// Myths and truths about AI in companies.
  mitos('Mitos e verdades');

  const GatPillar(this.labelPt);
  final String labelPt;
}

abstract final class GadgetAppsCaptionBank {
  static const siteUrl = 'https://gadgetapps-portal.web.app/';

  static const captions = <String>[
    // GAT-01 — Dor do cliente
    'Sua equipe passa horas copiando dados de um sistema para outro?\n\n'
        'Isso é mais comum do que parece. Planilha que alimenta outra planilha, '
        'e-mail que vira pedido, pedido que alguém digita de novo no sistema. '
        'Cada passo manual é tempo perdido e uma chance a mais de erro.\n\n'
        'A Inteligência Artificial já resolve boa parte disso: lê o e-mail ou o '
        'documento, separa o que importa e lança no lugar certo. A pessoa só '
        'confere o que foge do padrão.\n\n'
        'Na Gadget Apps Technology, começamos entendendo onde o seu time perde '
        'mais tempo. Depois colocamos a Inteligência Artificial para trabalhar '
        'exatamente ali, sem precisar trocar tudo de uma vez.\n\n'
        'Qual tarefa repetitiva mais consome o tempo da sua equipe hoje?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-02 — Dica prática de Inteligência Artificial
    'Dica para gestores: comece a Inteligência Artificial pela tarefa mais chata, '
        'não pela mais bonita.\n\n'
        'Muita empresa começa por um chatbot no site porque chama atenção. Mas o '
        'ganho real costuma estar escondido no dia a dia: resumo de reuniões, '
        'triagem de e-mails, conferência de notas, respostas padrão do atendimento.\n\n'
        'Um teste simples: liste cinco tarefas que a sua equipe repete toda semana. '
        'Marque as que seguem sempre a mesma lógica. Essas são as primeiras '
        'candidatas para a Inteligência Artificial.\n\n'
        'Pequeno, fácil de medir e rápido de testar. É assim que a Inteligência '
        'Artificial ganha a confiança do time.\n\n'
        'Se quiser ajuda para escolher por onde começar, a Gadget Apps Technology '
        'faz esse mapeamento com você.\n\n'
        'E na sua empresa, qual seria a primeira tarefa da lista?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-03 — Orquestração de Inteligência Artificial
    'Ter várias ferramentas de Inteligência Artificial não é o mesmo que usar '
        'Inteligência Artificial bem.\n\n'
        'O marketing usa uma ferramenta, o comercial usa outra, o atendimento usa '
        'uma terceira. Nenhuma conversa com a outra, e o cliente repete a mesma '
        'informação três vezes.\n\n'
        'Orquestrar a Inteligência Artificial é organizar esse time: quem faz o '
        'quê, em que ordem e com quais dados.\n\n'
        'Um exemplo simples: o cliente manda uma mensagem; a Inteligência '
        'Artificial entende o pedido; outra etapa consulta o estoque; o sistema '
        'monta o orçamento; e uma pessoa aprova com um clique. Cada ferramenta '
        'faz a sua parte, e o processo anda sem ninguém digitar nada duas vezes.\n\n'
        'Essa é a consultoria em Orquestração de Inteligência Artificial da '
        'Gadget Apps Technology.\n\n'
        'Quantas ferramentas de Inteligência Artificial a sua empresa usa hoje '
        'sem que uma converse com a outra?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-04 — Processos: antes e depois
    'Automatizar um processo bagunçado só faz a bagunça andar mais rápido.\n\n'
        'Um cenário comum: o pedido chega pelo WhatsApp, alguém anota, passa para '
        'o financeiro, que confere e devolve para o comercial. O cliente espera '
        'dias por um orçamento.\n\n'
        'Depois de organizar: o pedido entra em um único fluxo, os dados são '
        'conferidos automaticamente e o orçamento sai no mesmo dia.\n\n'
        'A diferença não foi só a tecnologia. Foi olhar o processo primeiro: '
        'tirar etapas repetidas, definir quem decide o quê e só então automatizar.\n\n'
        'Na Gadget Apps Technology, a consultoria em Análise de Negócios e '
        'Processos vem antes de qualquer linha de código.\n\n'
        'Qual processo da sua empresa você gostaria de ver no "depois"?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-05 — Mitos e verdades
    'Três frases sobre Inteligência Artificial que todo gestor já ouviu.\n\n'
        'Mito: "Inteligência Artificial é só para empresa grande."\n'
        'Verdade: hoje uma empresa pequena consegue usar Inteligência Artificial '
        'com custo baixo e resultado rápido, desde que comece por um problema claro.\n\n'
        'Mito: "A Inteligência Artificial vai substituir a minha equipe."\n'
        'Verdade: na prática, ela tira o trabalho repetitivo das pessoas e libera '
        'tempo para o que exige conversa, julgamento e decisão.\n\n'
        'Mito: "É só contratar uma ferramenta e pronto."\n'
        'Verdade: sem processo organizado e sem preparar a equipe, a ferramenta '
        'vira mais uma assinatura esquecida.\n\n'
        'A Gadget Apps Technology ajuda empresas de qualquer porte a separar o '
        'que é promessa do que gera resultado.\n\n'
        'Qual desses mitos você já ouviu na sua empresa?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-06 — Dor do cliente
    'O relatório do mês leva uma semana para ficar pronto?\n\n'
        'Quando o gestor recebe os números, a decisão já ficou para trás. E quem '
        'monta o relatório passa dias juntando planilhas em vez de analisar o que '
        'elas mostram.\n\n'
        'Com Inteligência Artificial, os dados podem ser reunidos e resumidos '
        'automaticamente, com alerta quando algo sai do esperado. O time deixa de '
        'montar o relatório e passa a discutir o que fazer com ele.\n\n'
        'A Gadget Apps Technology desenha esse caminho com você: quais números '
        'importam, de onde vêm e quem precisa recebê-los.\n\n'
        'Quanto tempo a sua equipe gasta hoje para fechar os números do mês?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-07 — Dica prática de Inteligência Artificial
    'Peça para a Inteligência Artificial como você explicaria para um funcionário novo.\n\n'
        'Diga o objetivo, dê o contexto, mostre um exemplo do resultado que você '
        'espera e diga o que não pode acontecer.\n\n'
        '"Resuma este contrato" gera um texto genérico.\n'
        '"Resuma este contrato em cinco pontos para o diretor financeiro, '
        'destacando prazos, multas e reajustes" gera algo que dá para usar.\n\n'
        'A qualidade da resposta depende da clareza do pedido. Vale para uma '
        'pessoa e vale para a Inteligência Artificial.\n\n'
        'Na Gadget Apps Technology, preparamos equipes para usar a Inteligência '
        'Artificial no dia a dia com esse tipo de método.\n\n'
        'Qual pedido para a Inteligência Artificial mais te surpreendeu, para o '
        'bem ou para o mal?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-08 — Orquestração de Inteligência Artificial
    'Orquestrar Inteligência Artificial é parecido com organizar a cozinha de um restaurante.\n\n'
        'Cada um tem o seu posto: um prepara, outro cozinha, outro confere antes '
        'de o prato sair. Se todo mundo fizer tudo ao mesmo tempo, o pedido '
        'atrasa e sai errado.\n\n'
        'Com a Inteligência Artificial é igual. Uma ferramenta lê documentos, '
        'outra responde clientes, outra organiza a agenda. Sem um fluxo combinado, '
        'cada uma trabalha sozinha e o resultado não aparece.\n\n'
        'A orquestração define a ordem, as regras e o momento em que uma pessoa '
        'revisa antes da decisão final.\n\n'
        'É isso que a Gadget Apps Technology faz na consultoria em Orquestração '
        'de Inteligência Artificial: fazer as ferramentas trabalharem como um time.\n\n'
        'Na sua empresa, as ferramentas de Inteligência Artificial trabalham '
        'juntas ou cada uma no seu canto?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-09 — Processos: antes e depois (única menção curta ao ciclo)
    'Onde as informações se perdem na sua empresa?\n\n'
        'Um cenário comum em equipes comerciais: cada vendedor tem a própria '
        'planilha de clientes. Ninguém sabe quem já foi atendido, e oportunidades '
        'ficam pelo caminho.\n\n'
        'Depois de organizar: um único fluxo, com a Inteligência Artificial '
        'lembrando o próximo contato e resumindo cada conversa para quem assumir '
        'o cliente.\n\n'
        'O que mudou? Primeiro entendemos como o time realmente trabalha. Depois '
        'desenhamos o processo novo junto com ele. Só então entra a tecnologia.\n\n'
        'Quando é preciso construir uma solução, a Gadget Apps Technology segue '
        'esse mesmo caminho: entender o problema, propor, desenvolver e implantar, '
        'com a equipe junto desde o começo.\n\n'
        'Qual etapa do seu processo comercial mais perde informação hoje?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-10 — Mitos e verdades
    'Mais três frases que travam projetos de Inteligência Artificial.\n\n'
        'Mito: "Precisamos ter todos os dados perfeitos antes de usar Inteligência Artificial."\n'
        'Verdade: dá para começar com o que já existe e melhorar no caminho. '
        'Esperar a perfeição costuma significar nunca começar.\n\n'
        'Mito: "A Inteligência Artificial erra, então não serve para a minha empresa."\n'
        'Verdade: pessoas também erram. Por isso, um bom projeto define onde a '
        'Inteligência Artificial age sozinha e onde uma pessoa confere.\n\n'
        'Mito: "Projeto de Inteligência Artificial leva anos."\n'
        'Verdade: um primeiro resultado pode aparecer em poucas semanas quando o '
        'foco é um problema bem escolhido.\n\n'
        'A Gadget Apps Technology ajuda a sair da dúvida para um primeiro passo '
        'concreto e fácil de medir.\n\n'
        'Qual dúvida sobre Inteligência Artificial ainda trava as decisões na sua empresa?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-11 — Dor do cliente
    'Sua equipe responde as mesmas perguntas todos os dias?\n\n'
        '"Qual o prazo?", "Tem em estoque?", "Como faço para trocar?". Cada '
        'resposta leva poucos minutos, mas somadas ocupam horas da semana, e o '
        'cliente ainda espera na fila.\n\n'
        'A Inteligência Artificial pode responder o que é padrão, usando as '
        'informações da própria empresa, e passar para uma pessoa só o que foge '
        'do comum. O cliente é atendido na hora e a equipe cuida dos casos que '
        'precisam de atenção.\n\n'
        'Na Gadget Apps Technology, começamos levantando quais perguntas se '
        'repetem e quais respostas a empresa já tem prontas.\n\n'
        'Quais perguntas a sua equipe mais responde repetidamente?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-12 — Dica prática de Inteligência Artificial
    'Antes de contratar uma ferramenta de Inteligência Artificial, faça três perguntas.\n\n'
        '1. Qual problema ela resolve, e quanto tempo esse problema custa hoje?\n'
        '2. Quem vai usar no dia a dia, e quem confere o resultado?\n'
        '3. Como vamos saber, em 30 dias, se funcionou?\n\n'
        'Se alguma resposta não estiver clara, a ferramenta pode esperar. '
        'Primeiro vem o problema bem definido; depois, a escolha da tecnologia.\n\n'
        'A Gadget Apps Technology ajuda gestores a responder essas perguntas '
        'antes de investir, para a Inteligência Artificial entrar com objetivo e '
        'com forma de medir.\n\n'
        'Qual dessas perguntas costuma ficar sem resposta na sua empresa?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-13 — Orquestração de Inteligência Artificial
    'Um exemplo de orquestração de Inteligência Artificial no financeiro.\n\n'
        'A nota fiscal chega por e-mail. A Inteligência Artificial lê o documento '
        'e separa os dados. O sistema confere com o pedido de compra. Se estiver '
        'tudo certo, o pagamento é agendado. Se algo não bater, o responsável '
        'recebe um aviso com o motivo.\n\n'
        'Ninguém precisa conferir nota por nota. A equipe só cuida das exceções, '
        'que é onde o olhar de uma pessoa faz diferença.\n\n'
        'Orquestrar é isso: cada ferramenta com sua tarefa, em uma ordem '
        'combinada, e uma pessoa no ponto certo do caminho.\n\n'
        'Essa é a consultoria em Orquestração de Inteligência Artificial da '
        'Gadget Apps Technology.\n\n'
        'Quanto do trabalho do seu financeiro é conferir o que já está certo?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-14 — Processos: antes e depois
    'O cliente reclama duas vezes porque a primeira reclamação se perdeu?\n\n'
        'Um cenário comum no pós-venda: a reclamação chega por telefone, e-mail '
        'e redes sociais, e cada canal é anotado em um lugar diferente. Ninguém '
        'vê o histórico completo.\n\n'
        'Depois de organizar: todos os canais entram em uma fila só, a '
        'Inteligência Artificial separa por assunto e urgência, e o responsável '
        'certo recebe o caso.\n\n'
        'O ponto de virada não foi a ferramenta. Foi combinar antes quem '
        'responde o quê e em quanto tempo. A tecnologia só seguiu esse acordo.\n\n'
        'Na Gadget Apps Technology, a consultoria em Análise de Negócios e '
        'Processos começa exatamente por esse combinado.\n\n'
        'Por quantos canais o seu cliente fala com a empresa hoje, e eles '
        'chegam no mesmo lugar?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',

    // GAT-15 — Mitos e verdades
    'Três ideias sobre Inteligência Artificial que confundem muita empresa.\n\n'
        'Mito: "Inteligência Artificial é assunto só do pessoal de TI."\n'
        'Verdade: quem conhece o processo é quem mais ajuda a Inteligência '
        'Artificial a dar certo.\n\n'
        'Mito: "Se a Inteligência Artificial escreveu, está certo."\n'
        'Verdade: ela pode errar com muita segurança. Informação importante '
        'sempre passa por conferência.\n\n'
        'Mito: "Usar Inteligência Artificial é deixar os dados da empresa expostos."\n'
        'Verdade: o risco aparece quando não há regras. Com ferramentas '
        'adequadas e uma política clara do que pode ou não ser enviado, dá para '
        'usar com segurança.\n\n'
        'A Gadget Apps Technology ajuda a colocar essas regras no papel antes '
        'de a Inteligência Artificial entrar na rotina.\n\n'
        'Qual dessas dúvidas aparece mais na sua empresa?\n\n'
        'Acesse nosso site: $siteUrl\n\n'
        '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',
  ];

  /// Pilar de cada legenda (mesma ordem de [captions]).
  /// Pillar of each caption (same order as [captions]).
  static const captionPillars = <GatPillar>[
    GatPillar.dor,
    GatPillar.dica,
    GatPillar.orquestracao,
    GatPillar.processos,
    GatPillar.mitos,
    GatPillar.dor,
    GatPillar.dica,
    GatPillar.orquestracao,
    GatPillar.processos,
    GatPillar.mitos,
    GatPillar.dor,
    GatPillar.dica,
    GatPillar.orquestracao,
    GatPillar.processos,
    GatPillar.mitos,
  ];

  /// Pilar de cada par tipográfico (mesma ordem de [onArt]).
  /// Pillar of each tipography pair (same order as [onArt]).
  static const onArtPillars = <GatPillar>[
    GatPillar.dor,
    GatPillar.dor,
    GatPillar.dica,
    GatPillar.processos,
    GatPillar.dor,
    GatPillar.orquestracao,
    GatPillar.mitos,
    GatPillar.processos,
    GatPillar.processos,
    GatPillar.orquestracao,
    GatPillar.dica,
    GatPillar.dor,
    GatPillar.mitos,
    GatPillar.mitos,
    GatPillar.dica,
    GatPillar.mitos,
    GatPillar.processos,
    GatPillar.orquestracao,
    GatPillar.orquestracao,
    GatPillar.mitos,
    GatPillar.processos,
    GatPillar.mitos,
    GatPillar.dica,
    GatPillar.dica,
  ];

  /// Cluster semântico/visual de cada par [onArt] (evita cenas/metáforas parecidas seguidas).
  /// Semantic/visual cluster for each [onArt] pair (avoids similar scenes/metaphors in a row).
  static const onArtClusters = <String>[
    'atendimento_perguntas', // 0
    'copia_cola_sistemas', // 1
    'priorizar_dor', // 2
    'fluxo_antes_automacao', // 3
    'relatorio_metricas', // 4
    'orquestracao_time', // 5
    'mito_custo_porte', // 6
    'orcamento_comercial', // 7
    'fluxo_antes_automacao', // 8
    'orquestracao_time', // 9
    'briefing_pedido_claro', // 10
    'relatorio_metricas', // 11
    'mito_substituir_equipe', // 12
    'mito_custo_porte', // 13
    'priorizar_dor', // 14
    'governanca_revisao_humana', // 15
    'orcamento_comercial', // 16
    'governanca_revisao_humana', // 17
    'orquestracao_time', // 18
    'prazo_resultado_rapido', // 19
    'fluxo_antes_automacao', // 20
    'dados_imperfeitos', // 21
    'adocao_operacao', // 22
    'adocao_operacao', // 23
  ];

  /// Tipografia na arte: 24 pares conectados (frase 2 completa a 1; sempre "Inteligência Artificial").
  /// On-art tipography: 24 connected pairs (phrase 2 completes phrase 1; never abbreviate AI as "IA").
  static const onArt = <({String hook, String support})>[
    (hook: 'Mesma pergunta todo dia?', support: 'A Inteligência Artificial responde o padrão.'),
    (hook: 'Copia e cola o dia todo?', support: 'A Inteligência Artificial lança no lugar certo.'),
    (hook: 'Comece pela dor.', support: 'Não pela ferramenta da moda.'),
    (hook: 'Processo primeiro.', support: 'Automação depois.'),
    (hook: 'Relatório de uma semana?', support: 'A Inteligência Artificial resume em minutos.'),
    (hook: 'Ferramentas soltas?', support: 'Orquestre a Inteligência Artificial.'),
    (hook: 'Mito: Inteligência Artificial é cara.', support: 'Verdade: dá para começar pequeno.'),
    (hook: 'Orçamento leva dias?', support: 'Um fluxo único resolve no mesmo dia.'),
    (hook: 'Processo bagunçado?', support: 'Automatizar só acelera a bagunça.'),
    (hook: 'Orquestrar Inteligência Artificial.', support: 'Cada ferramenta no seu posto.'),
    (hook: 'Peça como a um colega novo.', support: 'Objetivo, contexto e exemplo.'),
    (hook: 'Números em cinco planilhas?', support: 'A Inteligência Artificial junta e avisa o que mudou.'),
    (hook: 'Mito: Inteligência Artificial substitui a equipe.', support: 'Verdade: ela tira o repetitivo.'),
    (hook: 'Mito: só para empresa grande.', support: 'Verdade: serve a qualquer porte.'),
    (hook: 'Liste 5 tarefas repetidas.', support: 'Comece a Inteligência Artificial por elas.'),
    (hook: 'A Inteligência Artificial erra?', support: 'Defina onde uma pessoa confere.'),
    (hook: 'Uma planilha por vendedor?', support: 'Um fluxo para o time todo.'),
    (hook: 'Inteligência Artificial com regras claras.', support: 'Uma pessoa revisa a decisão final.'),
    (hook: 'Como numa cozinha.', support: 'Cada ferramenta faz a sua parte.'),
    (hook: 'Primeiro resultado.', support: 'Em semanas, não em anos.'),
    (hook: 'Mapeie antes.', support: 'Automatize com propósito.'),
    (hook: 'Dados perfeitos?', support: 'Comece com o que já existe.'),
    (hook: 'Piloto não é produto.', support: 'Produto roda na operação.'),
    (hook: 'Tecnologia que a equipe usa.', support: 'Adoção vale tanto quanto ferramenta.'),
  ];

  /// Cena elaborada do still/motion por índice tipográfico (24 variantes).
  /// Elaborated still/motion scene by tipography index (24 variants).
  /// Locais visualmente distintos — proibido clonar a mesma war-room em todo post.
  /// Visually distinct rooms — forbidden to clone the same war-room every post.
  static const sceneBodies = <String>[
    'CENA ELABORADA (ÚNICA): sala de go-live — caixas de release no chão, '
        'checklist em tripé, cabo de rede enrolado, monitor com pipeline verde; '
        'câmera baixa. Foguete cobre/laranja no pedestal. Sem mesa war-room genérica.',
    'CENA ELABORADA (ÚNICA): NOC / torre de ops à noite — parede de monitores '
        'em curva, headset no gancho, runbook aberto no colo; luz fria azulada '
        'só no fundo. Foguete no rack. NÃO usar mesa de discovery.',
    'CENA ELABORADA (ÚNICA): discovery em mesa REDONDA de vidro — sticky notes '
        'de dor, whiteboard “problema → hipótese”, café; vista de cima diagonal. '
        'Foguete na lateral. NÃO repetir desk reto com dual monitor.',
    'CENA ELABORADA (ÚNICA): corredor de kanban em parede de vidro — cartões '
        'grandes, pessoa de costas no fundo desfocado; câmera lateral. Foguete '
        'no peitoril. Sem mesa cheia de sticky notes genéricos.',
    'CENA ELABORADA (ÚNICA): sala de diretoria com TV 85" de roadmap + maquete '
        '3D na mesa de reunião longa; luz de janela. Foguete no centro da mesa '
        'executiva. Sem war-room escura.',
    'CENA ELABORADA (ÚNICA): central de atendimento clara — três estações com '
        'headset, tablet e notebook, cada tela com um ícone diferente ligado às '
        'outras por linhas de luz no ar (sem texto legível); vista ampla. '
        'Foguete no centro da bancada. Sem desk único.',
    'CENA ELABORADA (ÚNICA): data-center aisle — racks, LEDs, técnico com tablet; '
        'profundidade de corredor. Foguete no carrinho de ferramentas. Sem office desk.',
    'CENA ELABORADA (ÚNICA): lounge de proposta comercial — sofá, TV com '
        'arquitetura, pasta de contrato na mesa baixa; luz quente. Foguete na '
        'mesa de centro. Sem monitores dual clássicos.',
    'CENA ELABORADA (ÚNICA): parede de mapeamento de processo floor-to-ceiling — '
        'setas grandes, papel craft; câmera contrapicado. Foguete no chão junto '
        'à parede. Sem desk war-room.',
    'CENA ELABORADA (ÚNICA): hub de orquestração — anel de telas suspensas '
        '(sem texto legível), piso escuro reflexivo; luz volumétrica. Foguete '
        'no pedestal central. Sem sticky notes.',
    'CENA ELABORADA (ÚNICA): mesa de analista à beira da janela — relatório '
        'impresso A3, lupa, protótipo no laptop; luz de manhã. Foguete ao lado '
        'do trackpad. Ângulo único (não clonar post anterior).',
    'CENA ELABORADA (ÚNICA): galeria de métricas — três painéis LED na parede, '
        'checklist no atril; câmera traveling curto. Foguete refletido no vidro. '
        'Sem mesa bagunçada genérica.',
    'CENA ELABORADA (ÚNICA): workshop B2B em sala de treinamento — flipchart '
        'gigante, cadeiras em U, laptop no púlpito; luz fluorescente suave. '
        'Foguete no púlpito. Sem war-room noturna.',
    'CENA ELABORADA (ÚNICA): loft startup diurno — planta alta, sofá, um iMac '
        'único, luz de janela ampla; composição aberta. Foguete no dock. '
        'HARD FAIL se parecer a mesa escura de outro post.',
    'CENA ELABORADA (ÚNICA): estúdio de arquitetura — TV com planta baixa, '
        'caderno de roadmap aberto em cavalete, régua e canetas; luz lateral. '
        'Foguete no suporte baixo. Não reciclar war-room.',
    'CENA ELABORADA (ÚNICA): mesa híbrida split — metade slides impressos, '
        'metade IDE borrada; divisória de vidro no meio; dois ângulos de luz. '
        'Foguete na linha divisória. Visual distinto de desk único.',
    'CENA ELABORADA (ÚNICA): sala de planejamento de sprint — parede de vidro '
        'com colunas de backlog em cartões grandes, relógio de parede, laptop '
        'aberto no piso de madeira; luz lateral de fim de tarde. Foguete sobre '
        'um banco baixo. Sem mesa war-room.',
    'CENA ELABORADA (ÚNICA): sala de comitê de governança — mesa oval clara, '
        'tablets com painel de indicadores (sem texto legível), cadeiras em '
        'círculo, planta grande; luz difusa de teto. Foguete no centro da mesa. '
        'Sem monitores duplos.',
    'CENA ELABORADA (ÚNICA): bancada de entrega com quatro estações marcadas '
        'por placas de cor (sem texto legível), um profissional diferente em '
        'cada uma; vista lateral longa. Foguete na primeira estação. Sem desk único.',
    'CENA ELABORADA (ÚNICA): linha do tempo física no piso de um galpão claro — '
        'fita colorida marcando marcos, caixas de equipamento e um rack pequeno '
        'no fim; câmera baixa seguindo a linha. Foguete no marco final. '
        'Sem escritório fechado.',
    'CENA ELABORADA (ÚNICA): mesa de mapeamento com fluxograma impresso gigante '
        'e canetas coloridas, fita no piso, esteira leve ao fundo; luz de galpão. '
        'Foguete na ponta do fluxograma. Sem sticky notes genéricos.',
    'CENA ELABORADA (ÚNICA): sala de reunião com cliente — apresentação '
        'projetada com gráficos de barra (sem texto legível), pasta de proposta '
        'e calculadora na mesa, café; luz de janela. Foguete ao lado da pasta. '
        'Sem war-room.',
    'CENA ELABORADA (ÚNICA): bancada de protótipo à esquerda e sala de operação '
        'em funcionamento à direita, vidro no meio; câmera atravessa o vidro. '
        'Foguete na divisória. Sem desk único.',
    'CENA ELABORADA (ÚNICA): sala de treinamento de equipe — pessoas em '
        'semicírculo com tablets, instrutor ao fundo desfocado, plantas, luz '
        'natural. Foguete na mesa do instrutor. Sem war-room noturna.',
  ];

  /// Abertura falável da narração (alinhada ao par tipográfico).
  /// Speakable narration opening (aligned to the tipography pair).
  static const narrationOpenings = <String>[
    'Sua equipe responde a mesma pergunta todo dia? A Inteligência Artificial responde o que é padrão.',
    'Sua equipe copia e cola dados o dia todo? A Inteligência Artificial lança tudo no lugar certo.',
    'Comece a Inteligência Artificial pela dor do negócio, não pela ferramenta da moda.',
    'Primeiro organize o processo. Depois automatize.',
    'O relatório do mês leva uma semana? Com Inteligência Artificial, sai resumido em minutos.',
    'Várias ferramentas de Inteligência Artificial soltas? Faça todas trabalharem como um time.',
    'Mito: Inteligência Artificial é cara. Verdade: dá para começar pequeno e medir o resultado.',
    'O orçamento leva dias? Um fluxo único resolve no mesmo dia.',
    'Automatizar um processo bagunçado só faz a bagunça andar mais rápido.',
    'Orquestrar Inteligência Artificial é colocar cada ferramenta no seu posto.',
    'Peça para a Inteligência Artificial como pediria a um colega novo: objetivo, contexto e exemplo.',
    'Números espalhados em cinco planilhas? A Inteligência Artificial junta tudo e avisa o que mudou.',
    'Mito: a Inteligência Artificial substitui a equipe. Verdade: ela tira o trabalho repetitivo.',
    'Mito: Inteligência Artificial é só para empresa grande. Verdade: serve a qualquer porte.',
    'Liste cinco tarefas que a equipe repete toda semana. Comece a Inteligência Artificial por elas.',
    'A Inteligência Artificial erra? Pessoas também. Defina onde uma pessoa confere.',
    'Cada vendedor com a própria planilha? Um fluxo único organiza o time todo.',
    'Inteligência Artificial com regras claras: uma pessoa revisa a decisão final.',
    'Como numa cozinha de restaurante: cada ferramenta faz a sua parte.',
    'Um primeiro resultado com Inteligência Artificial aparece em semanas, não em anos.',
    'Mapeie o processo antes. Depois automatize com propósito.',
    'Não espere ter dados perfeitos. Comece com o que já existe.',
    'Piloto não é produto. Produto é o que roda na operação.',
    'Tecnologia que a equipe usa: adoção vale tanto quanto a ferramenta.',
  ];

  /// Índice tipográfico (gancho + cena + narração) — 24 slots.
  /// Tipography index (hook + scene + narration) — 24 slots.
  static int indexFor({int? seed}) {
    final s = seed ?? DateTime.now().microsecondsSinceEpoch;
    return s.abs() % onArt.length;
  }

  /// Cena elaborada do still alinhada ao índice do banco.
  /// Elaborated still scene aligned to the bank index.
  static String sceneBodyForIndex(int index) {
    final i = index.abs() % sceneBodies.length;
    return sceneBodies[i];
  }

  /// Narração curta alinhada ao mesmo índice.
  /// Short narration aligned to the same index.
  static String narrationForIndex(int index) {
    final i = index.abs() % narrationOpenings.length;
    return '${narrationOpenings[i]} '
        'Consultoria em processos e orquestração de Inteligência Artificial. '
        'Gadget Apps.';
  }

  /// Pilar do gancho da arte (null se o gancho não for do banco).
  /// Pillar of the on-art hook (null when the hook is not from the bank).
  static GatPillar? pillarForHook(String hook) {
    final h = hook.trim();
    if (h.isEmpty) return null;
    final i = onArt.indexWhere((p) => p.hook == h);
    return i < 0 ? null : onArtPillars[i];
  }

  /// Escolhe legenda longa; com gancho do banco, sorteia dentro do mesmo pilar.
  /// Picks a long caption; with a bank hook, draws within the same pillar.
  static String pick({DateTime? now, int? seed, String hook = ''}) {
    final s = (seed ?? (now ?? DateTime.now()).microsecondsSinceEpoch).abs();
    final pillar = pillarForHook(hook);
    if (pillar == null) return captions[s % captions.length];
    final pool = [
      for (var i = 0; i < captions.length; i++)
        if (captionPillars[i] == pillar) captions[i],
    ];
    return pool[s % pool.length];
  }

  /// Par gancho/suporte do slot tipográfico (24).
  /// Hook/support pair from the tipography slot (24).
  static ({String hook, String support}) pickOnArt({int? seed}) {
    return onArt[indexFor(seed: seed)];
  }

  /// Resumo de estilo para prompts de geração (não é a legenda final).
  /// Style summary for generation prompts (not the final caption).
  static const styleGuidePt =
      'Legendas GAT oficiais: gancho forte na 1ª linha (pergunta de dor, dica, '
      'mito ou comparação simples); 2–4 parágrafos curtos em linguagem clara '
      'para gestores, num destes pilares: dor real do cliente e como a Inteligência '
      'Artificial resolve; dica prática de Inteligência Artificial; orquestração de '
      'Inteligência Artificial explicada com exemplo; processo antes e depois; mitos '
      'e verdades sobre Inteligência Artificial nas empresas. '
      'PROIBIDO escrever a sigla "IA" ou "IAs": escrever sempre "Inteligência Artificial" por extenso. '
      'Ciclo análise→proposta→desenvolvimento→implantação só como menção curta '
      'e rara, nunca como tema. Fecha com pergunta que convide a comentar; '
      'CTA com site; sem assinatura CEO por padrão; tipografia on-art = 24 '
      'pares conectados (frase 2 completa a 1).';
}
