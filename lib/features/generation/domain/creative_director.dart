import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/scene_direction.dart';
import '../../queue/domain/social_post.dart';
import 'brand_visual_profile.dart';
import 'imagineart_catalog.dart';
import 'imagineart_router.dart';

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
          ? const [PostChannel.facebookPage, PostChannel.instagram]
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
    ],
  }) {
    final notes = <String>[];
    final profile = BrandVisualProfile.forBrand(brand);
    final draft = _seedBrief(
      brand: brand,
      format: format,
      userNote: userNote,
      profile: profile,
      notes: notes,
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
  }) {
    final motion = format == PostFormat.reels;
    final audience = PieceAudience.forBrand(brand).first;
    final useOfficialMascot = CreativeBrief.officialMascotAllowed(brand) &&
        (format == PostFormat.feed || format == PostFormat.stories);
    final anjelino = brand == PostBrand.angelsCare && useOfficialMascot;
    final gatMascot = brand == PostBrand.gadgetApps && useOfficialMascot;

    notes.add('Formato ${format.label} decidido para ${brand.label}.');
    notes.add(
      motion
          ? 'Reels → motion + trilha leve (crédito de vídeo só após sua confirmação).'
          : 'Peça estática priorizada (menor custo ImagineArt).',
    );
    if (anjelino) {
      notes.add('AC: Lino (Anjelino) oficial no frame (Style Reference).');
    }
    if (gatMascot) {
      notes.add('GAT: mascote oficial no frame (Style Reference).');
    }

    final seed = switch (brand) {
      PostBrand.angelsCare => (
          // Linha editorial AC: dicas práticas de como cuidar (família + cuidador).
          // AC editorial line: practical caregiving tips (family + caregiver).
          objective: userNote.trim().isEmpty
              ? 'Publicar uma dica útil e acolhedora de como cuidar melhor (idoso, rotina, segurança ou afeto), '
                  'sempre na identidade Angel\'s Care — sem tom de medo.'
              : userNote.trim(),
          scene: anjelino
              ? 'ESTILO: Lino (mascote 3D oficial) interagindo com pessoas FOTOREALISTAS brasileiras '
                  '(cuidador + familiar + idoso — no máximo 3 personas + LINO) — '
                  'NÃO desenhar humanos estilo Pixar/cartoon. '
                  'CUIDADOR: sempre de uniforme profissional de cuidador (nunca roupa casual). '
                  'LINO PRESENÇA: ancorado no ambiente (chão/móvel — em pé, sentado ou apoiado); '
                  'gesto/postura de ação no contexto da dica; NUNCA voando, colado como sticker '
                  'nem em pose aleatória sem ação. '
                  'CAST: no máximo 3 personas + LINO — nunca 4ª persona / extras de fundo. '
                  'ASSISTIDO: aparência 70+ anos. '
                  'TOQUE (CRÍTICO): familiar e profissional NUNCA se tocam '
                  '(proibido mão nas costas/ombro/cintura, abraço, carícia). '
                  'Espaço visível entre os dois corpos. '
                  'Toque/carinho SÓ com o assistido 70+ (familiar↔assistido e '
                  'cuidador↔assistido ok). Mãos do cuidador: assistido ou objeto, nunca o familiar. '
                  'AMBIENTE: sala residencial BR creme/laranja, luz de janela. '
                  'Lino centro-baixo (~45–55% altura), hoodie laranja, asas douradas (Style Reference); '
                  'logo Angel\'s Care com margem; texto da dica limpo. Sem jogador/celebridade/hospital. '
                  'Sem auréola/halo extra na cabeça do Lino.'
              : 'ESTILO: mundo 3D Pixar-like acolhedor (sem Lino). '
                  'AMBIENTE: sala BR creme #FFF8F5 / #FFEEE0. PAPÉIS: família/cuidador/idoso estilizados. '
                  'CUIDADOR: sempre de uniforme profissional de cuidador (nunca roupa casual). '
                  'Logo Angel\'s Care topo; dica tipográfica; #E67E22. Sem papéis fora do cast.',
          hook: 'Uma dica de cuidado.',
          support: 'Pequenos gestos organizam o dia a dia de quem cuida e de quem é cuidado.',
          music: 'piano suave acolhedor, sem letra, ritmo calmo de depoimento',
          narration:
              'Uma dica simples pode tornar o cuidado mais leve, seguro e afetuoso no dia a dia.',
          avoid:
              'Sem tom de medo; sem redesenhar Lino/Anjelino; sem misturar identidade GAT/DS; '
              'sem virar só propaganda sem dica útil.',
        ),
      PostBrand.gadgetApps => (
          // Linha editorial GAT: afirmação da marca perante o mercado.
          // GAT editorial line: brand affirmation in the market.
          objective: userNote.trim().isEmpty
              ? 'Afirmar a Gadget Apps Technology no mercado: método, entrega real e orquestração de IA com processos — '
                  'tom B2B sóbrio, sem hype vazio.'
              : userNote.trim(),
          scene: gatMascot
              ? 'ESTILO: mascote oficial GAT (humanoide 3D branco/prateado flutuante, luzes laranja, '
                  'foguete no peito, base disco com anel laranja — Style Reference) como herói visual '
                  '(~45–55% altura), guiando o método. Humanos se houver: B2B fotorealistas BR. '
                  'AMBIENTE: workspace técnico limpo ou fundo neutro/escuro. '
                  'Logo/wordmark GAT com margem; paleta #E67E22 / #2C3E50 / #F4F4F4. '
                  'Sem Lino/AC, sem azul DS, sem cena de cuidado. Sem auréola extra na cabeça.'
              : 'AMBIENTE FIXO: workspace técnico limpo ou fundo neutro/escuro. PAPÉIS: só B2B (preferir sem pessoas). '
                  'Foguete metálico cobre/laranja + wordmark; paleta #E67E22 / #2C3E50 / #F4F4F4; um foco; '
                  'sem Lino, sem azul DS, sem cena de cuidado.',
          hook: 'Método, não improviso.',
          support: 'Análise, proposta, desenvolvimento e implantação.',
          music: 'eletrônico leve corporativo, sem letra',
          narration:
              'Na Gadget Apps Technology unimos análise de processos e orquestração de IA com entrega real.',
          avoid:
              'Sem hype vazio; sem stock de aperto de mão; sem Lino/Anjelino; sem neon/roxo genérico; '
              'sem redesenhar o mascote oficial.',
        ),
      PostBrand.diariaSegura => (
          // Linha editorial DS: curiosidades sobre limpeza doméstica (canais prontos pré go-live).
          // DS editorial line: domestic cleaning curiosities (channels ready pre go-live).
          objective: userNote.trim().isEmpty
              ? 'Compartilhar uma curiosidade útil sobre limpeza doméstica (hábitos, materiais, organização da casa), '
                  'em tom prático e azul DiáriaSegura — sem drama.'
              : userNote.trim(),
          scene:
              'AMBIENTE FIXO: casa/bairro BR ilustrado azul–cinza (#1B6CA8 / #EEF2F6 / #1A334C). '
              'PAPÉIS: diarista/casa. Logo DiáriaSegura (casa/escudo + check); curiosidade de limpeza; '
              'sem Lino, sem creme AC, sem foguete GAT.',
          hook: 'Curiosidade de limpeza.',
          support: 'Um detalhe prático que muda a rotina da casa — e da diarista.',
          music: 'instrumento leve, sem letra, energia prática',
          narration:
              'Uma curiosidade simples sobre limpeza doméstica pode facilitar o dia a dia na casa.',
          avoid:
              'Sem Lino/Anjelino; sem laranja AC; sem misturar identidade GAT; '
              'sem virar só venda do app sem curiosidade útil.',
        ),
    };

    final seeded = CreativeBrief(
      pieceKind: motion ? PieceKind.motionVideo : PieceKind.staticImage,
      useAnjelino: useOfficialMascot,
      useTalkingAvatar: false,
      audioPlan: motion ? AudioPlan.musicOnly : AudioPlan.none,
      audience: audience,
      objective: seed.objective,
      scene: seed.scene,
      hookOnArt: seed.hook,
      supportOnArt: seed.support,
      musicMood: motion ? seed.music : '',
      narrationScript: '',
      avoidNotes: seed.avoid,
    );
    // Diretrizes 1–11 preenchidas com defaults validados por marca.
    // Direction locks 1–11 filled with validated brand defaults.
    return seeded.copyWith(
      sceneDirection: SceneDirection.defaultsFor(
        brand: brand,
        brief: seeded,
      ),
    );
  }
}
