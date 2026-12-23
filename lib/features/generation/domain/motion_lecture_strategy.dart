import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/social_post.dart';

/// Estratégia de motion em formato palestra didática (Publisher).
/// Motion strategy as didactic lecture format (Publisher).
///
/// Premissas permanentes:
/// Permanent premises:
/// - Apresentação simples, com a identidade visual da marca em primeiro plano.
/// - Simple presentation, brand visual identity in the foreground.
/// - Só o narrador fala (atores humanos nunca narram / lip-sync).
/// - Only the narrator speaks (human actors never narrate / lip-sync).
/// - Contexto da narração pode aparecer em fundo real em movimento, desfocado e secundário.
/// - Narration context may appear as real moving background, blurred and secondary.
/// - Mascote (se ON) = apresentador didático; menos atores em destaque.
/// - Mascot (if ON) = didactic presenter; fewer actors in focus.
abstract final class MotionLectureStrategy {
  static const statementPt =
      'Vídeo em formato palestra simples: identidade visual da marca em destaque; '
      'narrador em off (atores não falam); tipografia/informação clara; '
      'fundo contextual opcional em movimento real, desfocado e sem roubar atenção da apresentação; '
      'mascote como apresentador quando ligado.';

  static const statementEn =
      'SIMPLE LECTURE-FORMAT VIDEO (NON-NEGOTIABLE): brand visual identity leads '
      '(logo, palette, typography, official mascot if ON) as a clean presentation layer. '
      'Off-camera narrator only (human actors NEVER speak or lip-sync). '
      'On-image tip/hook typography stays fully readable from FIRST to LAST frame '
      '(entire clip — never fades or disappears mid-motion). '
      'Keep the foreground presentation simple — tip cards, logo, mascot presenter, '
      'sparse props — not a crowded drama scene. '
      'OPTIONAL contextual BACKGROUND plate: real-life soft motion matching the tip '
      '(e.g. mobility → people walking behind; organization → hands sorting quietly), '
      'shot as real footage look, heavily blurred / shallow depth of field / bokeh, '
      'low contrast, NEVER sharper or more attention-grabbing than the presentation. '
      'Background must stay secondary atmosphere — no readable faces competing with tip text.';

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

  /// Premissa: sem motion criativo — sempre still→MP4 estático.
  /// Premise: no creative motion — always still→static MP4.
  static MotionStyle motionStyleForLectureSlot(int slotIndex) {
    return MotionStyle.simpleFromStill;
  }

  /// Ação / tema visual no plano de apresentação (PT).
  /// Presentation-plane visual theme (PT).
  static String visualActionFromNarrationPt(String narrationOrTip) {
    final t = narrationOrTip.toLowerCase();
    if (t.contains('organiz') ||
        t.contains('rotina') ||
        t.contains('quadro') ||
        t.contains('horário') ||
        t.contains('anote')) {
      return 'apresentação simples sobre organização/rotina '
          '(agenda do app / tip card na identidade da marca — não cartaz na parede)';
    }
    if (t.contains('queda') ||
        t.contains('caminh') ||
        t.contains('mobil') ||
        t.contains('transfer') ||
        t.contains('banheiro') ||
        t.contains('corredor') ||
        t.contains('chinelo')) {
      return 'apresentação simples sobre mobilidade segura '
          '(tip card + gesto didático do apresentador)';
    }
    if (t.contains('uniforme') ||
        t.contains('scrub') ||
        t.contains('plantão')) {
      return 'apresentação simples sobre método/uniforme profissional';
    }
    if (t.contains('água') || t.contains('hidrat') || t.contains('gole')) {
      return 'apresentação simples sobre hidratação cuidadosa';
    }
    if (t.contains('avise') ||
        t.contains('comunic') ||
        t.contains('escute') ||
        t.contains('frase') ||
        t.contains('diga')) {
      return 'apresentação simples sobre comunicação calma';
    }
    if (t.contains('toque') || t.contains('carinho') || t.contains('apoio')) {
      return 'apresentação simples sobre toque seguro / apoio';
    }
    if (t.contains('limpeza') ||
        t.contains('limpar') ||
        t.contains('organizar a casa') ||
        t.contains('diarista')) {
      return 'apresentação simples sobre limpeza prática';
    }
    if (t.contains('mito') || t.contains('verdade')) {
      return 'contraste visual claro entre mito e prática real de negócio';
    }
    if (t.contains('pergunta') ||
        t.contains('copia e cola') ||
        t.contains('relatório') ||
        t.contains('planilha')) {
      return 'cena concreta eliminando retrabalho operacional com Inteligência Artificial';
    }
    if (t.contains('colega novo') ||
        t.contains('5 tarefas') ||
        t.contains('cinco tarefas') ||
        t.contains('revis') ||
        t.contains('confer') ||
        t.contains('adoção')) {
      return 'dica prática aplicada pela equipe no dia a dia';
    }
    if (t.contains('orquestr') ||
        t.contains('cozinha') ||
        t.contains('posto') ||
        t.contains('ferramentas soltas')) {
      return 'ferramentas conectadas trabalhando em sequência coordenada';
    }
    if (t.contains('método') ||
        t.contains('entrega') ||
        t.contains('processo') ||
        t.contains('mapeie') ||
        t.contains('fluxo')) {
      return 'apresentação simples sobre método/entrega (fluxo limpo antes da automação)';
    }
    if (t.contains('luva') ||
        t.contains('misture') ||
        t.contains('janela') ||
        t.contains('eletrônico')) {
      return 'hábito prático de segurança e proteção na limpeza';
    }
    if (t.contains('cliente') ||
        t.contains('encaixe') ||
        t.contains('combinado') ||
        t.contains('guardar')) {
      return 'alinhamento claro de agenda, valor e combinado da diária';
    }
    return 'ação concreta específica deste post na identidade visual da marca';
  }

  /// Placa de fundo contextual (opcional), sempre secundária e desfocada.
  /// Optional contextual background plate — always secondary and blurred.
  static String backgroundPlateFromNarrationPt(String narrationOrTip) {
    final t = narrationOrTip.toLowerCase();
    if (t.contains('queda') ||
        t.contains('caminh') ||
        t.contains('mobil') ||
        t.contains('transfer') ||
        t.contains('corredor') ||
        t.contains('chinelo') ||
        t.contains('banheiro')) {
      return 'vídeo real desfocado de pessoas caminhando / trajeto doméstico '
          'atrás da apresentação (bokeh, sem rostos nítidos)';
    }
    if (t.contains('organiz') ||
        t.contains('rotina') ||
        t.contains('quadro') ||
        t.contains('horário') ||
        t.contains('anote')) {
      return 'vídeo real desfocado de pessoa segurando celular visto APENAS por trás '
          '(capinha traseira, tela 100% oculta para a câmera — app, não quadro na parede)';
    }
    if (t.contains('uniforme') ||
        t.contains('scrub') ||
        t.contains('plantão')) {
      return 'vídeo real desfocado de ambiente de cuidado domiciliar calmo '
          '(uniforme/gesto só como atmosfera, sem protagonismo)';
    }
    if (t.contains('água') || t.contains('hidrat') || t.contains('gole')) {
      return 'vídeo real desfocado de copo d’água / gesto de oferecer água '
          '(bokeh, secundário)';
    }
    if (t.contains('avise') ||
        t.contains('comunic') ||
        t.contains('escute') ||
        t.contains('frase') ||
        t.contains('diga')) {
      return 'vídeo real desfocado de conversa acolhedora em casa '
          '(sem lip-sync, sem rostos nítidos competindo)';
    }
    if (t.contains('limpeza') ||
        t.contains('limpar') ||
        t.contains('organizar a casa') ||
        t.contains('diarista')) {
      return 'vídeo real desfocado de limpeza doméstica prática '
          '(panos/superfície em bokeh)';
    }
    if (t.contains('mito') || t.contains('verdade')) {
      return 'ambiente de operação real desfocado ao fundo '
          '(contraste entre discurso e rotina prática, sem dashboard legível)';
    }
    if (t.contains('pergunta') ||
        t.contains('copia e cola') ||
        t.contains('relatório') ||
        t.contains('planilha')) {
      return 'mesa operacional real desfocada ao fundo '
          '(atendimento/backoffice em ação silenciosa, sem texto pequeno legível)';
    }
    if (t.contains('colega novo') ||
        t.contains('5 tarefas') ||
        t.contains('cinco tarefas') ||
        t.contains('revis') ||
        t.contains('confer') ||
        t.contains('adoção')) {
      return 'dupla ou equipe em reunião rápida desfocada ao fundo '
          '(colaboração humana em bokeh suave)';
    }
    if (t.contains('orquestr') ||
        t.contains('cozinha') ||
        t.contains('posto') ||
        t.contains('ferramentas soltas')) {
      return 'estações de trabalho conectadas em profundidade desfocada '
          '(passagem fluida de etapa em bokeh)';
    }
    if (t.contains('método') ||
        t.contains('entrega') ||
        t.contains('processo') ||
        t.contains('mapeie') ||
        t.contains('fluxo')) {
      return 'vídeo real desfocado de workspace / fluxo de trabalho sóbrio '
          '(bokeh corporativo, sem dashboard legível)';
    }
    if (t.contains('luva') ||
        t.contains('misture') ||
        t.contains('janela') ||
        t.contains('eletrônico')) {
      return 'ambiente doméstico ventilado e iluminado em bokeh suave '
          '(proteção e cuidado prático)';
    }
    if (t.contains('cliente') ||
        t.contains('encaixe') ||
        t.contains('combinado') ||
        t.contains('guardar')) {
      return 'entrada/sala de apartamento BR clara em bokeh suave '
          '(organização da rotina da diária)';
    }
    return 'vídeo real contextual desfocado alinhado à dica '
        '(atmosfera só — nunca mais nítido que a apresentação)';
  }

  /// Bloco EN para o prompt de still/motion.
  /// EN block for the still/motion prompt.
  static String promptLockEn({
    required bool mascotOn,
    required String narrationOrTip,
  }) {
    final action = visualActionFromNarrationPt(narrationOrTip);
    final bg = backgroundPlateFromNarrationPt(narrationOrTip);
    return '$statementEn '
        'STRUCTURED MOTION LOCK: dense lived world ≥70% of frame; tip/presentation '
        'in the lower third (≤25% height); small logo with margin. '
        'PRESENTATION: "$action" using brand kit look (colors, logo, series style). '
        'REQUIRED dense plate: "$bg" — never empty void / full-frame abstract bokeh. '
        'Humans are SILENT (no mouth animation for dialogue). '
        '${mascotOn ? 'Mascot presents FROM INSIDE the scene (not a floating sticker). ' : ''}'
        'FORBIDDEN kids-poster: corner logo + hero cutout + tip on empty wallpaper.';
  }

  /// Overlay de motion para post de funcionalidade do app (sem "agenda de cuidado" genérica).
  /// Motion overlay for an app-feature post (no generic "care agenda" backdrop).
  static String sceneOverlayFeaturePt({
    required bool mascotOn,
    bool site = false,
  }) {
    return 'FORMATO MOTION (funcionalidade do ${site ? 'site' : 'app'}): plano principal = pessoa usando o '
        '${site ? 'notebook aberto (visto apenas pela tampa traseira, tela 100% oculta da câmera)' : 'celular na mão (visto APENAS por trás/capinha traseira, tela 100% oculta da câmera — PROIBIDO mostrar a tela ou tablet em pé)'}; '
        'tipografia no rodapé inferior com degradê vertical suave (sem corte reto); só NARRADOR em off — '
        'atores NÃO falam / sem lip-sync, mas se movimentam naturalmente o clipe todo '
        '(piscar, respirar, olhar, pequenos gestos). '
        'Câmera estável em movimento contínuo (push-in lento ou paralaxe). '
        '${mascotOn ? 'Lino participa DENTRO da cena, pequeno (não sticker). ' : ''}'
        'Proibido cartaz infantil (logo canto + herói colado + tip no vazio).';
  }

  /// Overlay PT para embutir na `scene` do brief (motion).
  /// PT overlay to embed in the brief `scene` (motion).
  static String sceneOverlayPt({
    required PostBrand brand,
    required bool mascotOn,
    required String narrationOrTip,
  }) {
    final action = visualActionFromNarrationPt(narrationOrTip);
    final bg = backgroundPlateFromNarrationPt(narrationOrTip);
    final mascotLabel = CreativeBrief.officialMascotLabelPt(brand);
    return 'FORMATO MOTION ESTRUTURADO: cena elaborada em 1º plano (≥70% quadro); '
        'tipografia/apresentação no terço inferior; só NARRADOR em off — '
        'atores NÃO falam / sem lip-sync. '
        'Ação visual: $action. '
        'As PESSOAS se movimentam naturalmente o clipe todo (piscar, respirar, olhar, pequenos '
        'gestos, sorriso de boca fechada) — nunca foto parada só com a câmera mexendo. '
        'Placa de fundo VIVIDA (obrigatória, densa): $bg — nunca void/bokeh vazio. '
        'Câmera estável em movimento contínuo sob a tipografia. '
        '${mascotOn ? '$mascotLabel participa DENTRO da cena (não sticker). ' : ''}'
        'Proibido cartaz infantil (logo canto + herói colado + tip no vazio).';
  }
}
