import 'dart:math' as math;

import '../../queue/domain/angels_care_feature_posts.dart';
import '../../queue/domain/angels_care_tip_strategy.dart';
import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/scene_direction.dart';
import '../../queue/domain/social_post.dart';
import '../../queue/domain/spoken_narration.dart';
import '../../queue/domain/weekly_creative_mix.dart';
import 'brand_golden_rule.dart';
import 'brand_visual_profile.dart';
import 'diaria_segura_caption_bank.dart';
import 'gadget_apps_caption_bank.dart';
import 'hook_rotation.dart';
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
          ? const ImagineArtRouter().decide(
              brand: brand,
              format: format,
              creativeBrief: brief,
            )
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
  const CreativeDirector({this.router = const ImagineArtRouter()});

  final ImagineArtRouter router;

  /// Rótulo legível do contexto/tipo editorial para exibir na tela (todas as marcas).
  /// Readable editorial context/type label for UI display (all brands).
  static String contextLabelPt(PostBrand brand, String hookOnArt) {
    switch (brand) {
      case PostBrand.angelsCare:
        final feat = AngelsCareFeaturePosts.byHook(hookOnArt);
        if (feat != null) {
          return AngelsCareFeaturePosts.kindLabelPt(hookOnArt);
        }
        final tip = AngelsCareTipStrategy.byHook(hookOnArt);
        if (tip == null) return 'DICA';
        final lensLabel = switch (tip.lens) {
          AngelsCareTipLens.family => 'Família',
          AngelsCareTipLens.caregiver => 'Cuidador profissional',
          AngelsCareTipLens.both => 'Família + cuidador',
        };
        return 'DICA · $lensLabel';
      case PostBrand.gadgetApps:
        final p = GadgetAppsCaptionBank.pillarForHook(hookOnArt);
        return p == null ? 'Pilar B2B' : p.labelPt;
      case PostBrand.diariaSegura:
        final t = DiariaSeguraCaptionBank.topicForHook(hookOnArt);
        return t == null ? 'Dica prática' : t.labelPt;
    }
  }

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

    /// Ganchos já usados nos posts recentes da marca (mais novo primeiro) —
    /// o novo gancho não repete nenhum deles enquanto houver opção.
    /// Hooks already used in the brand's recent posts (newest first) —
    /// the new hook does not repeat any of them while there is an option.
    List<String> recentHooks = const [],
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
      gridDay: gridDay,
      random: random,
      recentHooks: recentHooks,
    );
    notes.insert(
      0,
      'Rodízio de contexto (${brand.label}): '
      '${contextLabelPt(brand, draft.hookOnArt)}.',
    );

    final decision = router.decideAndNormalize(
      brand: brand,
      format: format,
      creativeBrief: draft,
    );
    notes.addAll(decision.plan.autoFixesPt);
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
    DateTime? gridDay,
    math.Random? random,
    List<String> recentHooks = const [],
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
    final roll =
        random ??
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
      motion =
          format == PostFormat.reels ||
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
    final dsMascot = brand == PostBrand.diariaSegura && useOfficialMascot;

    // Entropy do pedido: tip + câmera/fundo/props/trilha mudam juntos.
    // Request entropy: tip + camera/background/props/bed change together.
    final varietySalt = Object.hash(
      userNote.trim(),
      format.id,
      DateTime.now().microsecondsSinceEpoch,
      roll.nextInt(1 << 30),
      roll.nextInt(1 << 30),
    );
    // GAT/DS: rodízio em ordem fixa de contexto/pilar + anti-repetição de cluster.
    // GAT/DS: fixed-order context/pillar rotation + cluster anti-repetition.
    final gatBankIndex = brand == PostBrand.gadgetApps
        ? HookRotation.pickIndexInFixedCycle<GatPillar>(
            hooks: [for (final a in GadgetAppsCaptionBank.onArt) a.hook],
            categories: GadgetAppsCaptionBank.onArtPillars,
            cycleOrder: GatPillar.values,
            seed: varietySalt,
            recentHooksNewestFirst: recentHooks,
            conceptClusters: GadgetAppsCaptionBank.onArtClusters,
          )
        : 0;
    final dsBankIndex = brand == PostBrand.diariaSegura
        ? HookRotation.pickIndexInFixedCycle<DsgTopic>(
            hooks: [for (final a in DiariaSeguraCaptionBank.onArt) a.hook],
            categories: DiariaSeguraCaptionBank.onArtTopics,
            cycleOrder: DsgTopic.values,
            seed: varietySalt,
            recentHooksNewestFirst: recentHooks,
            conceptClusters: DiariaSeguraCaptionBank.onArtClusters,
          )
        : 0;
    // AC: rodízio fixo de contexto (família → cuidador → ponte + 1 funcionalidade
    // alternando app e site) + bloqueio de cluster visual parecido em sequência.
    // AC: fixed context rotation (family → caregiver → bridge + 1 feature
    // alternating app and site) + anti-collision of similar visual clusters.
    final AngelsCareTipTheme? acTip;
    if (brand == PostBrand.angelsCare) {
      final recentAcClusters = <String>[
        for (final h in recentHooks.take(4))
          if (AngelsCareFeaturePosts.conceptClusterForHook(h).isNotEmpty)
            AngelsCareFeaturePosts.conceptClusterForHook(h),
      ];
      final immediateLens = recentHooks.isEmpty
          ? null
          : AngelsCareFeaturePosts.lensForAnyHook(recentHooks.first);
      final featureTurn = AngelsCareFeaturePosts.isFeatureTurn(recentHooks);
      if (featureTurn) {
        final basePool = AngelsCareFeaturePosts.pickFeaturePool(
          recentHooksNewestFirst: recentHooks,
          seed: varietySalt,
          weekSalt: gridDay != null ? WeeklyCreativeMix.weekSalt(gridDay) : null,
        );
        // Prefere funcionalidade cuja audiência difira do post imediatamente anterior.
        // Prefers a feature whose audience differs from the immediately preceding post.
        final diffLensPool = immediateLens == null
            ? basePool
            : [
                for (final t in basePool)
                  if (t.lens != immediateLens) t,
              ];
        final pool = diffLensPool.isNotEmpty ? diffLensPool : basePool;
        final tipIdx = HookRotation.pickIndex(
          hooks: [for (final t in pool) t.hookOnArt],
          seed: varietySalt,
          recentHooksNewestFirst: recentHooks,
          conceptClusters: [
            for (final t in pool)
              AngelsCareFeaturePosts.conceptClusterForHook(t.hookOnArt),
          ],
          recentClustersNewestFirst: recentAcClusters,
        );
        acTip = pool[tipIdx];
      } else {
        final pool = AngelsCareTipStrategy.themes;
        final tipIdx = HookRotation.pickIndexInFixedCycle<AngelsCareTipLens>(
          hooks: [for (final t in pool) t.hookOnArt],
          categories: [for (final t in pool) t.lens],
          cycleOrder: AngelsCareTipStrategy.lensCycleOrder,
          seed: varietySalt,
          recentHooksNewestFirst: recentHooks,
          conceptClusters: [
            for (final t in pool)
              AngelsCareFeaturePosts.conceptClusterForHook(t.hookOnArt),
          ],
          extraRecentClusters: recentAcClusters,
          avoidImmediateCategories:
              immediateLens == null ? const {} : {immediateLens},
        );
        acTip = pool[tipIdx];
      }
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
    // Avatar falante e áudio na IA ficam sempre OFF (MP4 mudo; tema entra no Publisher).
    // Talking avatar and in-AI audio stay OFF (silent MP4; theme is added by the Publisher).
    notes.add(
      'Escolha automática da proposta: '
      '${motion ? 'motion' : 'estático'} · '
      'mascote ${useOfficialMascot ? 'ON' : 'OFF'} · '
      'avatar OFF · vídeo mudo · ${resolvedAudience.label}.',
    );
    notes.add(
      motion
          ? 'Motion: copie o prompt, gere o MP4 mudo na IA externa e anexe aqui.'
          : 'Still: copie o prompt, gere a imagem na IA externa e anexe aqui.',
    );
    if (CreativeBrief.officialMascotAllowed(brand)) {
      notes.add(
        '${CreativeBrief.officialMascotLabelPt(brand)}: '
        '${useOfficialMascot ? 'ligado nesta proposta' : 'desligado nesta proposta'} '
        '(pode ajustar manualmente).',
      );
    }

    // Cast AC: cuidador SEMPRE no toque de cuidado; audiência só muda se há familiar.
    // AC cast: caregiver ALWAYS does care-touch; audience only toggles family presence.
    final acFamilyOnly = resolvedAudience == PieceAudience.family;
    final acBridge = resolvedAudience == PieceAudience.mixedCare;
    final String acCastLine;
    if (acFamilyOnly) {
      acCastLine =
          'CAST (dica FAMÍLIA): heróis de CUIDADO = cuidador profissional + assistido 80+. '
          'Familiar pode aparecer só como observador secundário. '
          'Proibido familiar no papel de quem cuida/guia o gesto. ';
    } else if (acBridge) {
      acCastLine =
          'CAST (dica PONTE): cuidador + assistido 80+ + familiar. '
          'Familiar e profissional NÃO se tocam — espaço visível entre eles. '
          'Só o cuidador fica perto e toca o assistido no gesto de cuidado. ';
    } else {
      acCastLine =
          'CAST (dica CUIDADOR): cuidador + assistido 80+. '
          'Familiar NÃO nesta peça. ';
    }
    final acCaregiverUniformLine =
        'CUIDADOR: SEMPRE o mesmo uniforme (scrub/polo claro + calça de trabalho; '
        'nunca jeans/roupa de casa; nunca trocar o uniforme de post para post). '
        'O cuidador de uniforme é quem fica AO LADO e TOCA o assistido 80+. ';
    final acTouchLine =
        'TOQUE DE CUIDADO (FALHA GRAVE — premissa do app): SÓ o cuidador profissional '
        'fica perto e toca/apoiar o assistido 80+ (mão no braço/ombro, guia, carinho de cuidado). '
        'Familiar NUNCA faz o toque de cuidado (proibido mão no braço/guia/apoio como se fosse o cuidador). '
        '${acBridge || acFamilyOnly ? 'Se houver familiar: fica de lado observando, sem toque de cuidado; '
                  'familiar↔profissional ZERO contato. ' : 'Sem familiar na cena. '}';
    // Post de funcionalidade: o app em uso é o herói (não a cena de cuidado padrão).
    // Feature post: the app in use is the hero (not the default care scene).
    final acFeatureScene =
        acTip != null && AngelsCareFeaturePosts.isFeatureHook(acTip.hookOnArt)
        ? _acFeatureScenePt(
            theme: acTip,
            lino: anjelino,
            uniformLine: acCaregiverUniformLine,
          )
        : null;
    final seed = switch (brand) {
      PostBrand.angelsCare => (
        // Linha editorial AC: dica pela estratégia (família / profissional / ponte).
        // AC editorial line: tip from strategy (family / professional / bridge).
        objective: userNote.trim().isEmpty
            ? (acTip?.objective ??
                  'Publicar uma dica útil e acolhedora de como cuidar melhor, '
                      'sempre na identidade Angel\'s Care — sem tom de medo.')
            : userNote.trim(),
        scene: acFeatureScene ??
            (anjelino
            ? 'ESTRUTURA DA PEÇA (obrigatória): 1) casa/ação de cuidado densa full-bleed (100% do quadro, sem corte reto embaixo); '
                  '2) rodapé inferior com DEGRADÊ VERTICAL SUAVE onde entra a tipografia da dica (≤25% altura — PROIBIDO faixa/retângulo chapado com linha horizontal seca); 3) logo pequeno. '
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
                  '${BrandGoldenRule.linoSizeLockPt} '
                  'mesma escala do mascote em todos os posts; '
                  'logo Angel\'s Care transparente com margem. '
                  'CONTEXTO DA DICA (obrigatório — define cômodo + ação + quem fala com quem): '
                  '${acTip?.sceneContextEn ?? 'cast acting the tip, not posing'}. '
                  'PROIBIDO MOSTRAR TELA DE CELULAR/TABLET: quando houver celular, mostrar APENAS a '
                  'parte de trás (capinha/traseira lisa) na mão da pessoa, tela 100% oculta da câmera; '
                  'PROIBIDO tablet apoiado em pé na mesa ou interface/ícones visíveis. '
                  'DICA OBRIGATÓRIA: tipografia grande PT-BR no rodapé inferior com degradê suave '
                  'e gancho EXATO do brief — NÃO no caderno/mão do Lino; '
                  'caderno/celular do Lino vazio, fechado ou visto só por trás (sem tela visível). '
                  'Lino participa da MESMA ação da dica com CONTATO no cenário '
                  '(mão no móvel e no objeto da dica — celular visto só por trás, xícara), '
                  'não pose ao lado. '
                  'Cena genérica / só retrato SEM ação da dica = falha. '
                  'HARD FAIL: mostrar tela de celular/tablet ou ícones de app; corte reto horizontal no rodapé; '
                  'reciclar o template “sala + poltrona + grupo sorrindo + Lino apontando” '
                  'quando a dica pede outro cômodo/ação. '
                  'Sem jogador/celebridade/hospital. Sem auréola/halo extra na cabeça do Lino.'
            : 'ESTRUTURA DA PEÇA (obrigatória): 1) casa/ação de cuidado densa full-bleed (100% do quadro, sem corte reto embaixo); '
                  '2) rodapé inferior com DEGRADÊ VERTICAL SUAVE para a tipografia da dica (PROIBIDO faixa/retângulo chapado com linha horizontal seca); 3) logo pequeno. '
                  'ESTILO: mundo 3D CGI estilizado acolhedor — padrão obrigatório da série sem Lino '
                  '(NÃO fotoreal; humanos + ambiente no mesmo render CGI). '
                  'Gemini Apps: @angelscare. '
                  'Sem Lino — mascote opcional, OFF nesta peça. '
                  'AMBIENTE: casa BR creme / pêssego suave — cômodo/ângulo definidos pelo '
                  'CONTEXTO DA DICA (não repetir sempre a mesma sala). '
                  '$acCastLine'
                  '$acCaregiverUniformLine'
                  'ASSISTIDO: aparência 80+. Identidade de série (roupa/logo), cena diferente. '
                  '$acTouchLine'
                  'CONTEXTO DA DICA (obrigatório na ação): '
                  '${acTip?.sceneContextEn ?? 'cast acting the tip, not posing'}. '
                  'PROIBIDO MOSTRAR TELA DE CELULAR/TABLET: quando houver celular, mostrar APENAS a '
                  'parte de trás (capinha/traseira lisa) na mão da pessoa, tela 100% oculta da câmera; '
                  'PROIBIDO tablet apoiado em pé na mesa ou ícones/interface de app visíveis. '
                  'Logo Angel\'s Care digital no topo (overlay); dica tipográfica overlay '
                  'grande em laranja da marca sobre o rodapé com degradê gradual — sem códigos na tela. '
                  'Sem papéis fora do cast.'),
        hook:
            acTip?.hookOnArt ??
            (acFamilyOnly
                ? 'Rotina no app. Casa mais calma.'
                : 'Antes de agir, diga o que vem.'),
        support:
            acTip?.supportOnArt ??
            (acFamilyOnly
                ? 'Horário e responsável, na mesma agenda.'
                : 'Uma frase calma reduz o medo.'),
        // Tema sonoro AC fixo (WAV no CF); cast/cena mudam pela dica.
        // Fixed AC sonic theme (WAV in CF); cast/scene change by tip.
        music: 'tema Angel\'s Care tech instrumental, sem letra',
        narration:
            acTip?.narration ??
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
            'sem familiar no papel de cuidador (toque/guia no assistido); '
            'sem Lino anãozinho (peito/cintura) nem gigante; '
            'ângulo da dica: ${acTip?.captionSeedHint ?? 'cuidado acolhedor concreto'}.',
      ),
      PostBrand.gadgetApps => () {
        // Índice do banco já sorteado — gancho/cena/narração alinhados.
        // Bank index already rolled — hook/scene/narration aligned.
        final art = GadgetAppsCaptionBank.onArt[gatBankIndex];
        return (
          // Linha editorial GAT: conteúdo útil para gestores, um pilar por post.
          // GAT editorial line: useful content for managers, one pillar per post.
          objective: userNote.trim().isEmpty
              ? 'Gadget Apps Technology — pilar "${GadgetAppsCaptionBank.onArtPillars[gatBankIndex].labelPt}": '
                    'conteúdo útil e claro para gestores sobre Inteligência Artificial e processos — tom B2B sóbrio, sem hype vazio. '
                    'Ângulo deste post: ${art.hook} ${art.support}'
              : userNote.trim(),
          scene: gatMascot
              ? 'ESTRUTURA DA PEÇA (obrigatória): 1) mundo de entrega B2B denso full-bleed (100% do quadro, sem corte reto embaixo); '
                    '2) rodapé inferior com TRANSIÇÃO EM DEGRADÊ VERTICAL GRADUAL E SUAVE para a tipografia (≤25% altura — PROIBIDO corte reto horizontal ou faixa retangular chapada); 3) logo pequeno com margem. '
                    '${GadgetAppsCaptionBank.sceneBodyForIndex(gatBankIndex)} '
                    'ESTILO: mascote oficial GAT v3 (corpo branco arredondado, viseira preta com dois olhos '
                    'laranja, foguete oficial no peito, bandeja hover com aro laranja — Style Reference) '
                    'DENTRO da cena (~45–55% altura): bandeja com contato no cenário — o objeto reage. '
                    'NUNCA só apontar no vazio nem sticker flutuando em wallpaper. '
                    'Humanos opcionais: B2B fotorealistas BR pele clara/média (blazer/polo sóbrio de série). '
                    'NARRATIVA VISUAL: a cena ilustra o gancho "${art.hook}" — local ÚNICO deste índice. '
                    'TIP (padrão GAT aprovado): rodapé creme inferior (~22–25%) fundido à cena em DEGRADÊ VERTICAL ESFUMADO (nunca linha reta seca); frase 1 grande '
                    '(navy + laranja) ≈ 8–9% da altura do quadro; frase 2 cobre ≈ 52–55% da altura da 1. '
                    'Mascote: bandeja hover SOB o torso (nunca nas mãos). '
                    'Paleta laranja GAT / cobre / navy / creme (SEM escrever códigos na arte; NUNCA escrever a sigla IA — sempre Inteligência Artificial). '
                    'LOGO: wordmark digital Gadget Apps top-left (prop foguete na mesa NÃO substitui). '
                    'Sem Lino/AC, sem azul DS. PROIBIDO mostrar tela de celular/tablet virada para a câmera. '
                    'HARD FAIL: corte reto horizontal entre cena e rodapé; retângulo creme chapado cortando objetos; void + mascote sticker; tip miúda; P1≈P2; '
                    'hex/# na tipografia; sigla IA; sem logo digital; clonar war-room/desk de outro post GAT.'
              : 'ESTRUTURA DA PEÇA (obrigatória): 1) local ÚNICO de entrega full-bleed (100% do quadro, sem corte reto embaixo); '
                    '2) tipografia do gancho no rodapé creme inferior fundido em DEGRADÊ VERTICAL GRADUAL (proibido corte reto horizontal); 3) logo digital + foguete prop. '
                    '${GadgetAppsCaptionBank.sceneBodyForIndex(gatBankIndex)} '
                    'TIP: rodapé creme (~22–25%) com transição gradual esfumada; frase 1 grande (navy+laranja); frase 2 cobre bem menor. '
                    'Paleta laranja GAT / navy / creme (SEM códigos # na tela; NUNCA escrever a sigla IA — sempre Inteligência Artificial). '
                    'LOGO: wordmark digital Gadget Apps top-left obrigatório. '
                    'Sem pessoas ou no máximo 1 profissional B2B sóbrio. Sem Lino, sem azul DS. PROIBIDO mostrar tela de celular/tablet para a câmera. '
                    'NARRATIVA VISUAL: ilustrar o gancho "${art.hook}" — cena deste índice, não a do post anterior. '
                    'HARD FAIL: corte reto horizontal entre cena e rodapé; tip miúda; P1≈P2; hex/#; sigla IA; sem logo digital; '
                    'clonar a mesma war-room/desk de outro pedido GAT.',
          // Gancho na arte = mesmo índice da cena e do pilar.
          // On-art hook = same scene and pillar index.
          hook: art.hook,
          support: art.support,
          // Tema sonoro GAT fixo (WAV no CF); cena muda pelo índice do banco.
          // Fixed GAT sonic theme (WAV in CF); scene changes by bank index.
          music: 'tema Gadget Apps tech instrumental, sem letra',
          // Narração alinhada ao mesmo índice do banco.
          // Narration aligned to the same bank index.
          narration: GadgetAppsCaptionBank.narrationForIndex(gatBankIndex),
          avoid:
              'Sem hype vazio; sem stock de aperto de mão; sem Lino/Anjelino; sem neon/roxo genérico; '
              'sem redesenhar o mascote oficial; sem legenda infantil ou slogan empilhado; '
              'sem cartaz infantil (void + logo canto + mascote sticker); '
              'sem fundo bokeh vazio; sem repetir a cena/gancho do post GAT anterior; '
              'legenda deve seguir o banco oficial GAT (índice tipográfico $gatBankIndex/${GadgetAppsCaptionBank.onArt.length}).',
        );
      }(),
      PostBrand.diariaSegura => () {
        final art = DiariaSeguraCaptionBank.onArt[dsBankIndex];
        final topic = DiariaSeguraCaptionBank.onArtTopics[dsBankIndex];
        final dsSceneBody = DiariaSeguraCaptionBank.sceneBodyForIndex(
          dsBankIndex,
        );
        return (
          // Linha editorial DS: contexto rotativo semanal (curiosidade / organização / cliente / segurança).
          // DS editorial line: weekly rotating context (curiosity / organization / client / safety).
          objective: userNote.trim().isEmpty
              ? 'DiáriaSegura — contexto "${topic.labelPt}": '
                    'conteúdo prático e direto para diaristas — '
                    'ângulo deste post: ${art.hook} ${art.support}'
              : userNote.trim(),
          scene: dsMascot
              ? 'ESTRUTURA DA PEÇA (obrigatória): 1) cena doméstica vivida full-bleed (100% do quadro, sem corte reto embaixo); '
                    '2) rodapé inferior com DEGRADÊ VERTICAL GRADUAL E SUAVE para a tipografia (PROIBIDO corte reto horizontal); 3) logo pequeno com margem. '
                    '$dsSceneBody '
                    'Mascote oficial DS (Style Reference) com contato físico no cenário. '
                    'NARRATIVA VISUAL: ilustrar "${art.hook}" / "${art.support}" — local ÚNICO deste índice. '
                    'PROIBIDO mostrar tela de celular/tablet para a câmera (se houver celular, só a parte de trás). '
                    'Paleta azul-céu DS / amarelo canário (destaques) / azul noite (SEM códigos # na tela). Sem Lino/AC, sem foguete GAT. '
                    'HARD FAIL: corte reto horizontal no rodapé; tela de celular visível; fundo azul vazio + logo + mascote colado; repetir sempre a mesma bancada de cozinha; '
                    'HARD FAIL: tipografia desconectada (frase 2 deve completar a 1).'
              : 'ESTRUTURA DA PEÇA (obrigatória): 1) cômodo/ação únicos deste índice full-bleed (100% do quadro, sem corte reto embaixo); '
                    '2) rodapé inferior com DEGRADÊ VERTICAL GRADUAL E SUAVE para a tipografia (PROIBIDO corte reto horizontal); 3) logo pequeno. '
                    '$dsSceneBody '
                    'Ilustração azul-céu com amarelo canário DS. '
                    'NARRATIVA VISUAL: ilustrar "${art.hook}" / "${art.support}" — local ÚNICO deste índice. '
                    'PROIBIDO mostrar tela de celular/tablet para a câmera (se houver celular, só a parte de trás). '
                    'Sem mascote DS (OFF). Sem Lino, sem creme AC, sem foguete GAT. '
                    'HARD FAIL: corte reto horizontal no rodapé; tela de celular visível; void azul + tip sem ação; repetir sempre a mesma cozinha; '
                    'HARD FAIL: tipografia desconectada (frase 2 deve completar a 1).',
          hook: art.hook,
          support: art.support,
          music: 'instrumento leve, sem letra, energia prática',
          narration: '${art.hook} ${art.support}',
          avoid:
              'Sem Lino/Anjelino; sem laranja AC; sem misturar identidade GAT; '
              'sem cartaz infantil / void azul com sticker; '
              'sem tipografia desconectada; '
              'sem repetir o mesmo cômodo/cena do post DS anterior; '
              'legenda deve seguir o banco oficial DS (contexto ${topic.labelPt}, tipografia $dsBankIndex/${DiariaSeguraCaptionBank.onArt.length}).',
        );
      }(),
    };

    // Motion palestra: usa gancho+apoio específicos (nunca a assinatura genérica da narração).
    // Lecture motion: uses specific hook+support (never the generic narration sign-off).
    final lectureScene = !motion
        ? seed.scene
        : acFeatureScene != null
        ? '${MotionLectureStrategy.sceneOverlayFeaturePt(mascotOn: useOfficialMascot, site: acTip != null && AngelsCareFeaturePosts.isSiteHook(acTip.hookOnArt))} ${seed.scene}'
        : '${MotionLectureStrategy.sceneOverlayPt(brand: brand, mascotOn: useOfficialMascot, narrationOrTip: '${seed.hook} ${seed.support}')} ${seed.scene}';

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

  /// Cena do post de funcionalidade: o app em uso é o herói; casa só de fundo.
  /// Feature-post scene: the app in use is the hero; the home is only backdrop.
  static String _acFeatureScenePt({
    required AngelsCareTipTheme theme,
    required bool lino,
    required String uniformLine,
  }) {
    final style = lino
        ? 'ESTILO: pessoas FOTOREALISTAS brasileiras de casting comercial pele clara/média '
              '(sem etnia minoritária/Afro default) — NÃO cartoon/CGI. '
              'Lino (mascote 3D oficial, OPCIONAL) pequeno no quadro, ancorado no móvel/chão '
              'com a mão no móvel ou no objeto, NUNCA voando nem sticker; '
              'LINO ROUPA: moletom laranja com logo AC, jeans claro, tênis branco, asas douradas, '
              'olhos âmbar, cabelo castanho ondulado (Style Reference). '
              '${BrandGoldenRule.linoSizeLockPt} '
        : 'ESTILO: mundo 3D CGI estilizado acolhedor — padrão da série sem Lino '
              '(NÃO fotoreal; pessoas, ambiente e app no mesmo render CGI). '
              'Gemini Apps: @angelscare. Sem Lino nesta peça. ';
    final site = theme.id.startsWith('ac_site_');
    final head = site
        ? 'PEÇA DE FUNCIONALIDADE DO SITE (o SITE no computador é o herói — NÃO é uma cena de cuidado genérica): '
              '1) PLANO PRINCIPAL: pessoa usando o site Angel\'s Care em um NOTEBOOK aberto na mesa, '
              'enquadrada DE FRENTE / 3/4 DE FRENTE (câmera do outro lado da mesa vendo APENAS A TAMPA TRASEIRA '
              'do notebook aberto), com a ação do CONTEXTO DA FUNCIONALIDADE; '
              'a pessoa olha para o notebook e usa o touchpad/teclado em ritmo calmo — '
              'TELA 100% OCULTA DA LENTE: PROIBIDO mostrar a tela, PROIBIDO câmera por cima do ombro, '
              'PROIBIDO virado de frente para a câmera ou interface inventada visível. '
        : 'PEÇA DE FUNCIONALIDADE DO APP (o APP no celular é o herói — NÃO é uma cena de cuidado genérica): '
              '1) PLANO PRINCIPAL: pessoa usando o app Angel\'s Care no CELULAR na mão, '
              'enquadrada DE FRENTE / 3/4 DE FRENTE vendo APENAS A PARTE DE TRÁS (capinha/traseira lisa) '
              'do celular, com a ação do CONTEXTO DA FUNCIONALIDADE; '
              'a pessoa olha para o celular e toca naturalmente — TELA 100% OCULTA DA LENTE: '
              'PROIBIDO mostrar a tela do celular, PROIBIDO câmera por cima do ombro, '
              'PROIBIDO virado de frente para a câmera, PROIBIDO tablet apoiado em pé na mesa ou '
              'ícones/blocos de interface visíveis. ';
    return '$head'
        '2) a casa BR acolhedora (creme/laranja) compõe o ambiente full-bleed até a base; '
        'NÃO virar cena genérica desconectada da função. '
        '3) tipografia da dica no rodapé inferior com DEGRADÊ VERTICAL GRADUAL E SUAVE (≤25% altura — PROIBIDO corte reto horizontal); 4) logo pequeno com margem. '
        'PROIBIDO TELAS INVENTADAS: zero ícones, cartões, gráficos, mapas ou balões visíveis em telas de aparelhos. '
        'CAST: exatamente o do CONTEXTO DA FUNCIONALIDADE (pode ser 1 só pessoa; não acrescentar '
        'assistido nem cuidador). Se houver toque de cuidado, SÓ o cuidador de uniforme toca o '
        'assistido 80+ (cabelo grisalho/branco); familiar NUNCA toca nem guia. '
        '$uniformLine'
        '$style'
        'CONTEXTO DA FUNCIONALIDADE (obrigatório — define cômodo + ação + quem usa o app): '
        '${theme.sceneContextEn}. '
        'TIPOGRAFIA: overlay no gancho EXATO do brief — NÃO escrita em objetos. Sem jogador/celebridade/hospital.';
  }
}
