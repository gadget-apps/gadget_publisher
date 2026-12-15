import '../../queue/domain/post_flow_step.dart';
import '../../queue/domain/social_post.dart';

/// Gates puros das rotinas do GenerationService (sem Firebase).
/// Pure gates for GenerationService routines (no Firebase).

/// Pode anexar/trocar still validado fora?
/// May attach/replace externally validated still?
String? gateDeliverCursorStill(SocialPost post) {
  if (post.isMotionPiece) {
    return 'Peça MOTION: anexe o MP4 (sem still intermediário).';
  }
  if (!post.canAttachCursorStill && !post.canReplaceAttachedStill) {
    return 'Anexe ou troque o still com o prompt pronto '
        '(antes de programar) ou para substituir o arquivo.';
  }
  return null;
}

/// URL do still obrigatória.
/// Still URL required.
String? gateStillUrlNotEmpty(String? stillUrl) {
  if ((stillUrl ?? '').trim().isEmpty) {
    return 'Informe a URL/arquivo do still.';
  }
  return null;
}

/// Pode regenerar legenda do still?
/// May regenerate caption from still?
String? gateRegenerateCaptionFromStill(SocialPost post) {
  final may = post.status == PostStatus.revisaoStill ||
      post.status == PostStatus.pendente ||
      post.status == PostStatus.erroGeracao ||
      post.status == PostStatus.gerando ||
      post.status == PostStatus.aguardandoArteCursor;
  if (!may) {
    return 'Gere a legenda com still anexado (status: ${post.status.id}).';
  }
  if ((post.stillUrl ?? '').trim().isEmpty && post.motionKeyframeUrl.isEmpty) {
    return 'Still ausente — anexe antes de gerar a legenda.';
  }
  return null;
}

/// Pode anexar/trocar motion?
/// May attach/replace motion?
String? gateAttachMotion(SocialPost post) {
  if (!post.canAttachMotion && !post.canReplaceAttachedMotion) {
    return 'Anexe ou troque o MP4 com o prompt de motion pronto '
        'ou para substituir o vídeo em pendente.';
  }
  return null;
}

/// Bytes de motion não vazios + extensão ok.
/// Non-empty motion bytes + ok extension.
String? gateMotionBytes({
  required bool bytesEmpty,
  required String fileName,
  PostFormat? format,
}) {
  if (bytesEmpty) return 'Arquivo do vídeo vazio.';
  final name = fileName.trim().isEmpty ? 'motion.mp4' : fileName.trim();
  final lower = name.toLowerCase();
  // Stories (Graph): MP4/MOV — WebM costuma falhar / cortar mal.
  // Stories (Graph): MP4/MOV — WebM often fails / crops badly.
  if (format == PostFormat.stories) {
    final okStories = lower.endsWith('.mp4') || lower.endsWith('.mov');
    if (!okStories) {
      return 'Stories: use .mp4 ou .mov em 9:16 (1080×1920). '
          'WebM/1:1 do Feed corta no Stories.';
    }
    return null;
  }
  final ok = lower.endsWith('.mp4') ||
      lower.endsWith('.webm') ||
      lower.endsWith('.mov');
  if (!ok) {
    return 'Formato não suportado. Use .mp4, .webm ou .mov.';
  }
  return null;
}

/// Still para Stories: barrar 1:1/paisagem (corta tipografia no IG Stories).
/// Still for Stories: block 1:1/landscape (IG Stories crops typography).
String? gateStoriesStillAspect({
  required PostFormat format,
  required int width,
  required int height,
}) {
  if (format != PostFormat.stories) return null;
  if (width < 32 || height < 32) {
    return 'Still inválido para Stories (dimensão ausente).';
  }
  final ratio = width / height;
  // 9:16 ≈ 0.5625 — faixa estreita de retrato vertical.
  // 9:16 ≈ 0.5625 — narrow vertical portrait band.
  if (ratio >= 0.50 && ratio <= 0.65) return null;
  if ((ratio - 1.0).abs() <= 0.12) {
    return 'Stories não aceita still 1:1 (Feed). '
        'Use arte 9:16 (1080×1920) — no Stories o 1:1 corta logo e tipografia.';
  }
  return 'Stories exige 9:16 (ex.: 1080×1920). '
      'Esta arte está em ${width}×$height e seria cortada no Stories.';
}

/// Pode voltar ao texto?
/// May return to text review?
String? gateReopenPromptReview(SocialPost post) {
  if (post.status != PostStatus.aguardandoArteCursor &&
      post.status != PostStatus.aguardandoStillCursor &&
      post.status != PostStatus.revisaoStill &&
      post.status != PostStatus.pendente &&
      post.status != PostStatus.erroGeracao &&
      post.status != PostStatus.gerando) {
    return 'Não dá para voltar ao texto neste status (${post.status.labelPt}).';
  }
  return null;
}

/// Wizard: não avançar além do alcançado.
/// Wizard: do not advance past reached step.
String? gateGoToWizardStep({
  required SocialPost post,
  required PostFlowStep target,
}) {
  final reached = PostFlowStep.fromPost(post);
  if (target.number > reached.number) {
    return 'Conclua a etapa atual antes de avançar.';
  }
  return null;
}

/// Status alvo ao voltar wizard para Arte.
/// Target status when wizard returns to Art.
PostStatus wizardArteStatusFor(SocialPost post) {
  if (post.isMotionPiece) {
    return post.hasPublishableFinalArt
        ? PostStatus.pendente
        : PostStatus.aguardandoArteCursor;
  }
  // Still: anexar já deixa programável — sem etapa “revisar/aprovar still”.
  // Still: attach already schedulable — no “review/approve still” step.
  final hasStill = post.motionKeyframeUrl.isNotEmpty;
  return hasStill
      ? PostStatus.pendente
      : PostStatus.aguardandoStillCursor;
}

/// Pode reabrir still usado no lugar do vídeo?
/// May reopen still used instead of video?
String? gateReopenMistakenStillForMotion(SocialPost post) {
  if (!post.canReopenMistakenStillAsMotion) {
    return 'Só reabre quando o still foi usado no lugar do vídeo '
        '(pendente/aprovado, ainda não publicado).';
  }
  final still = (post.stillUrl ?? post.mediaUrl ?? '').trim();
  if (still.isEmpty) {
    return 'Still ausente — não dá para reabrir motion.';
  }
  return null;
}

/// Aprovar still como arte final (peça estática).
/// Approve still as final art (static piece).
String? gateApproveStillAsFinal(SocialPost post) {
  if (!post.canApproveStillAsFinal) {
    return 'Aprove o still só em revisão de still '
        '(status: ${post.status.id}).';
  }
  if ((post.stillUrl ?? '').trim().isEmpty) {
    return 'Still obrigatório para finalizar a peça estática.';
  }
  return null;
}

/// Liberar still (confirmStillGeneration).
/// Release still (confirmStillGeneration).
String? gateConfirmStillGeneration(SocialPost post) {
  if (post.status != PostStatus.revisaoPrompt &&
      post.status != PostStatus.erroGeracao) {
    return 'Libere o still só após revisar o prompt '
        '(status: ${post.status.id}).';
  }
  return null;
}

/// Payload Firestore após anexar motion com sucesso.
/// Firestore payload after successful motion attach.
Map<String, dynamic> attachMotionSuccessFields({
  required String mediaUrl,
}) {
  return {
    'status': PostStatus.pendente.id,
    'mediaUrl': mediaUrl,
    'generationProvider': 'motion→external_attach',
    'artEngine': 'cursor', // ArtEngine.cursor.id
    'errorMessage': null,
    'engineFallbackNotePt':
        'Motion anexado da IA externa — validação fora do Publisher.',
  };
}

/// Payload após deliver still + legenda ok.
/// Payload after deliver still + caption ok.
Map<String, dynamic> revisaoStillAfterCaptionFields({
  required String caption,
}) {
  return {
    'status': PostStatus.revisaoStill.id,
    'caption': caption,
    'captionSuggested': caption,
    'captionEdited': false,
  };
}
