import 'package:cloud_firestore/cloud_firestore.dart';

import '../../generation/domain/brand_golden_rule.dart';
import '../../generation/domain/brand_voice_profile.dart';
import '../../generation/domain/caption_quality.dart';
import '../../generation/domain/imagineart_catalog.dart';
import '../../generation/domain/posts_theme_audio.dart';
import '../../generation/domain/text_only_motion_prompt.dart';
import 'art_engine.dart';
import 'creative_brief.dart';
import 'post_code.dart';
import 'text_engine.dart';

/// Marcas do ecossistema publicáveis pelo Gadget Publisher.
/// Ecosystem brands publishable by Gadget Publisher.
enum PostBrand {
  angelsCare('angels_care', "Angel's Care", 'AGC'),
  gadgetApps('gadget_apps', 'Gadget Apps', 'GAT'),
  diariaSegura('diaria_segura', 'DiáriaSegura', 'DSG');

  const PostBrand(this.id, this.label, this.code);
  final String id;
  final String label;

  /// Prefixo de 3 letras do código operacional (AGC / GAT / DSG).
  /// 3-letter operational code prefix (AGC / GAT / DSG).
  final String code;

  static PostBrand fromId(String raw) => PostBrand.values.firstWhere(
        (b) => b.id == raw,
        orElse: () => PostBrand.gadgetApps,
      );

  /// Resolve pelo código de 3 letras; null se desconhecido.
  /// Resolves by 3-letter code; null if unknown.
  static PostBrand? fromCode(String raw) {
    final t = raw.trim().toUpperCase();
    for (final b in PostBrand.values) {
      if (b.code == t) return b;
    }
    return null;
  }
}

/// Formatos de peça (Feed / Reels / Stories).
/// Creative formats (Feed / Reels / Stories).
enum PostFormat {
  feed('feed', 'Feed'),
  reels('reels', 'Reels'),
  stories('stories', 'Stories');

  const PostFormat(this.id, this.label);
  final String id;
  final String label;

  static PostFormat fromId(String raw) => PostFormat.values.firstWhere(
        (f) => f.id == raw,
        orElse: () => PostFormat.feed,
      );
}

/// Canais de publicação (Meta + Threads + YouTube Shorts no Reels dual + LinkedIn).
/// Publish channels (Meta + Threads + YouTube Shorts on dual Reels + LinkedIn).
enum PostChannel {
  facebookPage('facebook_page', 'Facebook Página'),
  instagram('instagram', 'Instagram'),
  threads('threads', 'Threads'),
  youtube('youtube', 'YouTube'),
  linkedin('linkedin', 'LinkedIn');

  const PostChannel(this.id, this.label);
  final String id;
  final String label;

  static PostChannel? tryParse(String raw) {
    final t = raw.trim().toLowerCase();
    if (t == 'youtube_shorts' || t == 'yt') {
      return PostChannel.youtube;
    }
    if (t == 'thread') {
      return PostChannel.threads;
    }
    for (final c in PostChannel.values) {
      if (c.id == t) return c;
    }
    return null;
  }
}

/// Situação de publicação de um canal.
/// Publish status of one channel.
enum ChannelPublishState {
  /// Já está no ar (não reprocessar).
  /// Already live (do not reprocess).
  published,

  /// A rede recusou/falhou (reprocessar).
  /// The network refused/failed (reprocess).
  failed,

  /// Envio sem resposta: pode estar no ar — conferir antes.
  /// Send without answer: may be live — check first.
  uncertain,

  /// Sem registro.
  /// No record.
  unknown,
}

/// Canal + situação (painel de reprocesso).
/// Channel + status (reprocess panel).
class ChannelPublishInfo {
  const ChannelPublishInfo({required this.channel, required this.state});

  final PostChannel channel;
  final ChannelPublishState state;
}

/// Origem do material na fila.
/// Queue item material origin.
enum PostOrigin {
  ia('ia'),
  upload('upload'),
  iaMelhoria('ia_melhoria'),
  /// Clone de post existente (reusa mídia/legenda; novo ID).
  /// Clone of an existing post (reuses media/caption; new ID).
  repost('repost');

  const PostOrigin(this.id);
  final String id;

  static PostOrigin fromId(String raw) => PostOrigin.values.firstWhere(
        (o) => o.id == raw,
        orElse: () => PostOrigin.ia,
      );
}

/// Status do ciclo montar prompt → gerar arte → aprovar → publicar.
/// Lifecycle: draft prompt → generate art → approve → publish.
enum PostStatus {
  gerando('gerando'),
  revisaoPrompt('revisao_prompt'),
  gerandoStill('gerando_still'),
  aguardandoStillCursor('aguardando_still_cursor'),
  revisaoStill('revisao_still'),
  aguardandoArteCursor('aguardando_arte_cursor'),
  pendente('pendente'),
  aprovado('aprovado'),
  publicado('publicado'),
  /// Arte validada e baixada para outros canais (sem Meta).
  /// Validated art downloaded for other channels (no Meta).
  usoExterno('uso_externo'),
  erro('erro'),
  erroGeracao('erro_geracao'),
  rascunho('rascunho');

  const PostStatus(this.id);
  final String id;

  static PostStatus fromId(String raw) => PostStatus.values.firstWhere(
        (s) => s.id == raw,
        orElse: () => PostStatus.pendente,
      );

  String get labelPt {
    switch (this) {
      case PostStatus.gerando:
        return 'Arte · gerando vídeo';
      case PostStatus.revisaoPrompt:
        return 'Texto · revisar';
      case PostStatus.gerandoStill:
        return 'Arte · preparando';
      case PostStatus.aguardandoStillCursor:
        return 'Arte · anexar still';
      case PostStatus.revisaoStill:
        // Legado: não há aprovação de still — anexar = pronto para programar.
        // Legacy: no still approval — attach = ready to schedule.
        return 'Arte · still anexado';
      case PostStatus.aguardandoArteCursor:
        return 'Arte · gerando vídeo';
      case PostStatus.pendente:
        return 'Publicar · pronto';
      case PostStatus.aprovado:
        return 'Publicar · aprovado';
      case PostStatus.publicado:
        return 'Publicado';
      case PostStatus.usoExterno:
        return 'Baixado';
      case PostStatus.erro:
        return 'Erro na publicação';
      case PostStatus.erroGeracao:
        return 'Arte · erro ao gerar';
      case PostStatus.rascunho:
        return 'Pedido · rascunho';
    }
  }
}

/// Item da fila `social_posts`.
/// Queue item in `social_posts`.
class SocialPost {
  SocialPost({
    required this.id,
    required this.brand,
    required this.format,
    required this.channels,
    required this.status,
    required this.origin,
    required this.caption,
    required this.captionSuggested,
    required this.captionEdited,
    required this.mediaUrl,
    required this.briefing,
    required this.creativeBrief,
    required this.imagePrompt,
    required this.imagineArtPlan,
    required this.artEngine,
    required this.textEngine,
    required this.improvementCount,
    required this.createdByUid,
    required this.createdByEmail,
    required this.createdAt,
    this.motionPrompt = '',
    this.updatedAt,
    this.approvedAt,
    this.publishedAt,
    this.scheduleAt,
    this.approvedByUid,
    this.errorMessage,
    this.rejectReason,
    this.generationProvider,
    this.stillUrl,
    this.stillEngine,
    this.publishNote,
    this.engineFallbackNotePt,
    this.statusPublishQueued = false,
    this.youtubeVideoId,
    this.youtubePublishNote,
    this.youtubePublishedAt,
    this.fromWeeklyGrid = false,
    this.gridScheduleAt,
    this.postCode,
    this.repostedFromId,
    this.publishDiagnostics,
    this.publishProgress,
    this.publishResult,
  });

  final String id;

  /// Código operacional `MARCA-AAAAMMDD-NNN` (pode coincidir com [id]).
  /// Operational code `BRAND-YYYYMMDD-NNN` (may match [id]).
  final String? postCode;

  /// ID/código do post original quando este é uma repostagem (clone).
  /// Source post ID/code when this item is a repost clone.
  final String? repostedFromId;
  final PostBrand brand;
  final PostFormat format;
  final List<PostChannel> channels;
  final PostStatus status;
  final PostOrigin origin;
  final String caption;
  final String captionSuggested;
  final bool captionEdited;
  final String? mediaUrl;
  /// Still intermediário (gerado fora do app / anexado) antes do motor final.
  /// Intermediate still (generated outside the app / attached) before final engine.
  final String? stillUrl;
  /// Origem do still (ex.: cursor_chat).
  /// Still origin (e.g. cursor_chat).
  final String? stillEngine;
  final String briefing;
  /// Decisões criativas (tipo de peça, Anjelino, áudio) da solicitação.
  /// Creative decisions (piece kind, Anjelino, audio) from the request.
  final CreativeBrief creativeBrief;
  /// Prompt técnico EN (still OU motion direto, conforme a peça).
  /// Technical EN prompt (still OR direct motion, by piece kind).
  final String imagePrompt;
  /// Prompt de motion direto (sem still) — handoff IA externa.
  /// Direct motion prompt (no still) — external AI handoff.
  final String motionPrompt;
  /// Pipeline de ferramentas ImagineArt decidido pelo sistema.
  /// System-decided ImagineArt tool pipeline.
  final ImagineArtPlan imagineArtPlan;
  /// Motor que gera a arte final (ImagineArt ou Cursor).
  /// Engine that generates the final art (ImagineArt or Cursor).
  final ArtEngine artEngine;
  /// Motor de texto da proposta (rotação Gemini → Cursor).
  /// Text proposal engine (Gemini → Cursor rotation).
  final TextEngine textEngine;
  final int improvementCount;
  final String createdByUid;
  final String createdByEmail;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? approvedAt;
  final DateTime? publishedAt;
  final DateTime? scheduleAt;
  final String? approvedByUid;
  final String? errorMessage;
  final String? rejectReason;
  final String? generationProvider;
  /// Nota do worker de publicação (dryRun / Graph / falha).
  /// Publish-worker note (dryRun / Graph / failure).
  final String? publishNote;
  /// Aviso de fallback de motor (ex.: ImagineArt sem saldo → Cursor).
  /// Engine fallback notice (e.g. ImagineArt no credit → Cursor).
  final String? engineFallbackNotePt;
  /// Na fila imediata do worker (publicar agora).
  /// On the worker's immediate queue (publish now).
  final bool statusPublishQueued;
  /// Id do vídeo no YouTube após upload (Shorts).
  /// YouTube video id after upload (Shorts).
  final String? youtubeVideoId;
  /// Nota do worker YouTube (dryRun / upload / falha).
  /// YouTube worker note (dryRun / upload / failure).
  final String? youtubePublishNote;
  /// Quando o Shorts foi publicado no YouTube.
  /// When the Shorts was published on YouTube.
  final DateTime? youtubePublishedAt;
  /// Veio do slot da grade (formato STILL/MOTION já travado).
  /// Came from the weekly-grid slot (STILL/MOTION format already locked).
  final bool fromWeeklyGrid;
  /// Horário engessado do slot da grade (aprovação agenda neste instante).
  /// Locked weekly-grid slot time (approval schedules at this instant).
  final DateTime? gridScheduleAt;

  /// Diagnóstico do worker de publicação (card / “ver detalhes”).
  /// Publish-worker diagnostics (card / “see details”).
  final Map<String, dynamic>? publishDiagnostics;

  /// Andamento por rede gravado pela CF (`publishProgress.<rede>.state`).
  /// Per-network progress written by the CF (`publishProgress.<network>.state`).
  final Map<String, dynamic>? publishProgress;

  /// Resultado da última tentativa (meta / youtube / threads).
  /// Result of the last attempt (meta / youtube / threads).
  final Map<String, dynamic>? publishResult;

  /// Situação de cada canal pedido, para o painel de reprocesso.
  /// Status of each requested channel, for the reprocess panel.
  List<ChannelPublishInfo> get channelPublishInfos {
    final blob = '${errorMessage ?? ''} ${publishNote ?? ''} '
            '${'${publishDiagnostics?['summaryPt'] ?? ''}'}'
        .toLowerCase();
    Map<String, dynamic>? sub(Map<String, dynamic>? m, String k) {
      final v = m?[k];
      return v is Map ? Map<String, dynamic>.from(v) : null;
    }

    bool hasId(Map<String, dynamic>? m) {
      if (m == null) return false;
      return '${m['id'] ?? m['post_id'] ?? m['postId'] ?? m['videoId'] ?? ''}'
              .trim()
              .isNotEmpty ||
          m['alreadyPublished'] == true;
    }

    final out = <ChannelPublishInfo>[];
    for (final ch in channels) {
      final progress = sub(publishProgress, ch.id == 'facebook_page'
          ? 'facebook'
          : ch.id);
      final meta = sub(publishResult, 'meta');
      Map<String, dynamic>? fromResult;
      if (ch == PostChannel.facebookPage) {
        fromResult = sub(meta, 'facebook');
      } else if (ch == PostChannel.instagram) {
        fromResult = sub(meta, 'instagram');
      } else if (ch == PostChannel.threads) {
        fromResult = sub(publishResult, 'threads');
      } else if (ch == PostChannel.linkedin) {
        fromResult = sub(publishResult, 'linkedin');
      } else {
        fromResult = sub(publishResult, 'youtube');
      }

      final state = '${progress?['state'] ?? ''}';
      var s = ChannelPublishState.unknown;
      if (ch == PostChannel.youtube &&
          (youtubeVideoId ?? '').trim().isNotEmpty) {
        s = ChannelPublishState.published;
      } else if (state == 'ok' ||
          hasId(progress) ||
          (state.isEmpty && hasId(fromResult) && fromResult?['error'] == null)) {
        s = ChannelPublishState.published;
      } else if (state == 'sending' || state == 'unknown') {
        s = ChannelPublishState.uncertain;
      } else if (state == 'failed' ||
          (fromResult != null && fromResult['error'] != null)) {
        s = ChannelPublishState.failed;
      } else if (status == PostStatus.erro || isPublishFailure) {
        // Sem registro por rede (post antigo): usa o texto do erro.
        // No per-network record (legacy post): falls back to the error text.
        final key = ch == PostChannel.facebookPage
            ? 'facebook'
            : ch.id;
        if (blob.contains(key)) s = ChannelPublishState.failed;
      }
      out.add(ChannelPublishInfo(channel: ch, state: s));
    }
    return out;
  }

  /// Resumo curto para o rodapé do card da fila.
  /// Short summary for the queue card footer.
  String? get publishCardSummary {
    final d = publishDiagnostics;
    if (d == null) return null;
    final summary = '${d['summaryPt'] ?? ''}'.trim();
    if (summary.isNotEmpty) return summary;
    final reasons = d['incompleteReasons'];
    if (reasons is List && reasons.isNotEmpty) {
      return '${reasons.first}'.trim();
    }
    return null;
  }

  /// Há diagnóstico de falha/incompleto para abrir no card.
  /// Has failure/incomplete diagnostics to open on the card.
  bool get hasPublishDiagnostics {
    final d = publishDiagnostics;
    if (d == null || d.isEmpty) return false;
    final outcome = '${d['outcome'] ?? ''}'.toLowerCase();
    return outcome == 'error' ||
        outcome == 'incomplete' ||
        status == PostStatus.erro ||
        (errorMessage ?? '').trim().isNotEmpty;
  }

  /// Texto completo para o diálogo “Ver detalhes do erro”.
  /// Full text for the “See error details” dialog.
  String get publishDiagnosticsDetailText {
    final d = publishDiagnostics;
    if (d == null || d.isEmpty) {
      return (errorMessage ?? publishNote ?? 'Sem detalhe registrado.').trim();
    }
    final buf = StringBuffer();
    final summary = '${d['summaryPt'] ?? ''}'.trim();
    if (summary.isNotEmpty) buf.writeln(summary);
    final outcome = '${d['outcome'] ?? ''}'.trim();
    final reason = '${d['reasonCode'] ?? ''}'.trim();
    if (outcome.isNotEmpty || reason.isNotEmpty) {
      buf.writeln('Resultado: ${outcome.isEmpty ? '—' : outcome}'
          '${reason.isNotEmpty ? ' ($reason)' : ''}');
    }
    final elapsed = d['elapsedMs'];
    if (elapsed is num) {
      buf.writeln(
        'Tempo: ${(elapsed / 1000).toStringAsFixed(elapsed >= 10000 ? 0 : 1)}s'
        '${d['slow'] == true ? ' · lentidão' : ''}',
      );
    }
    final phases = d['phases'];
    if (phases is Map && phases.isNotEmpty) {
      final parts = <String>[];
      for (final e in phases.entries) {
        final v = e.value;
        if (v is num) parts.add('${e.key}: ${v.round()}ms');
      }
      if (parts.isNotEmpty) buf.writeln('Fases: ${parts.join(' · ')}');
    }
    final rejection = d['apiRejection'];
    if (rejection is Map && rejection.isNotEmpty) {
      buf.writeln('Rejeição da API:');
      final src = '${rejection['source'] ?? ''}'.trim();
      final code = rejection['code'];
      final type = '${rejection['type'] ?? ''}'.trim();
      final msg = '${rejection['message'] ?? ''}'.trim();
      if (src.isNotEmpty) buf.writeln('  origem: $src');
      if (code != null) buf.writeln('  código: $code');
      if (type.isNotEmpty) buf.writeln('  tipo: $type');
      if (msg.isNotEmpty) buf.writeln('  $msg');
    }
    final reasons = d['incompleteReasons'];
    if (reasons is List && reasons.isNotEmpty) {
      buf.writeln('Motivos:');
      for (final r in reasons) {
        final line = '$r'.trim();
        if (line.isNotEmpty) buf.writeln('  · $line');
      }
    }
    final err = (errorMessage ?? '').trim();
    if (err.isNotEmpty && !buf.toString().contains(err)) {
      buf.writeln('Erro: $err');
    }
    final text = buf.toString().trim();
    return text.isEmpty ? 'Sem detalhe registrado.' : text;
  }

  /// Post inclui canal YouTube (Reels dual).
  /// Post includes YouTube channel (dual Reels).
  bool get wantsYoutube => channels.contains(PostChannel.youtube);

  /// Still→motion na app desligado: motion nasce como peça MOTION e sai na IA externa.
  /// In-app still→motion off: motion is born as MOTION piece and leaves via external AI.
  bool get allowsStillToMotionConvert => false;

  /// Data na grade macro: agenda, slot da grade ou publicação (ID permanece).
  /// Macro-grid date: schedule, grid slot, or publish time (ID stays visible).
  DateTime? get calendarAt => scheduleAt ?? gridScheduleAt ?? publishedAt;

  /// Rodapé do post-it YouTube na grade (sempre com código do post).
  /// YouTube post-it footer on the grid (always with post code).
  String get youtubeGridFooter {
    final code = displayCode;
    if ((youtubeVideoId ?? '').trim().isNotEmpty || youtubePublishedAt != null) {
      return '$code · Publicado YT';
    }
    final note = (youtubePublishNote ?? '').toLowerCase();
    if (note.contains('falha') || note.contains('erro') || note.contains('fail')) {
      return '$code · Erro YT';
    }
    if (status == PostStatus.aprovado || statusPublishQueued) {
      return '$code · Fila YT';
    }
    if (gridPublishFailed) {
      return '$code · Erro YT';
    }
    if (status == PostStatus.publicado && wantsYoutube) {
      return note.contains('dryrun') ? '$code · YT dryRun' : '$code · Publicado YT';
    }
    return '$code · ${queueStatusLabelPt}';
  }

  /// Caiu para Cursor por falta de saldo ImagineArt.
  /// Fell back to Cursor due to ImagineArt no-credit.
  bool get fellBackFromImagineArtNoCredit =>
      (generationProvider ?? '').contains('fallback_no_credits') ||
      ((engineFallbackNotePt ?? '').trim().isNotEmpty);

  /// Arte ainda é substituto local (placehold), não ImagineArt.
  /// Creative is still a local stand-in (placehold), not ImagineArt.
  bool get isStubMedia {
    final url = mediaUrl ?? '';
    final provider = generationProvider ?? '';
    return provider.contains('local_stub') || url.contains('placehold.co');
  }

  static const maxImprovements = 3;

  /// Melhoria à IA fora do fluxo mínimo (só prompt + anexar + programar).
  /// AI improve outside the minimal flow (prompt + attach + schedule only).
  bool get canImprove => false;

  /// Reprovar/remontar fora do fluxo mínimo (só prompt + anexar + programar).
  /// Reject/rebuild outside the minimal flow (prompt + attach + schedule only).
  bool get canRejectAndRemount => false;

  /// Sem “Aprovar texto”: prompt pronto → copiar → anexar arte validada.
  /// No “Approve text”: prompt ready → copy → attach validated art.
  bool get canConfirmStill => false;

  /// STILL: anexar imagem validada fora (prompt já gerado).
  /// STILL: attach externally validated image (prompt already generated).
  bool get canAttachCursorStill {
    if (!isStaticPiece) return false;
    if (imagePrompt.trim().isEmpty) return false;
    if (hasPublishableFinalArt) return false;
    return status == PostStatus.revisaoPrompt ||
        status == PostStatus.aguardandoStillCursor ||
        status == PostStatus.erroGeracao ||
        status == PostStatus.gerando ||
        status == PostStatus.rascunho;
  }

  /// Still já anexado — pode trocar o arquivo antes de programar.
  /// Still already attached — may replace the file before scheduling.
  bool get canReplaceAttachedStill =>
      isStaticPiece &&
      (status == PostStatus.revisaoStill ||
          status == PostStatus.erroGeracao ||
          status == PostStatus.pendente) &&
      (stillUrl ?? '').trim().isNotEmpty;

  /// STILL: prompt → anexa still validado → programa.
  /// STILL: prompt → attach validated still → schedule.
  /// MOTION: prompt → anexa MP4 validado → programa.
  /// MOTION: prompt → attach validated MP4 → schedule.
  bool get isMotionPiece =>
      creativeBrief.pieceKind == PieceKind.motionVideo ||
      format == PostFormat.reels;

  /// Peça sem movimento (Feed/Stories / brief estático).
  /// Piece without motion (Feed/Stories / static brief).
  bool get isStaticPiece => !isMotionPiece;

  /// Sem “Aprovar still”: anexar já deixa o post programável.
  /// No “Approve still”: attach already makes the post schedulable.
  bool get canApproveStillAsFinal => false;

  /// Still→motion na app desligado (só IA externa).
  /// In-app still→motion off (external AI only).
  bool get canAnimateStillSimple => false;

  /// Legado: motion com still intermediário (não é o fluxo padrão).
  /// Legacy: motion with intermediate still (not the default flow).
  bool get canConfirmArt => false;

  /// Aguardando arte Cursor (legacy) — motion usa [canAttachMotion].
  /// Waiting for Cursor art (legacy) — motion uses [canAttachMotion].
  bool get canAttachCursorArt => false;

  /// MOTION: anexar MP4 validado fora (prompt já gerado).
  /// MOTION: attach externally validated MP4 (prompt already generated).
  bool get canAttachMotion {
    if (!isMotionPiece) return false;
    if (hasPublishableFinalArt) return false;
    if (status == PostStatus.revisaoPrompt ||
        status == PostStatus.revisaoStill ||
        status == PostStatus.aguardandoStillCursor ||
        status == PostStatus.aguardandoArteCursor ||
        status == PostStatus.erroGeracao ||
        status == PostStatus.gerando ||
        status == PostStatus.rascunho) {
      return true;
    }
    // Legado: ainda tinha still e faltava MP4.
    // Legacy: still was present and MP4 was missing.
    return status == PostStatus.pendente && needsMotionFromStill;
  }

  /// Motion só na IA externa — Publisher não gera MP4.
  /// Motion only via external AI — Publisher does not generate MP4.
  bool get canGenerateSilentMotionInPublisher => false;

  /// MOTION pendente com MP4: trocar o vídeo anexado.
  /// MOTION pending with MP4: replace the attached video.
  bool get canReplaceAttachedMotion =>
      isMotionPiece &&
      status == PostStatus.pendente &&
      looksLikeVideoUrl((mediaUrl ?? '').trim());

  /// MOTION pendente com MP4 já anexado: mixar a trilha nesta tela.
  /// Still nunca entra aqui — imagem não tem trilha.
  /// MOTION pending with an attached MP4: mux the theme on this screen.
  /// Still never enters here — an image has no soundtrack.
  bool get canMuxAttachedMotion =>
      isMotionPiece &&
      !isStaticPiece &&
      canReplaceAttachedMotion &&
      looksLikeVideoUrl((mediaUrl ?? '').trim());

  /// True quando o Publisher já colou o tema neste MP4.
  /// True when the Publisher already laid the theme onto this MP4.
  bool get themeAlreadyMuxed =>
      (generationProvider ?? '').contains('theme_mux');

  /// True quando, antes de postar, ficou decidido seguir sem trilha.
  /// True when, before posting, it was decided to continue without a theme.
  bool get motionKeptSilent =>
      (generationProvider ?? '').contains('keep_silent');

  /// Raiz concentrada das postagens (Marketing → Posts Redes Sociais).
  /// Concentrated posts root (Marketing → Posts Redes Sociais).
  static const postsRootWindows =
      r'G:\Meu Drive\GadgetApps\Marketing\Posts Redes Sociais';

  /// Biblioteca permanente por marca (Marcas\{brandId}).
  /// Permanent library per brand (Marcas\{brandId}).
  String get postsBrandFolderWindows =>
      '$postsRootWindows\\Marcas\\${brand.id}';

  /// Código visível na fila/histórico, kits e pastas.
  /// Visible code in queue/history, kits and folders.
  String get displayCode {
    final stored = (postCode ?? '').trim();
    if (stored.isNotEmpty) return stored;
    if (PostCode.isValid(id)) return id;
    return id;
  }

  /// Pasta de posts de cada marca no Drive (mesmo padrão nas três marcas).
  /// Each brand's posts folder on Drive (same pattern for all three brands).
  static String brandPostsFolderWindows(PostBrand brand) {
    const marketing = r'G:\Meu Drive\GadgetApps\Marketing';
    switch (brand) {
      case PostBrand.angelsCare:
        return "$marketing\\Angel's Care\\Posts Redes Sociais";
      case PostBrand.gadgetApps:
        return '$marketing\\Gadget Apps\\Posts Redes Sociais';
      case PostBrand.diariaSegura:
        return '$marketing\\Diária Segura\\Posts Redes Sociais';
    }
  }

  /// Pasta do post: `{pasta da marca}\{código}` (ex.: `AGC-20261218-003`).
  /// Post folder: `{brand folder}\{code}` (e.g. `AGC-20261218-003`).
  static String postFolderWindowsFor(PostBrand brand, String code) =>
      '${brandPostsFolderWindows(brand)}\\$code';

  /// Raiz de envio às IAs = pasta de posts da marca.
  /// AI handoff root = the brand's posts folder.
  String get postsPackageFolderWindows => brandPostsFolderWindows(brand);

  /// Pasta do kit deste post — pegue TUDO daqui para gerar o still.
  /// This post's kit folder — take EVERYTHING from here to generate the still.
  String get stillKitFolderWindows =>
      '$postsPackageFolderWindows\\$displayCode';

  /// Compat: pasta do post (kit do still).
  /// Compat: post folder (still kit).
  String get postsGeneratedFolderWindows => stillKitFolderWindows;

  /// Pares rótulo → arquivos permanentes em Marcas\{brand}\ (sempre no disco).
  /// Label → permanent files in Marcas\{brand}\ (always on disk).
  List<({String label, String path})> get handoffKitFiles {
    final root = postsBrandFolderWindows;
    switch (brand) {
      case PostBrand.angelsCare:
        return [
          if (creativeBrief.useAnjelino)
            (
              label: 'Lino / Anjelino (Style Reference)',
              path: '$root\\02_mascote_lino\\Mascote Angel\'s Care.png',
            ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Lino transparente',
              path:
                  '$root\\02_mascote_lino\\Mascote_Angels_Care_transparent.png',
            ),
          (
            label: 'Logo Angel\'s Care',
            path: '$root\\01_logomarcas\\angels_logo_sem_fundo.png',
          ),
          (
            label: 'Ícone AC',
            path: '$root\\01_logomarcas\\angels_icon.png',
          ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Cena sala residencial',
              path:
                  '$root\\03_cenas_refs\\angelino_cenario_A_sala_residencial.jpg',
            ),
        ];
      case PostBrand.gadgetApps:
        return [
          if (creativeBrief.useAnjelino)
            (
              label: 'Mascote GAT v3 oficial (Style Reference / alpha)',
              path: '$root\\02_mascote\\gadgetapps-mascote-oficial.png',
            ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Mascote GAT transparente',
              path: '$root\\02_mascote\\mascote_gat_transparent.png',
            ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Mascote GAT 9x16 transparente',
              path: '$root\\02_mascote\\mascote_gat_9x16_transparent.png',
            ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Matriz ambiente bokeh laranja',
              path: '$root\\02_mascote\\mascote_gat_ambiente_bokeh_laranja.jpg',
            ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Matriz ambiente + logo branca',
              path: '$root\\02_mascote\\mascote_gat_ambiente_logo_laranja.jpg',
            ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Matriz 9x16 creme→laranja + logo branca',
              path:
                  '$root\\02_mascote\\mascote_gat_ambiente_9x16_creme_laranja.jpg',
            ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Voz oficial GAT (Opção A — config)',
              path: '$root\\04_voz\\config_voz_mascote_gat.txt',
            ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Amostra voz GAT',
              path: '$root\\04_voz\\mascote_gat_voz.mp3',
            ),
          (
            label: 'Logo Gadget Apps',
            path:
                '$root\\01_logomarcas\\logo_gadget_apps_laranja_sem_fundo.png',
          ),
        ];
      case PostBrand.diariaSegura:
        return [
          (
            label: 'Logo DiáriaSegura',
            path:
                '$root\\01_logomarcas\\LOGO3_full_from_original_4096×1740.png',
          ),
          (
            label: 'Ícone DiáriaSegura',
            path: '$root\\01_logomarcas\\LOGO3_icon_1024x1024.png',
          ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Mascote DS oficial (Style Reference)',
              path: '$root\\02_mascote\\mascote_ds_oficial.png',
            ),
          if (creativeBrief.useAnjelino)
            (
              label: 'Mascote DS transparente',
              path: '$root\\02_mascote\\mascote_ds_transparent.png',
            ),
        ];
    }
  }

  /// Só os caminhos absolutos (um por linha) — fácil colar / abrir no Explorer.
  /// Absolute paths only (one per line) — easy to paste / open in Explorer.
  String get handoffKitPathsOnly {
    return handoffKitFiles.map((e) => e.path).join('\n');
  }

  /// Objetos de cena obrigatórios (props) em PT-BR — não são arquivos no disco.
  /// Required scene props in PT-BR — not files on disk.
  List<String> get handoffSceneObjectsPt {
    final props = creativeBrief.sceneDirection.requiredProps;
    if (props.isEmpty) return const [];
    return props.map(_propLabelPt).toList();
  }

  static String _propLabelPt(String id) {
    switch (id) {
      case 'sofa_or_armchair':
        return 'Sofá ou poltrona';
      case 'window_with_sheer_curtain':
        return 'Janela com cortina leve';
      case 'eyeglasses':
        return 'Óculos (sempre no mesmo lugar, ao alcance)';
      case 'water_glass':
        return 'Copo d\'água (ao alcance de quem está sentado)';
      case 'rocket_logo_mark':
        return 'Marca/foguete oficial Gadget Apps';
      case 'mascot_official_ref':
        return 'Mascote oficial GAT (Style Reference)';
      case 'minimal_desk':
        return 'Mesa mínima / workspace limpo';
      case 'process_board_or_cards':
        return 'Quadro ou cards de processo/método';
      case 'cleaning_caddy':
        return 'Cesto/kit de limpeza';
      case 'checklist_or_agenda':
        return 'Checklist ou agenda';
      case 'organized_shelf':
        return 'Prateleira organizada';
      default:
        return id;
    }
  }

  /// Bloco colável: caminhos reais dos arquivos para você anexar na IA (Gemini etc.).
  /// Pasteable block: real file paths for you to attach in the AI (Gemini etc.).
  String get handoffObjectsBlockPt {
    final buf = StringBuffer()
      ..writeln('=== KIT PERMANENTE Marcas\\${brand.id} ===')
      ..writeln('postId: $displayCode')
      ..writeln('postCode: $displayCode')
      ..writeln('marca: ${brand.label}')
      ..writeln(postsBrandFolderWindows)
      ..writeln()
      ..writeln(
        'Caminhos apontam para a biblioteca oficial da marca (sempre no disco). '
        'Anexe um a um na IA. A pasta do post na marca e so staging opcional via script.',
      )
      ..writeln();
    final files = handoffKitFiles;
    if (files.isEmpty) {
      buf.writeln('(nenhum arquivo de kit listado para esta marca)');
    } else {
      var i = 1;
      for (final f in files) {
        buf.writeln('$i) ${f.label}');
        buf.writeln(f.path);
        buf.writeln();
        i++;
      }
    }
    buf.writeln('=== SÓ CAMINHOS (cola rápida) ===');
    buf.writeln(handoffKitPathsOnly);
    buf.writeln();
    buf.writeln(
      '=== NÃO SÃO ARQUIVOS (descrever no prompt; não há path) ===',
    );
    final objs = handoffSceneObjectsPt;
    if (objs.isEmpty) {
      buf.writeln('- (nenhum prop obrigatório nesta direção)');
    } else {
      for (final o in objs) {
        buf.writeln('- $o');
      }
    }
    buf.writeln();
    buf.writeln('=== LOCKS DE SÉRIE (colar no prompt da IA) ===');
    buf.writeln(
      '- Consistência entre posts: mesma roupa/escala do mascote, mesmo uniforme '
      'dos profissionais, mesmo tratamento de logo e mesmas idades do cast. '
      'Não reinventar identidade de um post para o outro.',
    );
    buf.writeln('- ${BrandGoldenRule.plainLanguageStillLockPt}');
    if (brand == PostBrand.angelsCare) {
      final aud = creativeBrief.audience;
      if (aud == PieceAudience.family) {
        buf.writeln(
          '- Cast FAMÍLIA: heróis de cuidado = cuidador + assistido 80+; '
          'familiar só como observador (sem toque de cuidado). '
          'Mascote OPCIONAL. Teto: 3 personas + LINO',
        );
      } else if (aud == PieceAudience.mixedCare) {
        buf.writeln(
          '- Cast PONTE: cuidador + assistido 80+ + familiar. '
          'Mascote OPCIONAL. Teto: 3 personas + LINO',
        );
      } else {
        buf.writeln(
          '- Cast CUIDADOR: cuidador + assistido 80+ (SEM familiar nesta peça). '
          'Mascote OPCIONAL. Teto: 3 personas + LINO',
        );
      }
      buf.writeln(
        '- Cuidador: SEMPRE o mesmo uniforme (scrub/polo claro + calça de trabalho; '
        'nunca jeans/roupa de casa)',
      );
      buf.writeln(
        '- TOQUE DE CUIDADO (falha grave): SÓ o cuidador fica perto e toca o assistido 80+. '
        'Familiar NUNCA faz o toque/guia de cuidado. '
        'Se houver familiar: observa de lado; familiar↔profissional ZERO contato.',
      );
      buf.writeln('- Assistido com aparência 80+ (nunca 50–75)');
      if (creativeBrief.useAnjelino) {
        buf.writeln('- ${BrandGoldenRule.linoSizeLockPt}');
        buf.writeln(
          '- ROUPA LINO (igual em todo post): moletom laranja com logo AC, '
          'jeans claro, tênis branco, asas douradas, olhos âmbar, cabelo castanho ondulado',
        );
        buf.writeln(
          '- Lino ancorado no ambiente, gesto de ação no contexto '
          '(nunca voando / pose aleatória)',
        );
      }
    } else if (brand == PostBrand.gadgetApps) {
      buf.writeln('- ${BrandGoldenRule.gatMascotLockPt}');
      buf.writeln('- ${BrandGoldenRule.gatLogoOnOrangeLockPt}');
      buf.writeln(
        '- Matrizes oficiais aprovadas (espelho Angelino): transparente, '
        '9x16 transparente, bokeh laranja, logo branca no canto, '
        '9x16 creme→laranja + logo branca',
      );
      buf.writeln(
        '- Profissionais B2B: blazer/polo sóbrio (sem scrub AC, sem avental DS)',
      );
    } else if (brand == PostBrand.diariaSegura) {
      buf.writeln(
        '- Diarista: avental ou top sólido prático (mesmo guarda-roupa familiar na série)',
      );
      buf.writeln(
        '- Mundo azul-céu com amarelo canário ilustrado; logo casa/escudo transparente (Diária navy / Segura sky)',
      );
      buf.writeln(
        '- Mascote DS: OPCIONAL (só se o brief ligar). Com ON: Style Reference '
        'oficial em Marcas\\diaria_segura\\02_mascote — mesma escala/look na série.',
      );
      if (creativeBrief.useAnjelino) {
        buf.writeln(
          '- Mascote DS ON: ancorado na cena de limpeza/casa; sem redesenhar; '
          'sem Lino/AC; sem foguete GAT',
        );
      }
    }
    if (creativeBrief.audioPlan.needsNarration) {
      buf.writeln('- QUEM FALA: ${creativeBrief.whoSpeaksSummaryPt}');
      if (!(creativeBrief.useTalkingAvatar && !creativeBrief.useAnjelino)) {
        buf.writeln(
          '- ${BrandVoiceProfile.castLockLinePt(
            brand: brand,
            voiceCast: creativeBrief.voiceCast,
            officialMascotOn: creativeBrief.useAnjelino,
          )}',
        );
      }
    }
    return buf.toString().trimRight();
  }

  /// Prompt EN do still montado do brief (agnóstico a ferramenta).
  /// Still EN prompt built from the brief (tool-agnostic).
  String get stillHandoffPromptEn {
    final hook = expandAiAbbreviationPt(creativeBrief.hookOnArt.trim());
    final support = expandAiAbbreviationPt(creativeBrief.supportOnArt.trim());
    var scene = TextOnlyMotionPrompt.sanitizeLegacySceneLocks(
      creativeBrief.scene.trim(),
    );
    final stored = TextOnlyMotionPrompt.sanitizeLegacySceneLocks(
      imagePrompt.trim(),
    );
    if (scene.length < 40 && stored.length >= 40) {
      scene = stored;
    }
    final buf = StringBuffer();
    if (hook.isNotEmpty) {
      buf.writeln(
        'CAPTION LOCK (NON-NEGOTIABLE — still must illustrate THIS caption):',
      );
      buf.writeln('"$hook"');
      buf.writeln();
    }
    buf.writeln(
      'SCENE / COMPOSITION (English instructions only — never paste '
      'Portuguese prose outside the quotes above):',
    );
    if (scene.isNotEmpty) {
      buf.writeln(scene);
    } else if (stored.isNotEmpty) {
      buf.writeln(stored);
    }
    if (hook.isNotEmpty) {
      buf.writeln();
      buf.writeln(
        'LARGE PT-BR overlay EXACT: "$hook".'
        '${support.isEmpty ? '' : ' Support: "$support".'}',
      );
    }
    buf.writeln();
    buf.writeln(TextOnlyMotionPrompt.footerTransitionLockEn(brand));
    buf.writeln();
    buf.writeln(TextOnlyMotionPrompt.deviceScreenBanLockEn);
    buf.writeln(
      'PORTUGUESE COPY RULE: NEVER write the abbreviation "IA" or "IAs" — '
      'always write "Inteligência Artificial" in full.',
    );
    if (brand == PostBrand.angelsCare && creativeBrief.useAnjelino) {
      final blob = buf.toString();
      if (!blob.contains('LINO SIZE LOCK') &&
          !blob.contains('1.50 m') &&
          !blob.contains('1,50 m')) {
        buf.writeln();
        buf.writeln(BrandGoldenRule.linoSizeLockEn);
        buf.writeln(
          'Lino in orange AC hoodie, grounded (not flying). '
          'Photoreal Brazilian humans + CGI Lino. '
          'Transparent Angel\'s Care logo top-left. Cream/orange palette.',
        );
      }
    }
    final built = buf.toString().trim();
    if (built.length >= 80) return built;
    return stored;
  }

  /// Pedido colável em qualquer agente de IA para gerar o still fora do app.
  /// Pasteable request for any AI agent to generate the still outside the app.
  ///
  /// Não nomeia ferramenta (Cursor/Claude/ChatGPT/Gemini/Canva) — o prompt
  /// deve rodar igual em qualquer agente.
  /// Does not name a tool (Cursor/Claude/ChatGPT/Gemini/Canva) — the prompt
  /// must run the same in any agent.
  String get cursorStillHandoffPt {
    final buf = StringBuffer()
      ..writeln('Gadget Publisher — gerar STILL (fora do app)')
      ..writeln('postId: $displayCode')
      ..writeln('postCode: $displayCode')
      ..writeln('marca: ${brand.label}')
      ..writeln('formato: ${format.label}')
      ..writeln('canais: ${channels.map((c) => c.label).join(', ')}')
      ..writeln('brief: ${creativeBrief.summaryPt}')
      ..writeln()
      ..writeln('=== STILL (imagem JPG/PNG) ===');
    // AC sem Lino: estilo Gemini da série CGI (só vale no Gemini Apps com @).
    // AC without Lino: Gemini CGI series style (only applies in Gemini Apps via @).
    if (brand == PostBrand.angelsCare && !creativeBrief.useAnjelino) {
      buf
        ..writeln(
          'GEMINI STYLE (obrigatório se gerar no Gemini Apps): '
          '@angelscare '
          '(estilo já na Library; use @nome no prompt — não basta colar o link).',
        )
        ..writeln();
    }
    buf
      ..writeln('Prompt EN do still (a partir do brief):')
      ..writeln(stillHandoffPromptEn)
      ..writeln()
      ..writeln(
        'Ação STILL: gerar UMA imagem still (arquivo JPG/PNG) fiel ao prompt/brief. '
        'OBRIGATÓRIO: use a geração de imagem nativa desta sessão '
        '(criar/gerar imagem). NÃO responda que “não há ferramenta de '
        'imagem” nem peça autorização de CLI — a saída esperada é o arquivo '
        'da still, não um texto de recusa. '
        'Salve/baixe o arquivo com nome contendo o postCode ($displayCode). '
        '${TextOnlyMotionPrompt.footerTransitionLockPt} '
        '${TextOnlyMotionPrompt.deviceScreenBanLockPt} '
        'Linguagem na arte: PT-BR simples do dia a dia — SEM jargão e NUNCA escreva a sigla "IA" (escreva sempre "Inteligência Artificial"). '
        'SEM idade numérica no texto da arte. '
        'Valide fora; no Publisher anexe e publique. '
        'Refs/objetos oficiais: kit baixado / bloco “Objetos para a IA”.',
      );
    return buf.toString();
  }

  /// Pedido colável: MOTION completo (sem still intermediário).
  /// Pasteable request: full MOTION (no intermediate still).
  String get cursorMotionHandoffPt {
    final stored = motionPrompt.trim().isNotEmpty
        ? motionPrompt.trim()
        : imagePrompt.trim();
    final built = TextOnlyMotionPrompt.motionDirectEn(
      brand: brand,
      hook: creativeBrief.hookOnArt,
      support: creativeBrief.supportOnArt,
      durationSec: creativeBrief.videoDuration.seconds,
      format: format,
      sceneEn: creativeBrief.scene,
      objectiveEn: creativeBrief.objective,
    );
    // Sempre o template atual (pedido mudo + tema no anexar) — evita prompt
    // antigo gravado pedindo áudio na IA.
    // Always the current template (silent request + theme on attach) — avoids
    // an old stored prompt asking the AI for audio.
    final promptBody =
        built.trim().length >= 80 ? built.trim() : stored;
    final aspectPt = format == PostFormat.feed
        ? 'aspecto OBRIGATÓRIO deste post: Feed → 1:1 (1080×1080) — PROIBIDO 16:9 e 9:16'
        : 'aspecto OBRIGATÓRIO deste post: ${format.label} → 9:16 (1080×1920) — PROIBIDO 16:9 e 1:1';
    final buf = StringBuffer()
      ..writeln(
        'Gadget Publisher — pedido UNIVERSAL (qualquer IA free) · ${brand.label}',
      )
      ..writeln(
        'ENTREGA OBRIGATÓRIA: arquivo .MP4 (vídeo). JPG/JPEG/PNG/WebP = FALHA.',
      )
      ..writeln(
        'Se a IA só conseguir imagem: diga que não gera vídeo — NÃO entregue still.',
      )
      ..writeln(
        'Válido para Angel\'s Care, Gadget Apps e DiáriaSegura — este post é '
        '${brand.label} (não misture marca).',
      )
      ..writeln(
        'REJEITE NA HORA: JPG/JPEG/PNG; cartaz infantil; tip miúda; '
        'as duas frases na mesma cor; aspecto errado; motion travando.',
      )
      ..writeln(
        'TIPOGRAFIA: frase 1 LARANJA/primária GRANDE → frase 2 MARROM/cobre MENOR; '
        '1 entra → 2 substitui → as duas fecham.',
      )
      ..writeln(
        'CORES: só como tinta da tipografia — proibido aparecerem códigos '
        'ou nomes de cor escritos no vídeo.',
      )
      ..writeln(TextOnlyMotionPrompt.performanceLockPt)
      ..writeln(TextOnlyMotionPrompt.footerTransitionLockPt)
      ..writeln(TextOnlyMotionPrompt.deviceScreenBanLockPt)
      ..writeln(
        'SIGLA PROIBIDA: NUNCA escreva "IA" ou "IAs" — escreva sempre "Inteligência Artificial" por extenso.',
      )
      ..writeln('postId: $displayCode')
      ..writeln('postCode: $displayCode')
      ..writeln('marca: ${brand.label}')
      ..writeln('formato: ${format.label}')
      ..writeln(aspectPt)
      ..writeln('canais: ${channels.map((c) => c.label).join(', ')}')
      ..writeln('brief: ${creativeBrief.summaryPt}')
      ..writeln()
      ..writeln(
        '=== COPIE ABAIXO NA IA FREE QUE QUISER (ChatGPT/Gemini/Copilot/etc.) ===',
      )
      ..writeln(promptBody)
      ..writeln()
      ..writeln('=== ÁUDIO / TEMA ===')
      ..writeln(
        'NA IA: vídeo 100% MUDO (sem música, sem SFX, sem narração no arquivo).',
      )
      ..writeln(
        'NO PUBLISHER (depois): ao anexar o MP4, o tema entra sozinho com fade.',
      )
      ..writeln(PostsThemeAudio.kitFileNameFor(brand))
      ..writeln(PostsThemeAudio.windowsPathFor(brand))
      ..writeln()
      ..writeln(
        'Ação: na IA free, gerar MP4 '
        '${creativeBrief.videoDuration.seconds}s no aspecto DESTE post '
        '(${format == PostFormat.feed ? 'Feed 1:1' : '${format.label} 9:16'}), '
        'MUDO, CENA CHEIA, câmera contínua + tipografia '
        'frase1 GRANDE (${TextOnlyMotionPrompt.phrase1LabelEn(brand)}) → '
        'frase2 MENOR (${TextOnlyMotionPrompt.phrase2LabelEn(brand)}) '
        '(1 entra → 2 substitui → as duas fecham), '
        'logo digital wordmark top-left, '
        'só identidade ${brand.label}. '
        'Tip miúda / mesma cor / cartaz infantil / still / formato errado / '
        'códigos na tipografia / sem logo digital = FALHA. '
        'NÃO invente áudio. No Publisher anexe o MP4 (aí entra a música).',
      );
    return buf.toString();
  }

  /// Handoff da etapa Arte: still ou motion conforme o tipo da peça.
  /// Art-stage handoff: still or motion according to piece kind.
  String get cursorArtHandoffPt =>
      isMotionPiece ? cursorMotionHandoffPt : cursorStillHandoffPt;

  /// Pedido colável no chat Cursor para gerar e entregar a arte neste post.
  /// Pasteable Cursor-chat request to generate and deliver art for this post.
  String get cursorHandoffPt {
    final buf = StringBuffer()
      ..writeln('Gadget Publisher — gerar arte (motor Cursor)')
      ..writeln('postId: $displayCode')
      ..writeln('postCode: $displayCode')
      ..writeln('marca: ${brand.label}')
      ..writeln('formato: ${format.label}')
      ..writeln('canais: ${channels.map((c) => c.label).join(', ')}')
      ..writeln('brief: ${creativeBrief.summaryPt}')
      ..writeln()
      ..writeln('Prompt EN da arte:')
      ..writeln(imagePrompt.trim())
      ..writeln()
      ..writeln('Legenda:')
      ..writeln(caption.trim())
      ..writeln()
      ..writeln(
        'Ação: gerar a arte final (arquivo de imagem) e entregar neste post '
        '(status Pendente, generationProvider cursor_chat). '
        'OBRIGATÓRIO: use a geração de imagem nativa desta sessão '
        '(criar/gerar imagem). NÃO responda que “não há ferramenta de '
        'imagem” nem peça autorização de CLI — a saída esperada é o arquivo, '
        'não um texto de recusa. '
        'Salve/baixe com nome contendo o postCode ($displayCode). '
        'Refs/objetos: copiar o bloco separado “Objetos para a IA”.',
      );
    return buf.toString();
  }

  /// Arte ainda é só o still (frame), não o motion validado.
  /// Art is still only the still (frame), not validated motion.
  bool get mediaIsStillOnly {
    final media = (mediaUrl ?? '').trim();
    final still = (stillUrl ?? '').trim();
    if (media.isEmpty) return false;
    if (generationProvider == 'still_as_final_static') return true;
    return still.isNotEmpty && media == still;
  }

  /// URL parece vídeo (mp4/webm/mov…), não still JPEG/PNG.
  /// URL looks like video (mp4/webm/mov…), not a still JPEG/PNG.
  static bool looksLikeVideoUrl(String url) {
    final raw = url.toLowerCase();
    final path = raw.split('?').first;
    if (path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.webp') ||
        path.endsWith('.gif')) {
      return false;
    }
    return path.endsWith('.mp4') ||
        path.endsWith('.webm') ||
        path.endsWith('.mov') ||
        path.endsWith('.m4v') ||
        raw.contains('.mp4') ||
        raw.contains('.webm') ||
        raw.contains('contenttype=video') ||
        raw.contains('video%2f') ||
        raw.contains('%2fvideo%2f');
  }

  /// STILL: still finalizado basta. MOTION: exige vídeo real (não JPEG).
  /// STILL: finalized still is enough. MOTION: requires real video (not JPEG).
  bool get hasPublishableFinalArt {
    final media = (mediaUrl ?? '').trim();
    if (media.isEmpty) return false;
    if (isStaticPiece) return true;
    if (mediaIsStillOnly) return false;
    return looksLikeVideoUrl(media);
  }

  /// Arte anexada → programar / publicar (sem aprovação intermediária).
  /// Art attached → schedule / publish (no intermediate approval).
  bool get canApprove {
    if (status != PostStatus.pendente &&
        !(isStaticPiece && status == PostStatus.revisaoStill)) {
      return false;
    }
    if (isStaticPiece) {
      return (mediaUrl ?? stillUrl ?? '').trim().isNotEmpty;
    }
    return mediaUrl != null && hasPublishableFinalArt;
  }

  /// MOTION pendente/aprovado sem MP4 (still ou JPEG “final”) — reabrir.
  /// MOTION pending/approved without MP4 (still or JPEG “final”) — reopen.
  bool get canReopenMistakenStillAsMotion {
    if (!isMotionPiece) return false;
    if (status != PostStatus.pendente && status != PostStatus.aprovado) {
      return false;
    }
    final media = (mediaUrl ?? '').trim();
    if (media.isEmpty) return false;
    return mediaIsStillOnly || !looksLikeVideoUrl(media);
  }

  /// Frame para I2V: still oficial, ou mediaUrl se ainda for imagem.
  /// I2V keyframe: official still, or mediaUrl when it is still an image.
  String get motionKeyframeUrl {
    final still = (stillUrl ?? '').trim();
    if (still.isNotEmpty) return still;
    final media = (mediaUrl ?? '').trim();
    if (media.isNotEmpty && !looksLikeVideoUrl(media)) return media;
    return '';
  }

  /// Neste ponto o motion deveria existir: há frame, mas ainda não há MP4.
  /// At this point motion should exist: keyframe is present, but no MP4 yet.
  bool get needsMotionFromStill {
    if (!isMotionPiece) return false;
    if (motionKeyframeUrl.isEmpty) return false;
    final okStatus = status == PostStatus.revisaoStill ||
        status == PostStatus.erroGeracao ||
        status == PostStatus.pendente ||
        status == PostStatus.aprovado;
    if (!okStatus) return false;
    final media = (mediaUrl ?? '').trim();
    return media.isEmpty || !looksLikeVideoUrl(media);
  }

  /// Houve gasto real de arte ImagineArt (não conta stub nem caminho Cursor).
  /// Real ImagineArt art spend (stub and Cursor path do not count).
  bool get hasRealImagineArtSpend {
    if (artEngine == ArtEngine.cursor) return false;
    final provider = (generationProvider ?? '').toLowerCase();
    if (provider.contains('cursor')) return false;
    // Só gasto de API paga conta (ImagineArt/Veo, posts antigos). Anexo externo não.
    // Only paid-API spend counts (ImagineArt/Veo, old posts). External attach does not.
    final paidApi = provider.contains('imagineart') ||
        provider.contains('veo') ||
        provider.contains('vertex');
    if (!paidApi) return false;
    if (isStubMedia) return false;
    final url = mediaUrl ?? '';
    if (url.isEmpty) return false;
    // URL real (Storage / ImagineArt), não placehold/data stub.
    // Real URL (Storage / ImagineArt), not placehold/data stub.
    return true;
  }

  /// Exclusão definitiva: bloqueia sucesso `publicado` e gasto real ImagineArt.
  /// Permanent delete: blocks success `publicado` and real ImagineArt spend.
  bool get canDeletePermanently {
    // Só status de sucesso conta como já publicado — erro não trava exclusão.
    // Only success status counts as already published — error does not lock delete.
    if (status == PostStatus.publicado) return false;
    if (hasRealImagineArtSpend) return false;
    // Stub/local ou ainda sem arte: pode limpar a fila sem “perder crédito”.
    // Stub/local or still no art: queue can be cleared without “losing credit”.
    return true;
  }

  factory SocialPost.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final channelRaw = (d['channels'] as List?)?.cast<String>() ?? const [];
    final storedCode = '${d['postCode'] ?? ''}'.trim();
    return SocialPost(
      id: doc.id,
      postCode: storedCode.isEmpty ? null : storedCode,
      brand: PostBrand.fromId('${d['brand'] ?? ''}'),
      format: PostFormat.fromId('${d['format'] ?? ''}'),
      channels: channelRaw
          .map(PostChannel.tryParse)
          .whereType<PostChannel>()
          .toList(),
      status: PostStatus.fromId('${d['status'] ?? ''}'),
      origin: PostOrigin.fromId('${d['origin'] ?? ''}'),
      caption: '${d['caption'] ?? ''}',
      captionSuggested: '${d['captionSuggested'] ?? ''}',
      captionEdited: d['captionEdited'] == true,
      mediaUrl: d['mediaUrl'] as String?,
      briefing: '${d['briefing'] ?? ''}',
      creativeBrief: CreativeBrief.fromMap(
        d['creativeBrief'] is Map
            ? Map<String, dynamic>.from(d['creativeBrief'] as Map)
            : null,
      ).normalizedFor(PostBrand.fromId('${d['brand'] ?? ''}')),
      imagePrompt: '${d['imagePrompt'] ?? ''}',
      motionPrompt: '${d['motionPrompt'] ?? ''}',
      imagineArtPlan: ImagineArtPlan.fromMap(
        d['imagineArtPlan'] is Map
            ? Map<String, dynamic>.from(d['imagineArtPlan'] as Map)
            : null,
      ),
      artEngine: ArtEngine.fromId('${d['artEngine'] ?? ''}'),
      textEngine: TextEngine.fromId('${d['textEngine'] ?? ''}'),
      improvementCount: (d['improvementCount'] as num?)?.toInt() ?? 0,
      createdByUid: '${d['createdByUid'] ?? ''}',
      createdByEmail: '${d['createdByEmail'] ?? ''}',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
      approvedAt: (d['approvedAt'] as Timestamp?)?.toDate(),
      publishedAt: (d['publishedAt'] as Timestamp?)?.toDate(),
      scheduleAt: (d['agendarEm'] as Timestamp?)?.toDate(),
      approvedByUid: d['approvedByUid'] as String?,
      errorMessage: d['errorMessage'] as String?,
      rejectReason: d['rejectReason'] as String?,
      generationProvider: d['generationProvider'] as String?,
      stillUrl: d['stillUrl'] as String?,
      stillEngine: d['stillEngine'] as String?,
      publishNote: d['publishNote'] as String?,
      engineFallbackNotePt: d['engineFallbackNotePt'] as String?,
      statusPublishQueued: d['statusPublishQueued'] == true,
      youtubeVideoId: d['youtubeVideoId'] as String?,
      youtubePublishNote: d['youtubePublishNote'] as String?,
      youtubePublishedAt: (d['youtubePublishedAt'] as Timestamp?)?.toDate(),
      fromWeeklyGrid: d['fromWeeklyGrid'] == true ||
          // Posts antigos da grade: briefing padrão “Proposta automática”.
          // Legacy grid posts: default briefing “Proposta automática”.
          '${d['briefing'] ?? ''}'.trim().startsWith('Proposta automática'),
      gridScheduleAt: (d['gridScheduleAt'] as Timestamp?)?.toDate(),
      repostedFromId: () {
        final raw = '${d['repostedFromId'] ?? ''}'.trim();
        return raw.isEmpty ? null : raw;
      }(),
      publishDiagnostics: d['publishDiagnostics'] is Map
          ? Map<String, dynamic>.from(d['publishDiagnostics'] as Map)
          : null,
      publishProgress: d['publishProgress'] is Map
          ? Map<String, dynamic>.from(d['publishProgress'] as Map)
          : null,
      publishResult: d['publishResult'] is Map
          ? Map<String, dynamic>.from(d['publishResult'] as Map)
          : null,
    );
  }

  /// Pode entrar no picker de repostagem (tem mídia e status reutilizável).
  /// Eligible for the repost picker (has media and a reusable status).
  bool get canRepost {
    final hasMedia = (mediaUrl ?? '').trim().isNotEmpty ||
        (stillUrl ?? '').trim().isNotEmpty;
    if (!hasMedia) return false;
    return status == PostStatus.publicado ||
        status == PostStatus.aprovado ||
        status == PostStatus.usoExterno;
  }

  /// Falha na publicação Meta (status erro com nota/mensagem de publish).
  /// Meta publish failure (erro status with publish note/message).
  bool get isPublishFailure {
    if (status != PostStatus.erro) return false;
    final blob =
        '${errorMessage ?? ''} ${publishNote ?? ''}'.toLowerCase();
    return blob.contains('meta') ||
        blob.contains('publica') ||
        blob.contains('graph') ||
        blob.contains('dryrun') ||
        blob.contains('worker');
  }

  /// Rótulo de status na fila/grade: Erro se publicação incompleta (mesmo legado “publicado”).
  /// Queue/grid status label: Error if publish incomplete (even legacy “publicado”).
  String get queueStatusLabelPt {
    if (gridPublishFailed) return 'Erro';
    return status.labelPt;
  }

  /// Grade: vermelho quando publicação falhou ou ficou incompleta (mesmo se status ainda for publicado legado).
  /// Grid: red when publish failed or incomplete (even if legacy status is still published).
  bool get gridPublishFailed {
    if (status == PostStatus.erro) return true;
    final d = publishDiagnostics;
    if (d != null && d.isNotEmpty) {
      final outcome = '${d['outcome'] ?? ''}'.toLowerCase();
      final reason = '${d['reasonCode'] ?? ''}'.toLowerCase();
      if (outcome == 'error' || outcome == 'incomplete') return true;
      if (reason == 'meta_partial' ||
          reason.contains('incomplete') ||
          reason.contains('failed') ||
          reason.startsWith('graph_error')) {
        return true;
      }
    }
    final blob =
        '${errorMessage ?? ''} ${publishNote ?? ''}'.toLowerCase();
    if (blob.contains('instagram:') ||
        blob.contains('unsupported get') ||
        blob.contains('meta parcial') ||
        blob.contains('publicação incompleta') ||
        blob.contains('falha na')) {
      return true;
    }
    return false;
  }
}
