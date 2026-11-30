import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/scene_direction.dart';
import '../../queue/domain/social_post.dart';
import 'imagineart_catalog.dart';

/// Resultado da decisão: brief normalizado + plano + confiança.
/// Decision outcome: normalized brief + plan + confidence.
class ImagineArtDecision {
  const ImagineArtDecision({
    required this.brief,
    required this.plan,
  });

  final CreativeBrief brief;
  final ImagineArtPlan plan;
}

/// Motor de decisão: o que gerar e com quais ferramentas ImagineArt.
/// Decision engine: what to generate and with which ImagineArt tools.
///
/// Prioridade: lock de marca > controle visual > economia de crédito.
/// Priority: brand lock > visual control > credit economy.
class ImagineArtRouter {
  const ImagineArtRouter();

  /// Decide e normaliza o brief (corrige inconsistências perigosas).
  /// Decides and normalizes the brief (fixes dangerous inconsistencies).
  ImagineArtDecision decideAndNormalize({
    required PostBrand brand,
    required PostFormat format,
    required CreativeBrief creativeBrief,
  }) {
    final fixes = <String>[];
    var brief = creativeBrief.normalizedFor(brand);

    // Reels = motion. Stories fica estático salvo narração/avatar/música.
    // Reels = motion. Stories stays static unless narration/avatar/music.
    if (format == PostFormat.reels && brief.pieceKind != PieceKind.motionVideo) {
      brief = brief.copyWith(pieceKind: PieceKind.motionVideo);
      fixes.add('Formato Reels → peça forçada para Motion/vídeo.');
    }
    if (format == PostFormat.feed &&
        brief.pieceKind == PieceKind.motionVideo &&
        !brief.audioPlan.needsNarration &&
        !brief.useTalkingAvatar) {
      // Feed com motion sem áudio costuma ser desperdício; preferir estático.
      // Feed motion without audio is often wasteful; prefer static.
      brief = brief.copyWith(pieceKind: PieceKind.staticImage);
      fixes.add(
        'Feed sem narração/avatar → Motion reduzido a Estático (economia + nitidez).',
      );
    }
    if (format == PostFormat.stories &&
        brief.pieceKind == PieceKind.motionVideo &&
        brief.audioPlan == AudioPlan.none &&
        !brief.useTalkingAvatar) {
      brief = brief.copyWith(pieceKind: PieceKind.staticImage);
      fixes.add(
        'Stories sem áudio → Estático (Stories motion sem trilha raramente vale o crédito).',
      );
    }

    // Avatar falante implica narração.
    // Talking avatar implies narration.
    if (brief.useTalkingAvatar && !brief.audioPlan.needsNarration) {
      brief = brief.copyWith(
        audioPlan: brief.audioPlan.needsMusic
            ? AudioPlan.musicAndNarration
            : AudioPlan.narrationOnly,
      );
      fixes.add('Avatar falante → plano de áudio ajustado para incluir narração.');
    }

    // Mascote oficial + avatar genérico: avatar vira narração, não troca de mascote.
    // Official mascot + generic avatar: avatar becomes narration, not mascot swap.
    if (brief.useAnjelino &&
        brief.useTalkingAvatar &&
        CreativeBrief.officialMascotAllowed(brand)) {
      fixes.add(
        '${CreativeBrief.officialMascotLabelPt(brand)} ativo: Avatar Studio '
        'genérico NÃO substitui o mascote; pipeline usa Style Reference + TTS.',
      );
    }

    // Feed: se não marcou mascote nem avatar, preferir mascote oficial (AC/GAT).
    // Feed: if neither mascot nor avatar, prefer official mascot (AC/GAT).
    if (CreativeBrief.officialMascotAllowed(brand) &&
        !brief.useAnjelino &&
        !brief.useTalkingAvatar &&
        format == PostFormat.feed) {
      brief = brief.copyWith(useAnjelino: true);
      fixes.add(
        '${brand.label} / Feed sem mascote definido → '
        '${CreativeBrief.officialMascotLabelPt(brand)} ligado (kit oficial).',
      );
    }

    // Recalcula diretrizes 1–11 após normalizar peça/Lino/áudio.
    // Recomputes direction locks 1–11 after normalizing piece/Lino/audio.
    brief = brief.copyWith(
      sceneDirection: SceneDirection.defaultsFor(brand: brand, brief: brief),
    );

    final plan = _buildPlan(
      brand: brand,
      format: format,
      brief: brief,
      autoFixesPt: fixes,
    );
    return ImagineArtDecision(brief: brief, plan: plan);
  }

  /// Atalho compatível: só o plano (já com brief normalizado internamente).
  /// Compatible shortcut: plan only (brief normalized internally).
  ImagineArtPlan decide({
    required PostBrand brand,
    required PostFormat format,
    required CreativeBrief creativeBrief,
  }) =>
      decideAndNormalize(
        brand: brand,
        format: format,
        creativeBrief: creativeBrief,
      ).plan;

  ImagineArtPlan _buildPlan({
    required PostBrand brand,
    required PostFormat format,
    required CreativeBrief brief,
    required List<String> autoFixesPt,
  }) {
    final steps = <ImagineArtStep>[];
    final rationale = <String>[];
    final blockers = <String>[...brief.validationErrors(brand)];

    final wantsMotion = brief.pieceKind == PieceKind.motionVideo;
    final wantsMusic = brief.audioPlan.needsMusic;
    final wantsNarration = brief.audioPlan.needsNarration;
    final talkingAvatar = brief.useTalkingAvatar && wantsNarration;
    final anjelino = brief.useAnjelino && CreativeBrief.anjelinoAllowed(brand);

    // Cena/objetivo vagos demais → bloqueia crédito mesmo se campos mínimos passam.
    // Scene/objective too vague → block credit even if minimum fields pass.
    if (_looksVague(brief.scene)) {
      blockers.add(
        'Cena ainda genérica demais para ImagineArt '
        '(cite fundo, enquadramento, onde fica logo/mascote/texto).',
      );
    }
    if (_looksVague(brief.objective)) {
      blockers.add(
        'Objetivo vago — diga o resultado desejado na cabeça de quem vê o post.',
      );
    }
    if (wantsNarration && brief.narrationScript.trim().length < 20) {
      blockers.add(
        'Roteiro de narração curto demais para TTS/Avatar (mín. ~20 caracteres úteis).',
      );
    }
    if (wantsMusic && _looksVague(brief.musicMood)) {
      blockers.add(
        'Clima da trilha vago — informe instrumento/energia/com ou sem letra.',
      );
    }

    rationale.add(
      wantsMotion
          ? 'Peça em motion (vídeo).'
          : 'Peça estática (imagem única).',
    );
    rationale.add('Formato de rede: ${format.label}.');
    rationale.add('Marca: ${brand.label} (kit visual travado).');
    if (anjelino) {
      rationale.add('Anjelino oficial obrigatório nesta peça.');
    }
    if (talkingAvatar) {
      rationale.add(
        anjelino
            ? 'Pedido de avatar falante reinterpretado como narração + Anjelino.'
            : 'Narração com avatar falante (Avatar Studio).',
      );
    }

    // ——— Montagem do pipeline ———
    // ——— Pipeline assembly ———
    if (anjelino && talkingAvatar) {
      steps.addAll(_anjelinoStillPipeline(motion: wantsMotion));
      steps.add(
        const ImagineArtStep(
          capability: ImagineArtCapability.textToSpeech,
          reasonPt:
              'Voice-over PT-BR. Anjelino não é substituído por Avatar/Lipsync genérico.',
        ),
      );
      rationale.add(
        'Controle de marca > Avatar Studio: mascote oficial + TTS.',
      );
    } else if (talkingAvatar) {
      steps.add(
        const ImagineArtStep(
          capability: ImagineArtCapability.avatarStudio,
          reasonPt:
              'Talking avatar: fala o roteiro com personagem consistente (Avatar Studio).',
        ),
      );
      // Lipsync só como reforço se depois houver face fixa aprovada — não gasta agora.
      // Lipsync only as follow-up if a fixed face is approved later — don't spend now.
      rationale.add(
        'Avatar Studio concentra vídeo+fala; evita Create Image + Lipsync em série no 1º gasto.',
      );
    } else if (!wantsMotion) {
      if (anjelino) {
        steps.add(
          const ImagineArtStep(
            capability: ImagineArtCapability.styleReference,
            reasonPt:
                'Referência oficial do Anjelino (não redesenhar / não blob).',
          ),
        );
      }
      steps.add(
        ImagineArtStep(
          capability: ImagineArtCapability.createImage,
          reasonPt: anjelino
              ? 'Frame estático AC com Anjelino, paleta creme/laranja e textos da peça.'
              : 'Frame estático ${format.label} com kit de ${brand.label}.',
        ),
      );
      if (wantsNarration) {
        steps.add(
          const ImagineArtStep(
            capability: ImagineArtCapability.textToSpeech,
            reasonPt: 'Voice-over sobre imagem (Stories/carrossel com áudio).',
          ),
        );
      }
      rationale.add(
        'Create Image dá controle de tipografia/logo melhor que Text to Video.',
      );
    } else {
      // Motion com controle de marca: SEMPRE frame → Image to Video (não Text to Video 1º).
      // Brand-controlled motion: ALWAYS keyframe → Image to Video (not Text to Video first).
      if (anjelino) {
        steps.add(
          const ImagineArtStep(
            capability: ImagineArtCapability.styleReference,
            reasonPt: 'Anjelino oficial no frame-chave antes de animar.',
          ),
        );
      }
      steps.add(
        ImagineArtStep(
          capability: ImagineArtCapability.createImage,
          reasonPt:
              'Frame-chave travado na identidade ${brand.label} (texto/logo legíveis).',
        ),
      );
      steps.add(
        const ImagineArtStep(
          capability: ImagineArtCapability.imageToVideo,
          reasonPt:
              'Animar o frame aprovado. Text to Video é fallback só se o frame falhar '
              '(pior controle de marca).',
        ),
      );
      if (wantsNarration) {
        steps.add(
          const ImagineArtStep(
            capability: ImagineArtCapability.textToSpeech,
            reasonPt: 'Narração sincronizável ao motion.',
          ),
        );
      }
      rationale.add(
        'Image to Video preserva o lock visual do frame; Text to Video é 2ª opção.',
      );
    }

    if (wantsMusic) {
      steps.add(
        ImagineArtStep(
          capability: ImagineArtCapability.music,
          reasonPt: 'Trilha: ${brief.musicMood.trim()}.',
        ),
      );
      rationale.add('Música só depois do visual/narração definidos.');
    }

    // Upscale: só Feed estático sem avatar (etapa final cara — opcional na revisão).
    // Upscale: only static Feed without avatar (expensive final step — optional in review).
    if (!wantsMotion &&
        !talkingAvatar &&
        format == PostFormat.feed &&
        steps.any((s) => s.capability == ImagineArtCapability.createImage)) {
      steps.add(
        const ImagineArtStep(
          capability: ImagineArtCapability.imageUpscale,
          reasonPt:
              'Upscale só após você aprovar o frame (evita upscale de rascunho ruim). '
              'Nesta build o passo fica no plano; execução real será pós-aprovação visual.',
        ),
      );
    }

    // Confiança.
    // Confidence.
    var confidence = DecisionConfidence.high;
    if (autoFixesPt.isNotEmpty) {
      confidence = DecisionConfidence.medium;
      rationale.add('Brief foi auto-ajustado: ${autoFixesPt.length} correção(ões).');
    }
    if (blockers.isNotEmpty) {
      confidence = DecisionConfidence.low;
    } else if (brief.scene.trim().length < 40 ||
        brief.hookOnArt.trim().length < 6) {
      confidence = DecisionConfidence.medium;
      rationale.add(
        'Detalhamento mínimo ok, mas cena/gancho ainda curtos — revise antes do crédito.',
      );
    }
    if (talkingAvatar && anjelino) {
      // Decisão deliberada e segura, mas híbrida.
      // Deliberate safe hybrid decision.
      if (confidence == DecisionConfidence.high) {
        confidence = DecisionConfidence.medium;
      }
    }

    final creditParts = <String>[
      '${steps.length} etapa(s) planejada(s)',
      if (steps.any((s) =>
          s.capability == ImagineArtCapability.imageToVideo ||
          s.capability == ImagineArtCapability.textToVideo ||
          s.capability == ImagineArtCapability.avatarStudio))
        'vídeo consome mais crédito que imagem',
      if (steps.any((s) =>
          s.capability == ImagineArtCapability.music ||
          s.capability == ImagineArtCapability.textToSpeech))
        'áudio é cobrança à parte',
      if (!confidence.allowsCreditSpend)
        'confiança baixa — NÃO gaste crédito até corrigir os bloqueios',
    ];

    return ImagineArtPlan(
      steps: steps,
      summaryPt: _summary(
        brand: brand,
        format: format,
        wantsMotion: wantsMotion,
        talkingAvatar: talkingAvatar,
        anjelino: anjelino,
        wantsMusic: wantsMusic,
        wantsNarration: wantsNarration,
      ),
      creditWarningPt: creditParts.join('; '),
      confidence: confidence,
      rationalePt: rationale,
      blockersPt: blockers,
      autoFixesPt: autoFixesPt,
    );
  }

  List<ImagineArtStep> _anjelinoStillPipeline({required bool motion}) {
    return [
      const ImagineArtStep(
        capability: ImagineArtCapability.styleReference,
        reasonPt:
            'Travamento do Anjelino oficial (asset do kit). Proibido AI Influencer no lugar.',
      ),
      const ImagineArtStep(
        capability: ImagineArtCapability.createImage,
        reasonPt:
            'Frame com Anjelino + paleta AC (#E67E22 / #FFF8F5) + textos da peça.',
      ),
      if (motion)
        const ImagineArtStep(
          capability: ImagineArtCapability.imageToVideo,
          reasonPt:
              'Motion leve (respiração/asa). Mantém o mascote; sem redesenho.',
        ),
    ];
  }

  bool _looksVague(String raw) {
    final t = raw.trim().toLowerCase();
    if (t.length < 24) return true;
    const weak = [
      'bonito',
      'legal',
      'moderno',
      'padrão',
      'o de sempre',
      'qualquer',
      'teste',
      'asdf',
    ];
    return weak.any(t.contains) && t.length < 50;
  }

  String _summary({
    required PostBrand brand,
    required PostFormat format,
    required bool wantsMotion,
    required bool talkingAvatar,
    required bool anjelino,
    required bool wantsMusic,
    required bool wantsNarration,
  }) {
    if (anjelino && talkingAvatar) {
      return '${brand.label}/${format.label}: Anjelino oficial + voice-over '
          '(Avatar genérico bloqueado).';
    }
    if (talkingAvatar) {
      return '${brand.label}/${format.label}: Avatar Studio (narração falada).';
    }
    if (!wantsMotion && !wantsNarration && !wantsMusic) {
      return '${brand.label}/${format.label}: imagem estática (Create Image'
          '${anjelino ? ' + Style Reference' : ''}).';
    }
    if (wantsMotion) {
      return '${brand.label}/${format.label}: frame → Image to Video'
          '${wantsNarration ? ' + TTS' : ''}'
          '${wantsMusic ? ' + Music' : ''}.';
    }
    return '${brand.label}/${format.label}: imagem'
        '${wantsNarration ? ' + TTS' : ''}'
        '${wantsMusic ? ' + Music' : ''}.';
  }
}
