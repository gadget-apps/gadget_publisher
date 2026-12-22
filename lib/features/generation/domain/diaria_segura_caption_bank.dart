/// Banco oficial de legendas DiáriaSegura (DS-01…DS-15) — curiosidades úteis.
/// Official DiáriaSegura caption bank (DS-01…DS-15) — useful curiosities.
///
/// Tom: prático e azul — curiosidade (o quê + por quê) → dica → benefício → marca.
/// Tone: practical blue — curiosity (what + why) → tip → benefit → brand.
/// Contextos editoriais DiáriaSegura (rodízio semanal em ordem fixa).
/// DiáriaSegura editorial contexts (weekly fixed-order rotation).
enum DsgTopic {
  /// Curiosidade prática de limpeza doméstica.
  /// Practical domestic cleaning curiosity.
  curiosidade('Curiosidade de limpeza'),

  /// Agenda, rotina e controle de recebimentos.
  /// Schedule, routine and payment tracking.
  organizacao('Organização e recebimentos'),

  /// Alinhamento, transparência e respeito com a cliente.
  /// Alignment, transparency and respect with the client.
  cliente('Relação com a cliente'),

  /// Saúde, EPI, ventilação e segurança na faxina.
  /// Health, PPE, ventilation and cleaning safety.
  seguranca('Segurança na limpeza');

  const DsgTopic(this.labelPt);
  final String labelPt;
}

abstract final class DiariaSeguraCaptionBank {
  static const captions = <String>[
    // DS-01 — ordem de limpeza
    'Limpar de cima para baixo não é frescura — é física.\n\n'
        'Poeira e respingos caem. Se você começar pelo chão, limpa duas vezes. '
        'Teto/ventilador → móveis altos → bancadas → por último o piso. '
        'Uma sequência só; menos retrabalho; casa pronta mais rápido.\n\n'
        'Combine com a cliente o que entra na diária e o que fica para outro dia. '
        'Clareza evita “achismo” na hora de cobrar e de entregar.\n\n'
        'Na DiáriaSegura, a rotina da diarista ganha método: agenda, clientes e '
        'recebimentos no mesmo lugar — sem bagunça no bolso nem na cabeça.\n\n'
        'DiáriaSegura — clareza no bolso de quem trabalha com diárias.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #Organizacao',

    // DS-02 — pano úmido vs seco
    'Pano seco espalha poeira; pano levemente úmido segura.\n\n'
        'Em móveis e prateleiras, um pano só umedecido (não encharcado) prende a '
        'sujeira em vez de jogar no ar. Troque o lado do pano com frequência — '
        'pano sujo só empurra a sujeira de um canto para o outro.\n\n'
        'Para eletrônicos e madeira clara, menos água ainda: quase seco, movimento '
        'suave, sem produtos abrasivos sem combinado com a casa.\n\n'
        'Pequeno ajuste, resultado visível — e menos tempo “limpando de novo”.\n\n'
        'DiáriaSegura — método simples, casa em ordem.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #DicasDeLimpeza',

    // DS-03 — banheiro primeiro ou por último
    'Banheiro no começo da diária libera o resto do ritmo.\n\n'
        'Enquanto produtos de sanitário agem (se a casa usar), você organiza '
        'quartos e cozinha. Depois volta só para o enxágue e o brilho final. '
        'Evita cruzar caminho sujo com área já limpa.\n\n'
        'Separe panos: um só para banheiro, outro para cozinha/área seca. '
        'Essa regra sozinha já reduz contaminação cruzada no dia a dia.\n\n'
        'Método claro = diária mais previsível para você e para quem contrata.\n\n'
        'DiáriaSegura — organização que protege o seu tempo.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #Banheiro',

    // DS-04 — vinagre e bicarbonato
    'Vinagre e bicarbonato ajudam — mas não resolvem tudo sozinhos.\n\n'
        'São ótimos em cheiro de geladeira, box com sabão leve e destapar '
        'lentamente a pia com cuidado. Não substituem produtos certos em '
        'pedra sensível, inox específico ou manchas antigas sem teste.\n\n'
        'Regra de ouro: teste num cantinho, pergunte o que a casa já usa, '
        'e anote o que funcionou. Improviso sem combinado vira prejuízo.\n\n'
        'Curiosidade útil vira rotina quando vira combinado — não achismo.\n\n'
        'DiáriaSegura — clareza prática para quem vive de diária.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #DicasCaseiras',

    // DS-05 — microfibra
    'Microfibra limpa melhor com menos produto — se estiver limpa.\n\n'
        'Fibra suja risca e espalha gordura. Lave as flanelas com frequência, '
        'separe cores (banheiro x cozinha) e não misture com amaciante em excesso '
        '(reduz a aderência da fibra).\n\n'
        'Um jogo de panos em bom estado rende mais que produto caro em pano velho.\n\n'
        'Ferramenta certa + hábito simples = menos esforço no mesmo tempo de diária.\n\n'
        'DiáriaSegura — método no dia a dia, bolso no controle.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #Organizacao',

    // DS-06 — agenda e recebimento
    'Diária sem agenda vira “combinado de cabeça” — e dinheiro esquecido.\n\n'
        'Anote cliente, dia, valor e se já recebeu. Confirme o próximo encaixe '
        'antes de sair. Um lembrete no fim da semana evita buraco no mês.\n\n'
        'Clareza com a cliente (o que entra na diária, o que é extra) protege '
        'os dois lados e reduz conversa difícil na porta.\n\n'
        'Organizar a casa dos outros começa organizando a sua rotina de trabalho.\n\n'
        'DiáriaSegura — agenda, clientes e recebimentos no mesmo lugar.\n\n'
        '#DiariaSegura #Diarista #Organizacao #Recebimentos',

    // DS-07 — chão por último
    'Chão por último: o truque que parece óbvio e muita gente pula.\n\n'
        'Depois de mexer em móveis, prateleiras e banheiro, sempre sobra resíduo '
        'no piso. Se passar o chão no meio, você suja de novo. Feche a diária '
        'com aspirar/varrer e só então o úmido — caminho de saída limpo.\n\n'
        'Deixe o balde e os produtos já separados para não cruzar área limpa '
        'carregando material sujo.\n\n'
        'Ordem certa economiza minutos que, no mês, viram diária a mais de paz.\n\n'
        'DiáriaSegura — prática que cabe na sua rotina.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #Produtividade',

    // DS-08 — respeito ao espaço
    'Limpar bem também é não mexer no que não foi pedido.\n\n'
        'Guardar “do seu jeito” sem combinado vira reclamação. Pergunte onde '
        'fica cada coisa, fotografe a organização se a cliente autorizar, e '
        'devolva objetos ao lugar. Confiança vale mais que brilho extra num '
        'canto que ninguém pediu.\n\n'
        'Curiosidade profissional: casas felizes com a diarista repetem a '
        'contratação — e indicam. Método + respeito = agenda cheia com menos atrito.\n\n'
        'DiáriaSegura — clareza no trabalho e no bolso.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #Profissionalismo',

    // DS-09 — valor combinado antes
    'Valor da diária se combina antes, não na porta.\n\n'
        'Defina o valor e o que ele inclui antes do dia marcado. Passar roupa, '
        'limpar a geladeira por dentro ou lavar janelas por fora são extras: '
        'tenha um preço separado para cada um.\n\n'
        'Confirme tudo por mensagem. Fica registrado para você e para a cliente, '
        'e ninguém precisa lembrar "de cabeça" o que foi combinado.\n\n'
        'Combinado claro evita conversa difícil na hora de receber.\n\n'
        'DiáriaSegura — agenda, clientes e recebimentos no mesmo lugar.\n\n'
        '#DiariaSegura #Diarista #Organizacao #Recebimentos',

    // DS-10 — fechar a semana
    'Fechar a semana leva cinco minutos e evita surpresa no fim do mês.\n\n'
        'Na sexta, confira três coisas: quem já pagou, quem ficou devendo e '
        'quais diárias da próxima semana estão confirmadas.\n\n'
        'Diária que ficou para "depois eu te pago" e não foi anotada costuma '
        'ser esquecida. Um olhar rápido por semana mostra o buraco antes que ele '
        'cresça.\n\n'
        'Organizar o próprio dinheiro também é parte do trabalho.\n\n'
        'DiáriaSegura — clareza no bolso de quem trabalha com diárias.\n\n'
        '#DiariaSegura #Diarista #Organizacao #Recebimentos',

    // DS-11 — avise o que encontrou quebrado
    'Chegou e encontrou algo quebrado ou manchado? Avise antes de começar.\n\n'
        'Uma mensagem curta para a cliente ("o vaso da sala já estava trincado") '
        'protege você de ser culpada por algo que já estava assim. Se a cliente '
        'autorizar, mande uma foto junto.\n\n'
        'Fazer isso no começo da diária é muito mais fácil do que explicar no '
        'final.\n\n'
        'Transparência constrói confiança, e confiança traz indicação.\n\n'
        'DiáriaSegura — clareza no trabalho e no bolso.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #Profissionalismo',

    // DS-12 — primeira diária na casa nova
    'Cliente nova? Cinco minutos de conversa antes de começar valem a diária inteira.\n\n'
        'Pergunte o que é prioridade, quais produtos a casa usa, onde ficam as '
        'coisas e o que não pode ser mexido. Peça para mostrar os cômodos.\n\n'
        'Essa conversa evita retrabalho, evita produto errado em superfície '
        'sensível e mostra à cliente que você trabalha com método.\n\n'
        'Primeira impressão boa vira contratação repetida.\n\n'
        'DiáriaSegura — método no dia a dia, bolso no controle.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #Profissionalismo',

    // DS-13 — não misturar produtos
    'Água sanitária não se mistura com outros produtos. Nunca.\n\n'
        'Misturar água sanitária com produtos à base de amônia ou com ácidos '
        'libera gases que irritam olhos, nariz e pulmões, mesmo em pouca '
        'quantidade.\n\n'
        'Use um produto por vez, enxágue bem antes de passar outro e mantenha a '
        'janela aberta. Cheiro forte não é sinal de limpeza melhor.\n\n'
        'Cuidar da própria saúde é o que garante a diária de amanhã.\n\n'
        'DiáriaSegura — prática que cabe na sua rotina.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #Seguranca',

    // DS-14 — luvas separadas
    'Um par de luvas para o banheiro, outro para a cozinha.\n\n'
        'A mesma luva que limpou o vaso não deve encostar na pia onde se lava '
        'louça. Usar cores diferentes ajuda a não confundir na correria.\n\n'
        'Ao terminar, lave as luvas por fora, deixe secar e guarde cada par no '
        'seu lugar. Luva furada vai para o lixo, não para o próximo cômodo.\n\n'
        'Pequeno hábito, menos sujeira levada de um cômodo para outro.\n\n'
        'DiáriaSegura — organização que protege o seu tempo.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #Seguranca',

    // DS-15 — altura com segurança
    'Limpar no alto? Primeiro a firmeza, depois a altura.\n\n'
        'Use escada firme, nunca cadeira de rodinha ou banquinho bambo. Suba '
        'com as mãos livres: deixe o balde e o pano ao alcance, não na mão.\n\n'
        'Se o lugar for alto demais ou a escada não for segura, combine com a '
        'cliente outra solução. Nenhum ventilador limpo vale uma queda.\n\n'
        'Trabalhar com segurança também é trabalhar com método.\n\n'
        'DiáriaSegura — clareza prática para quem vive de diária.\n\n'
        '#DiariaSegura #Diarista #LimpezaDomestica #Seguranca',
  ];

  /// Tipo de cada legenda (mesma ordem de [captions]); mínimo 3 por tipo.
  /// Type of each caption (same order as [captions]); at least 3 per type.
  static const captionTypes = <String>[
    'Curiosidade de limpeza',
    'Curiosidade de limpeza',
    'Curiosidade de limpeza',
    'Curiosidade de limpeza',
    'Curiosidade de limpeza',
    'Organização e recebimentos',
    'Curiosidade de limpeza',
    'Relação com a cliente',
    'Organização e recebimentos',
    'Organização e recebimentos',
    'Relação com a cliente',
    'Relação com a cliente',
    'Segurança na limpeza',
    'Segurança na limpeza',
    'Segurança na limpeza',
  ];

  /// Tipografia na arte: 24 pares conectados (frase 2 completa a 1).
  /// On-art tipography: 24 connected pairs (phrase 2 completes phrase 1).
  static const onArt = <({String hook, String support})>[
    (hook: 'Limpe de cima para baixo.', support: 'A poeira cai — o chão fica por último.'),
    (hook: 'Pano úmido segura.', support: 'Pano seco só espalha poeira.'),
    (hook: 'Banheiro no começo.', support: 'O produto age enquanto você segue.'),
    (hook: 'Separe os panos.', support: 'Banheiro nunca mistura com cozinha.'),
    (hook: 'Microfibra limpa melhor.', support: 'Mas só se a flanela estiver limpa.'),
    (hook: 'Chão por último.', support: 'Fecha a diária sem sujar de novo.'),
    (hook: 'Pergunte antes de guardar.', support: 'Respeito ao espaço evita reclamação.'),
    (hook: 'Anote cliente e valor.', support: 'Diária sem agenda vira dinheiro esquecido.'),
    (hook: 'Vinagre ajuda.', support: 'Mas não substitui o produto certo.'),
    (hook: 'Troque o lado do pano.', support: 'Pano sujo só empurra a sujeira.'),
    (hook: 'Combine o que entra na diária.', support: 'Clareza evita achismo na porta.'),
    (hook: 'Menos água no eletrônico.', support: 'Quase seco, movimento suave.'),
    (hook: 'Lave as flanelas com frequência.', support: 'Ferramenta limpa rende mais.'),
    (hook: 'Confirme o próximo encaixe.', support: 'Antes de sair, agenda fechada.'),
    (hook: 'Deixe o caminho de saída limpo.', support: 'Varrer e só então o úmido.'),
    (hook: 'Método simples, casa em ordem.', support: 'Pequeno hábito, resultado visível.'),
    (hook: 'Luva para cada tarefa.', support: 'Banheiro e cozinha nunca dividem o par.'),
    (hook: 'Dê tempo ao produto.', support: 'Espere um minuto antes de esfregar.'),
    (hook: 'Vidro sem marca.', support: 'Flanela limpa e seca no final.'),
    (hook: 'Não misture produtos.', support: 'Cloro com outros produtos faz mal.'),
    (hook: 'Abra a janela.', support: 'Ar passando protege você e o cliente.'),
    (hook: 'Rodo no box ao final.', support: 'Evita mancha de água e mofo.'),
    (hook: 'Guarde o material seco.', support: 'Balde e pano úmidos criam mau cheiro.'),
    (hook: 'Registre o combinado.', support: 'Mensagem curta evita mal-entendido.'),
  ];

  /// Contexto editorial de cada par [onArt] (mesma ordem de [onArt]).
  /// Editorial context for each [onArt] pair (same order as [onArt]).
  static const onArtTopics = <DsgTopic>[
    DsgTopic.curiosidade, // 0 cima para baixo
    DsgTopic.curiosidade, // 1 pano úmido
    DsgTopic.curiosidade, // 2 banheiro no começo
    DsgTopic.seguranca, // 3 separe os panos
    DsgTopic.curiosidade, // 4 microfibra
    DsgTopic.curiosidade, // 5 chão por último
    DsgTopic.cliente, // 6 pergunte antes de guardar
    DsgTopic.organizacao, // 7 anote cliente e valor
    DsgTopic.curiosidade, // 8 vinagre ajuda
    DsgTopic.curiosidade, // 9 troque o lado do pano
    DsgTopic.cliente, // 10 combine o que entra na diária
    DsgTopic.seguranca, // 11 menos água no eletrônico
    DsgTopic.organizacao, // 12 lave as flanelas
    DsgTopic.organizacao, // 13 confirme o próximo encaixe
    DsgTopic.curiosidade, // 14 caminho de saída limpo
    DsgTopic.organizacao, // 15 método simples, casa em ordem
    DsgTopic.seguranca, // 16 luva para cada tarefa
    DsgTopic.curiosidade, // 17 dê tempo ao produto
    DsgTopic.curiosidade, // 18 vidro sem marca
    DsgTopic.seguranca, // 19 não misture produtos
    DsgTopic.seguranca, // 20 abra a janela
    DsgTopic.cliente, // 21 rodo no box ao final
    DsgTopic.organizacao, // 22 guarde o material seco
    DsgTopic.cliente, // 23 registre o combinado
  ];

  /// Cluster visual/semântico de cada par [onArt] (evita cenas parecidas seguidas).
  /// Visual/semantic cluster for each [onArt] pair (avoids similar consecutive scenes).
  static const onArtClusters = <String>[
    'ordem_cima_baixo', // 0
    'pano_poeira', // 1
    'banheiro_ritmo', // 2
    'contaminacao_panos_luvas', // 3
    'pano_poeira', // 4
    'piso_saida', // 5
    'espaco_cliente', // 6
    'agenda_valor', // 7
    'produto_certo', // 8
    'pano_poeira', // 9
    'combinado_cliente', // 10
    'eletronico_delicado', // 11
    'cuidado_material', // 12
    'agenda_valor', // 13
    'piso_saida', // 14
    'rotina_metodo', // 15
    'contaminacao_panos_luvas', // 16
    'produto_certo', // 17
    'vidro_box', // 18
    'quimicos_ventilacao', // 19
    'quimicos_ventilacao', // 20
    'vidro_box', // 21
    'cuidado_material', // 22
    'combinado_cliente', // 23
  ];

  /// Cena elaborada única por índice [onArt] (24 cômodos/ações distintos).
  /// Unique elaborated scene per [onArt] index (24 distinct rooms/actions).
  static const sceneBodies = <String>[
    'CENA ELABORADA (ÚNICA): sala clara com estante alta — diarista alcança a prateleira superior com espanador de microfibra antes de tocar no piso; luz de manhã.',
    'CENA ELABORADA (ÚNICA): aparador de madeira na sala de jantar — diarista passa pano levemente úmido recolhendo poeira sem levantar pó no sol da janela.',
    'CENA ELABORADA (ÚNICA): banheiro residencial claro e ventilado — pia e bancada organizadas enquanto o produto age, cesto separado na porta.',
    'CENA ELABORADA (ÚNICA): lavanderia ensolarada — bancada com dois jogos de panos dobrados por cor (azul x amarelo) em cestos separados, sem misturar.',
    'CENA ELABORADA (ÚNICA): ilha de cozinha iluminada — flanela de microfibra limpa deslizando sobre pedra lisa, borrifador neutro ao lado.',
    'CENA ELABORADA (ÚNICA): corredor de apartamento visto da porta — diarista finaliza o piso recuando em direção à saída com mop limpo, sala já impecável ao fundo.',
    'CENA ELABORADA (ÚNICA): escritório doméstico / penteadeira organizada — diarista aponta com respeito para objetos pessoais na bandeja enquanto conversa com a cliente à porta.',
    'CENA ELABORADA (ÚNICA): mesa de café da manhã antes de sair — diarista confere no celular a agenda de clientes e valores recebidos da semana, bolsa de trabalho pronta.',
    'CENA ELABORADA (ÚNICA): bancada de inox na cozinha — teste cuidadoso num cantinho discreto com pano limpo, rótulos neutros organizados na bandeja.',
    'CENA ELABORADA (ÚNICA): mesa de vidro em sala iluminada — diarista dobra o pano em quatro partes exibindo a face limpa antes de passar na superfície.',
    'CENA ELABORADA (ÚNICA): hall de entrada de casa brasileira — chegada cordial, diarista e cliente alinham prioridades do dia com checklist simples no celular (sem aperto de mão stock).',
    'CENA ELABORADA (ÚNICA): rack de TV e notebook em home office — diarista limpa a borda da tela desligada com flanela seca macia, zero borrifada direta.',
    'CENA ELABORADA (ÚNICA): tanque de área de serviço arejada — flanelas recém-lavadas estendidas por cor no varal curto sob luz natural.',
    'CENA ELABORADA (ÚNICA): portaria / jardim de entrada de prédio residencial ao fim da tarde — diarista confirma no celular o próximo encaixe da semana.',
    'CENA ELABORADA (ÚNICA): varanda integrada à sala — vassoura macia recolhendo o último resíduo perto da porta, balde já guardado ao lado da saída.',
    'CENA ELABORADA (ÚNICA): armário de utilidades aberto e impecável — cesto organizador azul-céu com escovas, panos dobrados e checklist do dia.',
    'CENA ELABORADA (ÚNICA): pia de apoio na área de serviço — dois pares de luvas de cores distintas pendurados em ganchos separados e identificados.',
    'CENA ELABORADA (ÚNICA): cooktop e azulejo de cozinha — espuma leve agindo na superfície enquanto a diarista aguarda calmamente com esponja macia na mão.',
    'CENA ELABORADA (ÚNICA): porta de vidro ampla da varanda — diarista finaliza o vidro sem marcas com flanela seca sob luz lateral suave.',
    'CENA ELABORADA (ÚNICA): banheiro com basculante aberto — diarista usa apenas UM frasco neutro por vez, demais produtos fechados no cesto.',
    'CENA ELABORADA (ÚNICA): janela grande de sala aberta com cortina leve ao vento — ar circulando enquanto a diarista higieniza o peitoril.',
    'CENA ELABORADA (ÚNICA): box de vidro de banheiro claro — puxada reta de rodo deixando o vidro cristalino ao final da limpeza.',
    'CENA ELABORADA (ÚNICA): varanda de serviço ensolarada ao fim do expediente — balde emborcado secando e panos limpos esticados, tudo sem umidade presa.',
    'CENA ELABORADA (ÚNICA): bancada de entrada iluminada — diarista envia mensagem curta no celular confirmando o combinado da diária antes de iniciar.',
  ];

  /// Índice tipográfico DS (24 slots).
  /// DS tipography index (24 slots).
  static int indexFor({int? seed}) {
    final s = seed ?? DateTime.now().microsecondsSinceEpoch;
    return s.abs() % onArt.length;
  }

  /// Par gancho/suporte do slot tipográfico.
  /// Hook/support pair from the tipography slot.
  static ({String hook, String support}) pickOnArt({int? seed}) {
    return onArt[indexFor(seed: seed)];
  }

  /// Cena elaborada alinhada ao índice [onArt].
  /// Elaborated scene aligned to the [onArt] index.
  static String sceneBodyForIndex(int index) {
    final i = index.abs() % sceneBodies.length;
    return sceneBodies[i];
  }

  /// Tópico editorial do gancho da arte (null se o gancho não for do banco).
  /// Editorial topic of the on-art hook (null when hook is not from the bank).
  static DsgTopic? topicForHook(String hook) {
    final h = hook.trim();
    if (h.isEmpty) return null;
    final i = onArt.indexWhere((p) => p.hook == h);
    return i < 0 ? null : onArtTopics[i];
  }

  /// Escolhe legenda do banco; com gancho do banco, sorteia dentro do mesmo tópico.
  /// Picks a bank caption; with a bank hook, draws within the same topic.
  static String pick({DateTime? now, int? seed, String hook = ''}) {
    final s = (seed ??
            (now ?? DateTime.now()).millisecondsSinceEpoch ~/
                Duration.millisecondsPerHour)
        .abs();
    final topic = topicForHook(hook);
    if (topic != null) {
      final pool = <String>[
        for (var i = 0; i < captions.length; i++)
          if (i < captionTypes.length && captionTypes[i] == topic.labelPt)
            captions[i],
      ];
      if (pool.isNotEmpty) return pool[s % pool.length];
    }
    return captions[s % captions.length];
  }

  /// Resumo de estilo para prompts de IA (não é a legenda final).
  /// Style summary for AI prompts (not the final caption).
  static const styleGuidePt =
      'Legendas DS oficiais: curiosidade útil de limpeza na abertura (o quê + por quê); '
      '2–3 parágrafos práticos; ponte com rotina/agenda/recebimento da diarista; '
      'fecho DiáriaSegura; hashtags #DiariaSegura #Diarista #LimpezaDomestica. '
      'PROIBIDO meta “uma dica simples pode…” sem dizer a curiosidade. '
      'Tipografia on-art = 24 pares conectados (frase 2 completa a 1).';

  /// Detecta filler meta sem curiosidade concreta.
  /// Detects meta filler without a concrete curiosity.
  static bool isMetaFiller(String raw) {
    final t = raw.toLowerCase().trim();
    if (t.length < 80) return true;
    const markers = <String>[
      'uma dica simples pode',
      'uma curiosidade simples pode',
      'pode facilitar o dia a dia',
      'escreva a legenda',
      'gere a legenda',
    ];
    return markers.any(t.contains);
  }
}
