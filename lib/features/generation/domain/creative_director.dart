import 'dart:math' as math;

import '../../queue/domain/angels_care_tip_strategy.dart';
import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/scene_direction.dart';
import '../../queue/domain/social_post.dart';
import '../../queue/domain/spoken_narration.dart';
import '../../queue/domain/weekly_creative_mix.dart';
import 'brand_visual_profile.dart';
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
    duration = motion
        ? VideoDurationPreset
            .values[roll.nextInt(VideoDurationPreset.values.length)]
        : VideoDurationPreset.s5;
    // Envelope de vídeo: cama instrumental no CF; brief sem narração.
    // Video envelope: instrumental bed in CF; brief without narration.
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
              ? 'ESTILO: Lino (mascote 3D oficial, OPCIONAL nesta peça) interagindo com pessoas '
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
                  'Lino participa da MESMA ação da dica (gesto útil), não pose aleatória. '
                  'Cena genérica / só retrato SEM ação da dica = falha. '
                  'HARD FAIL: reciclar o template “sala + poltrona + grupo sorrindo + Lino apontando” '
                  'quando a dica pede outro cômodo/ação. '
                  'Sem jogador/celebridade/hospital. Sem auréola/halo extra na cabeça do Lino.'
              : 'ESTILO: mundo 3D CGI estilizado acolhedor — padrão obrigatório da série sem Lino '
                  '(NÃO fotoreal; humanos + ambiente no mesmo render CGI). '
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
                  : 'Nomeie o próximo passo no plantão.'),
          support: acTip?.supportOnArt ??
              (acFamilyOnly
                  ? 'Horário e responsável, na mesma agenda.'
                  : 'Técnica e voz calma: menos resistência.'),
          music: _acMusicMood(varietySalt),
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
              ? 'ESTILO: mascote oficial GAT v3 (corpo branco simples arredondado, viseira preta '
                  'com dois olhos laranja, foguete oficial GAT no peito, bandeja hover '
                  'com aro laranja — Style Reference) como herói visual '
                  '(~45–55% altura — MESMA proporção em todos os posts GAT), guiando o método. '
                  'Humanos se houver: B2B fotorealistas BR pele clara/média '
                  '(blazer/polo sóbrio — mesmo wardrobe na série; sem etnia minoritária/Afro default). '
                  'AMBIENTE: workspace técnico limpo ou fundo neutro/escuro. '
                  'Logo/wordmark GAT transparente com margem; paleta #E67E22 / #2C3E50 / #F4F4F4. '
                  'Sem Lino/AC, sem azul DS, sem cena de cuidado. Sem auréola extra na cabeça. '
                  'Série visual: não redesenhar nem redimensionar o mascote entre posts.'
              : 'AMBIENTE FIXO: workspace técnico limpo ou fundo neutro/escuro. PAPÉIS: só B2B (preferir sem pessoas). '
                  'Foguete metálico cobre/laranja + wordmark; paleta #E67E22 / #2C3E50 / #F4F4F4; um foco; '
                  'série visual GAT consistente; sem Lino, sem azul DS, sem cena de cuidado.',
          // Gancho na arte = curto; legenda oficial = banco GAT-01…08.
          // On-art hook = short; official caption = bank GAT-01…08.
          hook: 'Método. Entrega.',
          support: 'Análise → proposta → desenvolvimento → implantação.',
          music: 'eletrônico leve corporativo, sem letra',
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
              'legenda deve seguir o banco oficial GAT-01…08.',
        ),
      PostBrand.diariaSegura => (
          // Linha editorial DS: curiosidades sobre limpeza doméstica (canais prontos pré go-live).
          // DS editorial line: domestic cleaning curiosities (channels ready pre go-live).
          objective: userNote.trim().isEmpty
              ? 'Compartilhar uma curiosidade útil sobre limpeza doméstica (hábitos, materiais, organização da casa), '
                  'em tom prático e azul DiáriaSegura — sem drama.'
              : userNote.trim(),
          scene: dsMascot
              ? 'ESTILO: mascote oficial DiáriaSegura (OPCIONAL nesta peça) na cena com a diarista — '
                  'usar Style Reference do kit quando existir em Marcas\\diaria_segura. '
                  'AMBIENTE FIXO: casa/bairro BR ilustrado azul–cinza (#1B6CA8 / #EEF2F6 / #1A334C). '
                  'PAPÉIS: diarista/casa + mascote DS. DIARISTA: avental ou top sólido prático + calça de trabalho '
                  '(mesmo guarda-roupa familiar em todos os posts DS). '
                  'Logo DiáriaSegura transparente (casa/escudo + check; Diária navy / Segura sky); '
                  'curiosidade de limpeza; série visual consistente; '
                  'sem Lino/AC, sem foguete GAT.'
              : 'AMBIENTE FIXO: casa/bairro BR ilustrado azul–cinza (#1B6CA8 / #EEF2F6 / #1A334C). '
                  'PAPÉIS: diarista/casa. DIARISTA: avental ou top sólido prático + calça de trabalho '
                  '(mesmo guarda-roupa familiar em todos os posts DS). '
                  'Sem mascote DS nesta peça (opcional OFF). '
                  'Logo DiáriaSegura transparente (casa/escudo + check; Diária navy / Segura sky); '
                  'curiosidade de limpeza; série visual consistente; '
                  'sem Lino, sem creme AC, sem foguete GAT.',
          hook: 'Curiosidade de limpeza.',
          support: 'Um detalhe prático que muda a rotina da casa — e da diarista.',
          music: 'instrumento leve, sem letra, energia prática',
          narration:
              'Uma curiosidade simples sobre limpeza doméstica pode facilitar o dia a dia na casa.',
          avoid:
              'Sem Lino/Anjelino; sem laranja AC; sem misturar identidade GAT; '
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

  /// Mood de cama AC diferente a cada pedido (sem letra).
  /// AC bed mood different every request (no lyrics).
  static String _acMusicMood(int salt) {
    const moods = <String>[
      'piano suave acolhedor, sem letra, ritmo calmo',
      'violão nylon suave, sem letra, pad quente',
      'cordas leves e pad, sem letra, respiração lenta',
      'celesta e pad, sem letra, delicadeza',
      'ukulele suave e pad, sem letra, acolhimento',
      'pads quentes e sino suave, sem letra',
    ];
    return moods[salt.abs() % moods.length];
  }
}
