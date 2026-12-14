import 'dart:math' as math;

import '../../queue/domain/angels_care_tip_strategy.dart';
import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/scene_direction.dart';
import '../../queue/domain/social_post.dart';
import '../../queue/domain/spoken_narration.dart';
import '../../queue/domain/weekly_creative_mix.dart';
import 'brand_visual_profile.dart';
import 'gadget_apps_caption_bank.dart';
import 'imagineart_catalog.dart';
import 'imagineart_router.dart';
import 'motion_lecture_strategy.dart';

/// Direção criativa automática: o sistema propõe; humano só valida/ajusta/veta.
/// Automatic creative direction: system proposes; human only validates/adjusts/vetoes.
class CreativeProposal {
  const CreativeProposal({
    required this.brand,
    required this.format,
    required this.channels,
    required this.brief,
    required this.plan,
    required this.decisionNotesPt,
  });

  final PostBrand brand;
  final PostFormat format;
  final List<PostChannel> channels;
  final CreativeBrief brief;
  final ImagineArtPlan plan;
  final List<String> decisionNotesPt;

  Map<String, dynamic> toCursorJson() => {
        'brand': brand.id,
        'format': format.id,
        'channels': channels.map((c) => c.id).toList(),
        'creativeBrief': brief.toMap(),
        'imagineArtPlan': plan.toMap(),
        'decisionNotesPt': decisionNotesPt,
      };

  factory CreativeProposal.fromCursorJson(Map<String, dynamic> raw) {
    final brand = PostBrand.fromId('${raw['brand'] ?? ''}');
    final format = PostFormat.fromId('${raw['format'] ?? ''}');
    final channels = ((raw['channels'] as List?) ?? const [])
        .map((e) => PostChannel.tryParse('$e'))
        .whereType<PostChannel>()
        .toList();
    final brief = CreativeBrief.fromMap(
      raw['creativeBrief'] is Map
          ? Map<String, dynamic>.from(raw['creativeBrief'] as Map)
          : null,
    ).normalizedFor(brand);
    final plan = ImagineArtPlan.fromMap(
      raw['imagineArtPlan'] is Map
          ? Map<String, dynamic>.from(raw['imagineArtPlan'] as Map)
          : null,
    );
    return CreativeProposal(
      brand: brand,
      format: format,
      channels: channels.isEmpty
          ? const [
              PostChannel.facebookPage,
              PostChannel.instagram,
              PostChannel.threads,
            ]
          : channels,
      brief: brief,
      plan: plan.steps.isEmpty
          ? const ImagineArtRouter()
              .decide(brand: brand, format: format, creativeBrief: brief)
          : plan,
      decisionNotesPt:
          (raw['decisionNotesPt'] as List?)?.map((e) => '$e').toList() ??
              const [],
    );
  }
}

/// Monta a melhor proposta possível a partir de marca + formato (+ recado opcional).
/// Builds the best possible proposal from brand + format (+ optional note).
class CreativeDirector {
  const CreativeDirector({
    this.router = const ImagineArtRouter(),
  });

  final ImagineArtRouter router;

  CreativeProposal propose({
    required PostBrand brand,
    required PostFormat format,
    String userNote = '',
    List<PostChannel> channels = const [
      PostChannel.facebookPage,
      PostChannel.instagram,
      PostChannel.threads,
    ],
    /// Dia da grade `yyyy-MM-dd` parseado — ativa mix uniforme da semana.
    /// Parsed grid day — enables uniform weekly mix.
    DateTime? gridDay,
    /// Horário da grade `HH:mm`.
    /// Grid time `HH:mm`.
    String? gridTime,
    math.Random? random,
  }) {
    final notes = <String>[];
    final profile = BrandVisualProfile.forBrand(brand);
    final weekly = (gridDay != null && (gridTime ?? '').trim().isNotEmpty)
        ? WeeklyCreativeMix.planFor(
            brand: brand,
            format: format,
            day: gridDay,
            timeLabel: gridTime!.trim(),
          )
        : null;
    final draft = _seedBrief(
      brand: brand,
      format: format,
      userNote: userNote,
      profile: profile,
      notes: notes,
      weekly: weekly,
      random: random,
    );

    final decision = router.decideAndNormalize(
      brand: brand,
      format: format,
      creativeBrief: draft,
    );
    notes.addAll(decision.plan.autoFixesPt);
    notes.add(
      'Pipeline: ${decision.plan.toolsLine} '
      '(confiança ${decision.plan.confidence.labelPt}).',
    );
    notes.add(
      'Seu papel: validar, ajustar textos/cena ou vetar (excluir / não gerar arte).',
    );

    return CreativeProposal(
      brand: brand,
      format: format,
      channels: channels,
      brief: decision.brief,
      plan: decision.plan,
      decisionNotesPt: notes,
    );
  }

  CreativeBrief _seedBrief({
    required PostBrand brand,
    required PostFormat format,
    required String userNote,
    required BrandVisualProfile profile,
    required List<String> notes,
    WeeklyCreativePlan? weekly,
    math.Random? random,
  }) {
    final bool motion;
    final bool useOfficialMascot;
    final bool useTalkingAvatar;
    final AudioPlan audio;
    final VideoDurationPreset duration;
    final PieceAudience audience;
    final VoiceCast voiceCast;
    final MotionStyle motionStyle;

    // Cada pedido novo: entropy fresca (não reusa o mesmo mix do slot/dia).
    // Every new request: fresh entropy (does not reuse the same slot/day mix).
    final roll = random ??
        math.Random(
          Object.hash(
            brand.id,
            format.id,
            userNote.trim(),
            DateTime.now().microsecondsSinceEpoch,
          ),
        );
    if (weekly != null) {
      // Grade: mantém se o slot é motion; o resto sorteia de novo a cada pedido.
      // Grid: keep whether the slot is motion; everything else re-rolls each request.
      motion = weekly.motion;
      notes.add(
        'Pedido novo no slot ${weekly.slotIndex + 1}/${weekly.slotCount}: '
        'dica/cena/mascote/duração sorteados de novo.',
      );
    } else {
      motion = format == PostFormat.reels ||
          (format == PostFormat.feed && roll.nextInt(100) < 45) ||
          (format == PostFormat.stories && roll.nextInt(100) < 20);
    }
    final audiences = PieceAudience.forBrand(brand);
    audience = audiences[roll.nextInt(audiences.length)];
    useOfficialMascot = !CreativeBrief.officialMascotAllowed(brand)
        ? false
        : motion
            ? MotionLectureStrategy.preferMascotForMotionSlot(
                brand: brand,
                slotIndex: roll.nextInt(3),
              )
            : roll.nextBool();
    // Envelope travado: motion sempre 15s; tema tech da marca no CF.
    // Locked envelope: motion always 15s; brand tech theme in CF.
    duration = motion ? VideoDurationPreset.s15 : VideoDurationPreset.s5;
    // Envelope de vídeo: tema sonoro no CF; brief sem narração.
    // Video envelope: sonic theme in CF; brief without narration.
    audio = AudioPlan.none;
    useTalkingAvatar = false;
    voiceCast = VoiceCast.suggest(
      brand: brand,
      officialMascotOn: useOfficialMascot,
      audioPlan: audio,
      duration: duration,
    );
    motionStyle = MotionStyle.simpleFromStill;

    final anjelino = brand == PostBrand.angelsCare && useOfficialMascot;
    final gatMascot = brand == PostBrand.gadgetApps && useOfficialMascot;
    final gatOnArt = brand == PostBrand.gadgetApps
        ? GadgetAppsCaptionBank.pickOnArt(seed: roll.nextInt(1 << 30))
        : null;
    final dsMascot = brand == PostBrand.diariaSegura && useOfficialMascot;

    // Entropy do pedido: tip + câmera/fundo/props/trilha mudam juntos.
    // Request entropy: tip + camera/background/props/bed change together.
    final varietySalt = Object.hash(
      userNote.trim(),
      format.id,
      DateTime.now().microsecondsSinceEpoch,
      roll.nextInt(1 << 30),
    );
    // AC: cada nova proposta sorteia dica/ângulo (não trava no mesmo pedido do dia).
    // AC: each new proposal rolls tip/angle (does not lock to the same day request).
    final AngelsCareTipTheme? acTip;
    if (brand == PostBrand.angelsCare) {
      // Sem forceLens: banco inteiro — conceito novo a cada post.
      // No forceLens: full bank — new concept every post.
      acTip = AngelsCareTipStrategy.pick(seed: varietySalt);
    } else {
      acTip = null;
    }
    final resolvedAudience = acTip?.audience ?? audience;

    notes.add('Formato ${format.label} decidido para ${brand.label}.');
    if (motion) {
      notes.add(MotionLectureStrategy.statementPt);
    }
    if (acTip != null) {
      notes.add(
        'Estratégia de dica AC: ${AngelsCareTipStrategy.lensLabelPt(acTip.lens)} '
        '(${acTip.id}).',
      );
    }
    final whoPt = useTalkingAvatar && !useOfficialMascot
        ? 'Avatar fala o roteiro'
        : voiceCast.label;
    final audioPt = useTalkingAvatar && !useOfficialMascot && audio.needsNarration
        ? 'Fala do avatar (${audio.label})'
        : audio.label;
    notes.add(
      'Escolha automática da proposta: '
      '${motion ? 'motion' : 'estático'} · '
      'mascote ${useOfficialMascot ? 'ON' : 'OFF'} · '
      'avatar ${useTalkingAvatar ? 'ON — fala o roteiro' : 'OFF'} · '
      '$audioPt · $whoPt · ${resolvedAudience.label}.',
    );
    notes.add(
      motion
          ? (format == PostFormat.reels
              ? 'Reels → motion (crédito de vídeo só após sua confirmação).'
              : 'Motion nesta peça (crédito de vídeo só após sua confirmação).')
          : 'Peça estática nesta proposta (menor custo ImagineArt).',
    );
    if (CreativeBrief.officialMascotAllowed(brand)) {
      notes.add(
        '${CreativeBrief.officialMascotLabelPt(brand)}: '
        '${useOfficialMascot ? 'ligado nesta proposta' : 'desligado nesta proposta'} '
        '(pode ajustar manualmente).',
      );
    }

    // Cast AC pela audiência: família | cuidador | ponte.
    // AC cast by audience: family | caregiver | bridge.
    final acFamilyOnly = resolvedAudience == PieceAudience.family;
    final acBridge = resolvedAudience == PieceAudience.mixedCare;
    final acCaregiverInCast = !acFamilyOnly;
    final String acCastLine;
    if (acFamilyOnly) {
      acCastLine =
          'CAST (dica FAMÍLIA): familiar + assistido 80+ como heróis. '
          'SEM cuidador profissional nesta peça (sem scrub/uniforme de plantão). ';
    } else if (acBridge) {
      acCastLine =
          'CAST (dica PONTE): cuidador + assistido 80+ + familiar. '
          'Familiar e profissional NÃO se tocam — espaço visível entre eles. ';
    } else {
      acCastLine =
          'CAST (dica CUIDADOR): cuidador + assistido 80+. '
          'Familiar NÃO nesta peça. ';
    }
    final acCaregiverUniformLine = acCaregiverInCast
        ? 'CUIDADOR: SEMPRE o mesmo uniforme (scrub/polo claro + calça de trabalho; '
            'nunca jeans/roupa de casa; nunca trocar o uniforme de post para post). '
        : '';
    final acTouchLine = acBridge
        ? 'TOQUE (CRÍTICO): familiar e profissional NUNCA se tocam '
            '(proibido mão nas costas/ombro/cintura, abraço, carícia). '
            'Espaço visível entre os dois corpos. '
            'Toque/carinho SÓ com o assistido 80+. '
            'Mãos do cuidador: assistido ou objeto, nunca o familiar. '
        : (acFamilyOnly
            ? 'TOQUE: familiar pode apoiar/acariciar o assistido 80+ com naturalidade. '
                'Sem profissional na cena. '
            : 'TOQUE: cuidador apoia o assistido 80+ (ou objeto). Sem familiar na cena. ');

    final seed = switch (brand) {
      PostBrand.angelsCare => (
          // Linha editorial AC: dica pela estratégia (família / profissional / ponte).
          // AC editorial line: tip from strategy (family / professional / bridge).
          objective: userNote.trim().isEmpty
              ? (acTip?.objective ??
                  'Publicar uma dica útil e acolhedora de como cuidar melhor, '
                      'sempre na identidade Angel\'s Care — sem tom de medo.')
              : userNote.trim(),
          scene: anjelino
              ? 'ESTRUTURA DA PEÇA (obrigatória): 1) casa/ação de cuidado densa (≥70% quadro); '
                  '2) tipografia da dica no terço inferior (≤25% altura); 3) logo pequeno. '
                  'ESTILO: Lino (mascote 3D oficial, OPCIONAL nesta peça) interagindo com pessoas '
                  'FOTOREALISTAS brasileiras de casting comercial pele clara/média '
                  '(sem etnia minoritária/Afro default) — '
                  'NÃO desenhar humanos estilo cartoon/CGI 3D estilizado. '
                  '$acCastLine'
                  'Teto: no máximo 3 personas + LINO. '
                  'SÉRIE VISUAL: mesmo look dos posts anteriores AC (roupa, escala, logo). '
                  '$acCaregiverUniformLine'
                  'LINO ROUPA: sempre moletom laranja com logo AC, jeans claro, tênis branco, '
                  'asas douradas, olhos âmbar, cabelo castanho ondulado (Style Reference). '
                  'LINO PRESENÇA: ancorado no ambiente (chão/móvel — em pé, sentado ou apoiado); '
                  'gesto/postura de ação no contexto da dica; NUNCA voando, colado como sticker '
                  'nem em pose aleatória sem ação. '
                  'ASSISTIDO: aparência 80+ anos (cabelo grisalho/branco; nunca 50–75). '
                  '$acTouchLine'
                  'AMBIENTE: casa BR acolhedora (creme/laranja), MAS o cômodo/ângulo/prop '
                  'vêm do CONTEXTO DA DICA abaixo — NÃO forçar sempre a mesma sala com poltrona. '
                  'PREMISSA: Lino ~1,50 m (topo da cabeça no OMBRO/QUEIXO do adulto, mesmo plano '
                  'e distância de câmera parecida; proibido anãozinho no peito/cintura/joelho '
                  'E proibido gigante/olhos-do-adulto/primeiro plano); '
                  'mesma escala do mascote em todos os posts; '
                  'logo Angel\'s Care transparente com margem. '
                  'CONTEXTO DA DICA (obrigatório — define cômodo + ação + quem fala com quem): '
                  '${acTip?.sceneContextEn ?? 'cast acting the tip, not posing'}. '
                  'DICA OBRIGATÓRIA: tipografia grande PT-BR na faixa de texto (overlay) '
                  'com o gancho EXATO do brief — NÃO no caderno/mão do Lino; '
                  'caderno/celular do Lino vazio ou fechado (sem rabisco ilegível). '
                  'Lino participa da MESMA ação da dica com CONTATO no cenário '
                  '(mão no móvel e no objeto da dica — celular, xícara, tablet), '
                  'não pose ao lado. '
                  'Cena genérica / só retrato SEM ação da dica = falha. '
                  'HARD FAIL: reciclar o template “sala + poltrona + grupo sorrindo + Lino apontando” '
                  'quando a dica pede outro cômodo/ação. '
                  'Sem jogador/celebridade/hospital. Sem auréola/halo extra na cabeça do Lino.'
              : 'ESTRUTURA DA PEÇA (obrigatória): 1) casa/ação de cuidado densa (≥70% quadro); '
                  '2) tipografia da dica no terço inferior; 3) logo pequeno. '
                  'ESTILO: mundo 3D CGI estilizado acolhedor — padrão obrigatório da série sem Lino '
                  '(NÃO fotoreal; humanos + ambiente no mesmo render CGI). '
                  'Gemini Apps: @angelscare. '
                  'Sem Lino — mascote opcional, OFF nesta peça. '
                  'AMBIENTE: casa BR creme #FFF8F5 / #FFEEE0 — cômodo/ângulo definidos pelo '
                  'CONTEXTO DA DICA (não repetir sempre a mesma sala). '
                  '$acCastLine'
                  '$acCaregiverUniformLine'
                  'ASSISTIDO: aparência 80+. Identidade de série (roupa/logo), cena diferente. '
                  '$acTouchLine'
                  'CONTEXTO DA DICA (obrigatório na ação): '
                  '${acTip?.sceneContextEn ?? 'cast acting the tip, not posing'}. '
                  'Logo Angel\'s Care topo; dica tipográfica overlay grande e legível (#E67E22) '
                  'com o gancho EXATO — não só cena institucional. Sem papéis fora do cast.',
          hook: acTip?.hookOnArt ??
              (acFamilyOnly
                  ? 'Rotina no app. Casa mais calma.'
                  : 'Antes de agir, diga o que vem.'),
          support: acTip?.supportOnArt ??
              (acFamilyOnly
                  ? 'Horário e responsável, na mesma agenda.'
                  : 'Uma frase calma reduz o medo.'),
          // Tema sonoro AC fixo (WAV no CF); cast/cena mudam pela dica.
          // Fixed AC sonic theme (WAV in CF); cast/scene change by tip.
          music: 'tema Angel\'s Care tech instrumental, sem letra',
          narration: acTip?.narration ??
              (acFamilyOnly
                  ? 'Família: horário fixo para remédio, refeição e descanso '
                      'não é rigidez — é segurança emocional. No Angel\'s Care '
                      'a agenda do app é o quadro automatizado: quem faz o quê fica claro.'
                  : 'Cuidador profissional: antes de molhar o cabelo ou transferir, '
                      'diga o que vem. Técnica e respeito andam juntos no plantão.'),
          avoid:
              'Sem tom de medo; sem redesenhar Lino/Anjelino; sem misturar identidade GAT/DS; '
              'sem legenda meta “uma dica simples…” sem dizer qual é a dica; '
              'sem virar só propaganda / lifestyle sem tipografia da dica na arte; '
              'sem cena genérica sem a ação da dica; '
              'sem rabisco ilegível no caderno do Lino no lugar da dica; '
              '${acFamilyOnly ? 'sem inventar cuidador de uniforme nesta peça de família; ' : ''}'
              'ângulo da dica: ${acTip?.captionSeedHint ?? 'cuidado acolhedor concreto'}.',
        ),
      PostBrand.gadgetApps => (
          // Linha editorial GAT: afirmação da marca perante o mercado.
          // GAT editorial line: brand affirmation in the market.
          objective: userNote.trim().isEmpty
              ? 'Afirmar a Gadget Apps Technology no mercado: método, entrega real e orquestração de IA com processos — '
                  'tom B2B sóbrio, sem hype vazio.'
              : userNote.trim(),
          scene: gatMascot
              ? 'ESTRUTURA DA PEÇA (obrigatória): 1) mundo de entrega B2B denso (≥70% do quadro); '
                  '2) tipografia do método no terço inferior (≤25% altura); 3) logo pequeno com margem. '
                  'CENA ELABORADA (não fundo vazio): war-room / mesa de produto BR ao entardecer — '
                  'mesa de vidro com dois monitores (wireframe + kanban), proposta impressa, post-its, '
                  'notebook aberto, cabo USB, luminária cobre-laranja; cidade só no vidro da janela '
                  '(bokeh de fundo, NÃO o prato inteiro). '
                  'ESTILO: mascote oficial GAT v3 (corpo branco arredondado, viseira preta com dois olhos '
                  'laranja, foguete oficial no peito, bandeja hover com aro laranja — Style Reference) '
                  'DENTRO da cena (~45–55% altura): bandeja apoiada no vidro da mesa, uma mão no '
                  'notebook ou post-it, a outra no monitor — o objeto reage. '
                  'NUNCA só apontar no vazio nem sticker flutuando em wallpaper. '
                  'Humanos opcionais: B2B fotorealistas BR pele clara/média (blazer/polo sóbrio de série). '
                  'NARRATIVA VISUAL DO MÉTODO: ambiente mostra análise→proposta→dev→implantação '
                  '(telas, papéis, board) — não só texto na arte. '
                  'Paleta #E67E22 / #AA6523 / #2C3E50 / #F4F4F4. Sem Lino/AC, sem azul DS. '
                  'HARD FAIL: void escuro + logo canto + mascote colado + tip.'
              : 'ESTRUTURA DA PEÇA (obrigatória): 1) workspace/entrega denso (≥70% quadro); '
                  '2) tipografia do método no terço inferior; 3) foguete/wordmark como marca, não herói solto. '
                  'CENA ELABORADA: war-room técnico limpo — monitores com fluxo de entrega, '
                  'rascunhos de proposta, board de implantação, luz prática quente; '
                  'foguete metálico cobre/laranja integrado à mesa/ambient (reflexo, escala real), '
                  'não ícone flutuando no vazio. Paleta #E67E22 / #2C3E50 / #F4F4F4. '
                  'Sem pessoas ou no máximo 1 profissional B2B sóbrio. Sem Lino, sem azul DS. '
                  'HARD FAIL: fundo neutro vazio + wordmark + tip sem cena.',
          // Gancho na arte varia com o banco GAT-01…08 (mesmo índice).
          // On-art hook rotates with bank GAT-01…08 (same index).
          hook: gatOnArt!.hook,
          support: gatOnArt.support,
          // Tema sonoro GAT fixo (WAV no CF); cena muda pelo briefing.
          // Fixed GAT sonic theme (WAV in CF); scene changes by briefing.
          music: 'tema Gadget Apps tech instrumental, sem letra',
          // Só frases faláveis — sem +, parênteses de meta nem ids de banco.
          // Spoken sentences only — no +, meta parentheses or bank ids.
          narration:
              'Startup de Inteligência Artificial não se prova em slide. '
              'Se prova em delivery. '
              'Ciclo completo: consultoria em processos e orquestração de IA. '
              'Gadget Apps.',
          avoid:
              'Sem hype vazio; sem stock de aperto de mão; sem Lino/Anjelino; sem neon/roxo genérico; '
              'sem redesenhar o mascote oficial; sem legenda infantil ou slogan empilhado; '
              'sem cartaz infantil (void + logo canto + mascote sticker); '
              'sem fundo bokeh vazio; legenda deve seguir o banco oficial GAT-01…08.',
        ),
      PostBrand.diariaSegura => (
          // Linha editorial DS: curiosidades sobre limpeza doméstica (canais prontos pré go-live).
          // DS editorial line: domestic cleaning curiosities (channels ready pre go-live).
          objective: userNote.trim().isEmpty
              ? 'Compartilhar uma curiosidade útil sobre limpeza doméstica (hábitos, materiais, organização da casa), '
                  'em tom prático e azul DiáriaSegura — sem drama.'
              : userNote.trim(),
          scene: dsMascot
              ? 'ESTRUTURA DA PEÇA (obrigatória): 1) cena doméstica vivida (≥70% quadro); '
                  '2) tipografia da curiosidade no terço inferior; 3) logo pequeno com margem. '
                  'CENA ELABORADA: limiar cozinha/sala de apartamento BR — bancada com pano, '
                  'balde, produto de limpeza, luz de janela; bairro azul–cinza suave lá fora. '
                  'Diarista em avental/top sólido + calça de trabalho (guarda-roupa de série) '
                  'em AÇÃO de limpeza (não pose). Mascote oficial DS (Style Reference do kit) '
                  'segura o pano ou o balde junto da diarista, pés/contato na bancada ou no chão — '
                  'NUNCA sticker no void azul nem pose parada. '
                  'Paleta #1B6CA8 / #EEF2F6 / #1A334C. Sem Lino/AC, sem foguete GAT. '
                  'HARD FAIL: fundo azul vazio + logo + mascote colado.'
              : 'ESTRUTURA DA PEÇA (obrigatória): 1) casa/bairro vividos (≥70% quadro); '
                  '2) tipografia da curiosidade no terço inferior; 3) logo pequeno. '
                  'CENA ELABORADA: cômodo BR concreto (cozinha, banheiro ou sala) com props '
                  'de limpeza visíveis e diarista em ação prática; ilustração azul–cinza '
                  'do mundo DS (#1B6CA8 / #EEF2F6 / #1A334C). Sem mascote DS (OFF). '
                  'Logo DiáriaSegura transparente com margem. Sem Lino, sem creme AC, sem foguete GAT. '
                  'HARD FAIL: void azul + tip sem ação de limpeza.',
          hook: 'Curiosidade de limpeza.',
          support: 'Um detalhe prático que muda a rotina da casa — e da diarista.',
          music: 'instrumento leve, sem letra, energia prática',
          narration:
              'Uma curiosidade simples sobre limpeza doméstica pode facilitar o dia a dia na casa.',
          avoid:
              'Sem Lino/Anjelino; sem laranja AC; sem misturar identidade GAT; '
              'sem cartaz infantil / void azul com sticker; '
              'sem virar só venda do app sem curiosidade útil; '
              'legenda deve seguir o banco oficial DS-01…08.',
        ),
    };

    // Motion palestra: overlay de narrador + cena alinhada à narração.
    // Lecture motion: narrator + scene-aligned-to-narration overlay.
    final lectureScene = motion
        ? '${MotionLectureStrategy.sceneOverlayPt(
            brand: brand,
            mascotOn: useOfficialMascot,
            narrationOrTip: seed.narration,
          )} ${seed.scene}'
        : seed.scene;

    final seeded = CreativeBrief(
      pieceKind: motion ? PieceKind.motionVideo : PieceKind.staticImage,
      useAnjelino: useOfficialMascot,
      useTalkingAvatar: useTalkingAvatar,
      audioPlan: audio,
      voiceCast: voiceCast,
      audience: resolvedAudience,
      objective: seed.objective,
      scene: lectureScene,
      hookOnArt: seed.hook,
      supportOnArt: seed.support,
      // Cama no CF mesmo com audioPlan.none — mood varia por pedido.
      // CF bed even with audioPlan.none — mood varies per request.
      musicMood: motion ? seed.music : '',
      // Narração também alimenta a legenda local quando a CF não roda.
      // Narration also feeds the local caption when the CF does not run.
      narrationScript: SpokenNarration.ensureSigned(seed.narration, brand),
      avoidNotes: seed.avoid,
      videoDuration: duration,
      motionStyle: motionStyle,
    );
    // Diretrizes 1–11 preenchidas com defaults validados por marca.
    // Direction locks 1–11 filled with validated brand defaults.
    return seeded.copyWith(
      sceneDirection: SceneDirection.defaultsFor(
        brand: brand,
        brief: seeded,
        varietySalt: varietySalt,
      ),
    );
  }

}
