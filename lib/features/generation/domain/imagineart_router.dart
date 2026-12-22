import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/scene_direction.dart';
import '../../queue/domain/social_post.dart';
import 'brand_voice_profile.dart';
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
    // Animação simples a partir do still mantém motion mesmo em Feed/Stories.
    // Simple still animation keeps motion even on Feed/Stories.
    final keepSimpleMotion =
        brief.motionStyle == MotionStyle.simpleFromStill;
    if (format == PostFormat.feed &&
        brief.pieceKind == PieceKind.motionVideo &&
        !brief.audioPlan.needsNarration &&
        !brief.useTalkingAvatar &&
        !keepSimpleMotion) {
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
        !brief.useTalkingAvatar &&
        !keepSimpleMotion) {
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

    // Narração exigida sem roteiro → preenche padrão da marca (evita bloqueio vazio).
    // Narration required without script → fill brand default (avoids empty blocker).
    if (brief.audioPlan.needsNarration &&
        brief.narrationScript.trim().length < 20) {
      final fallback = defaultNarrationScript(brand);
      brief = brief.copyWith(narrationScript: fallback);
      fixes.add(
        'Roteiro de narração preenchido com texto padrão da marca '
        '(revise se quiser outro).',
      );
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

    // Mascote NÃO é auto-ligado: só entra se o operador marcar no brief.
    // Mascot is NOT auto-enabled: only when the operator opts in on the brief.

    // Cast inválido (voz de mascote sem mascote) → narrador masculino.
    // Invalid cast (mascot voice without mascot) → male narrator.
    if (brief.voiceCast.usesMascotVoice && !brief.useAnjelino) {
      brief = brief.copyWith(voiceCast: VoiceCast.narratorOnly);
      fixes.add(
        'Quem fala ajustado para "Só narrador" (voz masculina) — '
        'mascote oficial está desligado.',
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
    final simpleFromStill =
        wantsMotion && brief.motionStyle == MotionStyle.simpleFromStill;
    final wantsMusic = brief.audioPlan.needsMusic && !simpleFromStill;
    final wantsSfx = simpleFromStill;
    final wantsNarration =
        brief.audioPlan.needsNarration && !simpleFromStill;
    final talkingAvatar =
        brief.useTalkingAvatar && wantsNarration && !simpleFromStill;
    final anjelino = brief.useAnjelino && CreativeBrief.anjelinoAllowed(brand);
    final durationSec = brief.videoDuration.seconds;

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
          ? (simpleFromStill
              ? 'Animação simples a partir do still (${durationSec}s).'
              : 'Peça em motion completo (vídeo ${durationSec}s).')
          : 'Peça estática (imagem única).',
    );
    rationale.add('Formato de rede: ${format.label}.');
    rationale.add('Marca: ${brand.label} (kit visual travado).');
    if (anjelino) {
      rationale.add(
        '${CreativeBrief.officialMascotLabelPt(brand)} oficial obrigatório nesta peça.',
      );
    }
    if (talkingAvatar) {
      rationale.add(
        anjelino
            ? 'Pedido de avatar falante reinterpretado como narração + '
                '${CreativeBrief.officialMascotLabelPt(brand)}.'
            : 'Narração com avatar falante (Avatar Studio).',
      );
    }

    // ——— Montagem do pipeline ———
    // ——— Pipeline assembly ———
    if (simpleFromStill) {
      // Still aprovado → Image to Video leve + SFX (sem recriar frame).
      // Approved still → light Image to Video + SFX (no frame recreate).
      steps.add(
        ImagineArtStep(
          capability: ImagineArtCapability.imageToVideo,
          reasonPt:
              'Animar o still aprovado por ${durationSec}s: só movimentos básicos '
              'nos objetos (float/shimmer/pulse); tipografia e logo idênticos até o '
              'último frame; sem fade/reescrita de texto; sem reframe.',
        ),
      );
      steps.add(
        ImagineArtStep(
          capability: ImagineArtCapability.soundEffects,
          reasonPt:
              'SFX curto (${brief.musicMood.trim().isEmpty ? 'digital, fade rápido' : brief.musicMood.trim()}).',
        ),
      );
      rationale.add(
        'Animação simples: I2V no still + SFX — sem Create Image / sem narração.',
      );
    } else if (anjelino && talkingAvatar) {
      steps.addAll(
        _officialMascotStillPipeline(brand: brand, motion: wantsMotion),
      );
      steps.add(
        ImagineArtStep(
          capability: ImagineArtCapability.textToSpeech,
          reasonPt: _ttsReasonPt(
            brand,
            officialMascotOn: anjelino,
            voiceCast: brief.voiceCast,
          ),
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
          ImagineArtStep(
            capability: ImagineArtCapability.styleReference,
            reasonPt:
                'Referência oficial de ${CreativeBrief.officialMascotLabelPt(brand)} '
                '(não redesenhar / não blob).',
          ),
        );
      }
      steps.add(
        ImagineArtStep(
          capability: ImagineArtCapability.createImage,
          reasonPt: anjelino
              ? 'Frame estático ${brand.label} com '
                  '${CreativeBrief.officialMascotLabelPt(brand)} e textos da peça.'
              : 'Frame estático ${format.label} com kit de ${brand.label}.',
        ),
      );
      if (wantsNarration) {
        steps.add(
          ImagineArtStep(
            capability: ImagineArtCapability.textToSpeech,
            reasonPt: _ttsReasonPt(
              brand,
              officialMascotOn: anjelino,
              voiceCast: brief.voiceCast,
            ),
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
          ImagineArtStep(
            capability: ImagineArtCapability.styleReference,
            reasonPt:
                '${CreativeBrief.officialMascotLabelPt(brand)} oficial no '
                'frame-chave antes de animar.',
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
        ImagineArtStep(
          capability: ImagineArtCapability.imageToVideo,
          reasonPt:
              'Animar o frame aprovado por ${durationSec}s. Text to Video é fallback '
              'só se o frame falhar (pior controle de marca).',
        ),
      );
      if (wantsNarration) {
        steps.add(
          ImagineArtStep(
            capability: ImagineArtCapability.textToSpeech,
            reasonPt: _ttsReasonPt(
              brand,
              officialMascotOn: anjelino,
              voiceCast: brief.voiceCast,
            ),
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
    if (wantsSfx &&
        !steps.any((s) => s.capability == ImagineArtCapability.soundEffects)) {
      steps.add(
        ImagineArtStep(
          capability: ImagineArtCapability.soundEffects,
          reasonPt: 'SFX curto alinhado ao still (${durationSec}s).',
        ),
      );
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
        simpleFromStill: simpleFromStill,
        durationSec: durationSec,
        talkingAvatar: talkingAvatar,
        anjelino: anjelino,
        wantsMusic: wantsMusic || wantsSfx,
        wantsNarration: wantsNarration,
      ),
      creditWarningPt: creditParts.join('; '),
      confidence: confidence,
      rationalePt: rationale,
      blockersPt: blockers,
      autoFixesPt: autoFixesPt,
    );
  }

  /// Pipeline still com mascote oficial da marca (Style Reference + Create Image).
  /// Still pipeline with the brand official mascot (Style Reference + Create Image).
  List<ImagineArtStep> _officialMascotStillPipeline({
    required PostBrand brand,
    required bool motion,
  }) {
    final label = CreativeBrief.officialMascotLabelPt(brand);
    return [
      ImagineArtStep(
        capability: ImagineArtCapability.styleReference,
        reasonPt:
            'Travamento de $label oficial (asset do kit). Proibido AI Influencer no lugar.',
      ),
      ImagineArtStep(
        capability: ImagineArtCapability.createImage,
        reasonPt:
            'Frame com $label + identidade ${brand.label} + textos da peça.',
      ),
      if (motion)
        const ImagineArtStep(
          capability: ImagineArtCapability.imageToVideo,
          reasonPt:
              'Motion leve. Mantém o mascote; sem redesenho.',
        ),
    ];
  }

  /// Motivo do passo TTS conforme VoiceCast (narrador masculino ± mascote).
  /// TTS step reason from VoiceCast (male narrator ± mascot).
  String _ttsReasonPt(
    PostBrand brand, {
    required bool officialMascotOn,
    required VoiceCast voiceCast,
  }) {
    return BrandVoiceProfile.ttsStepReasonPt(
      brand: brand,
      voiceCast: voiceCast,
      officialMascotOn: officialMascotOn,
    );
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

  /// Roteiro falado padrão por marca (quando narração é exigida e o campo veio vazio).
  /// Default spoken script per brand (when narration is required and the field was empty).
  static String defaultNarrationScript(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        // Dica concreta — nunca meta “uma dica simples…”.
        // Concrete tip — never meta “a simple tip…”.
        return 'Antes de ajudar no banho, na troca ou na alimentação, diga em '
            'voz calma o que vai fazer — uma frase por vez.';
      case PostBrand.gadgetApps:
        return 'Na Gadget Apps Technology unimos análise de processos '
            'e orquestração de Inteligência Artificial com entrega real.';
      case PostBrand.diariaSegura:
        return 'Uma curiosidade simples sobre limpeza doméstica '
            'pode facilitar o dia a dia na casa.';
    }
  }

  String _summary({
    required PostBrand brand,
    required PostFormat format,
    required bool wantsMotion,
    required bool simpleFromStill,
    required int durationSec,
    required bool talkingAvatar,
    required bool anjelino,
    required bool wantsMusic,
    required bool wantsNarration,
  }) {
    if (simpleFromStill) {
      return '${brand.label}/${format.label}: still → Image to Video '
          '(${durationSec}s) + SFX.';
    }
    if (anjelino && talkingAvatar) {
      return '${brand.label}/${format.label}: '
          '${CreativeBrief.officialMascotLabelPt(brand)} + voice-over '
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
      return '${brand.label}/${format.label}: frame → Image to Video '
          '(${durationSec}s)'
          '${wantsNarration ? ' + TTS' : ''}'
          '${wantsMusic ? ' + Music' : ''}.';
    }
    return '${brand.label}/${format.label}: imagem'
        '${wantsNarration ? ' + TTS' : ''}'
        '${wantsMusic ? ' + Music' : ''}.';
  }
}
