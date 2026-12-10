import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/social_post.dart';

/// Estratégia de motion em formato palestra didática (Publisher).
/// Motion strategy as didactic lecture format (Publisher).
///
/// Premissas permanentes:
/// Permanent premises:
/// - Só o narrador fala (atores humanos nunca narram / lip-sync).
/// - Only the narrator speaks (human actors never narrate / lip-sync).
/// - Cena visual = mesmo contexto da narração (organizar ↔ organizar, etc.).
/// - Visual scene = same context as the narration (organize ↔ organizing, etc.).
/// - Menos atores; mais informação em movimento; mascote como apresentador.
/// - Fewer actors; more information in motion; mascot as presenter.
abstract final class MotionLectureStrategy {
  static const statementPt =
      'Vídeo em formato palestra didática: narrador em off (atores não falam); '
      'cena alinhada à narração; poucos humanos em ação contextual; '
      'mascote como apresentador quando ligado; tipografia/informação em movimento.';

  static const statementEn =
      'LECTURE-FORMAT VIDEO (NON-NEGOTIABLE): off-camera narrator only '
      '(human actors NEVER speak or lip-sync). '
      'Visual scene MUST match narration context '
      '(e.g. organization tip → people organizing; mobility tip → assisted movement). '
      'Fewer humans; more moving information (props, tip cards, diagrams). '
      'When the official mascot is ON, mascot is the didactic presenter; '
      'humans are silent support doing the tip action in the background.';

  /// Áudio preferido no motion (sempre com narrador; música opcional por baixo).
  /// Preferred motion audio (always with narrator; optional bed underneath).
  static AudioPlan audioForMotionSlot(int slotIndex) {
    const cycle = <AudioPlan>[
      AudioPlan.narrationOnly,
      AudioPlan.musicAndNarration,
      AudioPlan.narrationOnly,
    ];
    final i = slotIndex < 0 ? 0 : slotIndex;
    return cycle[i % cycle.length];
  }

  /// Mascote mais frequente no motion didático (~2/3).
  /// Mascot more often in didactic motion (~2/3).
  static bool preferMascotForMotionSlot({
    required PostBrand brand,
    required int slotIndex,
  }) {
    if (!CreativeBrief.officialMascotAllowed(brand)) return false;
    final i = slotIndex < 0 ? 0 : slotIndex;
    return i % 3 != 2;
  }

  /// Motion de palestra = sempre cena completa (narrador + info em movimento).
  /// Lecture motion = always full scene (narrator + information in motion).
  static MotionStyle motionStyleForLectureSlot(int slotIndex) {
    // Float de still não carrega narrador didático — fora da estratégia palestra.
    // Still-float cannot carry didactic narrator — outside lecture strategy.
    return MotionStyle.fullScene;
  }

  /// Ação visual derivada da narração/dica (PT) para travar contexto.
  /// Visual action derived from narration/tip (PT) to lock context.
  static String visualActionFromNarrationPt(String narrationOrTip) {
    final t = narrationOrTip.toLowerCase();
    if (t.contains('organiz') ||
        t.contains('rotina') ||
        t.contains('quadro') ||
        t.contains('horário') ||
        t.contains('anote')) {
      return 'organizar rotina: quadro/lista visível, mãos arrumando itens com calma';
    }
    if (t.contains('queda') ||
        t.contains('caminh') ||
        t.contains('mobil') ||
        t.contains('transfer') ||
        t.contains('banheiro') ||
        t.contains('corredor') ||
        t.contains('chinelo')) {
      return 'mobilidade segura: apoiar o assistido a caminhar / caminho livre / luz no trajeto';
    }
    if (t.contains('uniforme') || t.contains('scrub') || t.contains('plantão')) {
      return 'método profissional: cuidador em uniforme demonstrando o gesto da dica (mudo)';
    }
    if (t.contains('água') || t.contains('hidrat') || t.contains('gole')) {
      return 'hidratação: oferecer água em goles, gesto cuidadoso';
    }
    if (t.contains('avise') ||
        t.contains('comunic') ||
        t.contains('escute') ||
        t.contains('frase') ||
        t.contains('diga')) {
      return 'comunicação calma: gesto de explicar o próximo passo (sem lip-sync)';
    }
    if (t.contains('toque') || t.contains('carinho') || t.contains('apoio')) {
      return 'toque seguro só com o assistido; espaço claro entre adultos';
    }
    if (t.contains('limpeza') ||
        t.contains('limpar') ||
        t.contains('organizar a casa') ||
        t.contains('diarista')) {
      return 'limpeza prática: mãos e utensílios em ação didática';
    }
    if (t.contains('método') ||
        t.contains('entrega') ||
        t.contains('processo') ||
        t.contains('orquestra')) {
      return 'método B2B: diagrama/ciclo em movimento; mascote ou prop guiando a etapa';
    }
    return 'demonstrar a dica com props e gestos claros alinhados ao texto da narração';
  }

  /// Bloco EN para o prompt de still/motion.
  /// EN block for the still/motion prompt.
  static String promptLockEn({
    required bool mascotOn,
    required String narrationOrTip,
  }) {
    final action = visualActionFromNarrationPt(narrationOrTip);
    return '$statementEn '
        'NARRATION→SCENE LOCK: visual action must read as "$action". '
        'Humans are SILENT (no mouth animation for dialogue). '
        '${mascotOn ? 'Mascot is the lecture presenter (gesturing/teaching). ' : ''}'
        'Prefer sparse cast: mascot + at most one silent human doing the tip action, '
        'or tip-led props/infographics without a crowd.';
  }

  /// Overlay PT para embutir na `scene` do brief (motion).
  /// PT overlay to embed in the brief `scene` (motion).
  static String sceneOverlayPt({
    required PostBrand brand,
    required bool mascotOn,
    required String narrationOrTip,
  }) {
    final action = visualActionFromNarrationPt(narrationOrTip);
    final mascotLabel = CreativeBrief.officialMascotLabelPt(brand);
    return 'FORMATO PALESTRA DIDÁTICA (motion): só NARRADOR em off — '
        'atores humanos NÃO falam e NÃO fazem lip-sync. '
        'Ação visual obrigatória alinhada à narração: $action. '
        'Poucos humanos (no máximo 1 em apoio mudo) OU só props/informação em movimento. '
        '${mascotOn ? '$mascotLabel como apresentador didático (gesto de palestra/aula). ' : ''}'
        'Priorize tipografia/informação animável e demonstração da dica — não novela coral.';
  }
}
