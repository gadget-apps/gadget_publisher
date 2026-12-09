import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:file_picker_web/file_picker_web.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/app_colors.dart';
import '../../../core/web_download.dart';
import '../../generation/data/generation_service.dart';
import '../../generation/data/media_upload_service.dart';
import '../../generation/domain/brand_golden_rule.dart';
import '../../generation/domain/didactic_script_builder.dart';
import '../../generation/domain/imagineart_credit.dart';
import '../../generation/domain/reject_reason_category.dart';
import '../data/social_posts_repository.dart';
import '../domain/art_engine.dart';
import '../domain/creative_brief.dart';
import '../domain/social_post.dart';
import 'widgets/approve_dialog.dart';
import 'widgets/didactic_help.dart';
import 'widgets/flow_outcome_dialog.dart';
import 'widgets/web_video_player.dart';

/// Detalhe: revisar prompt → gerar arte → aprovar/reprovar / melhoria.
/// Detail: review prompt → generate art → approve/reject / improvement.
class PostDetailPage extends StatefulWidget {
  const PostDetailPage({
    super.key,
    required this.postId,
    this.uploadJustSucceeded = false,
  });

  final String postId;

  /// Veio do fluxo “Upload pronto” com sucesso.
  /// Came from the successful “ready upload” flow.
  final bool uploadJustSucceeded;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  late final TextEditingController _caption;
  late final TextEditingController _imagePrompt;
  late final TextEditingController _improve;
  late final TextEditingController _reject;
  String? _boundEditorsKey;
  String? _error;
  bool _busy = false;
  ArtEngine? _engineOverride;
  RejectReasonCategory? _rejectCategory;
  /// Duração escolhida na revisão de motion (5 / 8 / 15 s).
  /// Duration chosen on motion review (5 / 8 / 15 s).
  VideoDurationPreset _videoDuration = VideoDurationPreset.s5;
  /// Estilo de motion na confirmação da cena final.
  /// Motion style when confirming the final scene.
  MotionStyle _motionStyle = MotionStyle.fullScene;
  String? _motionOptionsBoundKey;
  /// Bytes do still recém-anexado (preview imediato sem CORS).
  /// Bytes of the just-attached still (instant preview without CORS).
  Uint8List? _localStillBytes;
  /// Evita disparar I2V automático mais de uma vez por post nesta tela.
  /// Prevents firing auto I2V more than once per post on this screen.
  String? _autoMotionStartedForPostId;
  String? _autoVeoStartedForPostId;

  @override
  void initState() {
    super.initState();
    _caption = TextEditingController();
    _imagePrompt = TextEditingController();
    _improve = TextEditingController();
    _reject = TextEditingController();
  }

  /// Neste ponto o motion deve nascer do still e preencher a área preta.
  /// At this point motion must come from the still and fill the black area.
  void _maybeAutoGenerateMotionFromStill(SocialPost post) {
    if (!post.needsMotionFromStill) return;
    if (_busy) return;
    if (_autoMotionStartedForPostId == post.id) return;
    _autoMotionStartedForPostId = post.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _generateMotionFromStill(post, silentStart: true);
    });
  }

  /// Retoma Vertex Veo sozinho (pós-ImagineArt ou post preso em aguardando Cursor).
  /// Resumes Vertex Veo alone (after ImagineArt or post stuck waiting for Cursor).
  void _maybeAutoResumeVeo(SocialPost post) {
    if (_busy) return;
    if (_autoVeoStartedForPostId == post.id) return;
    if (!post.isMotionPiece || post.motionKeyframeUrl.isEmpty) return;
    final media = (post.mediaUrl ?? '').trim();
    if (media.isNotEmpty && SocialPost.looksLikeVideoUrl(media)) return;
    final provider = (post.generationProvider ?? '').toLowerCase();
    final pendingAuto = post.status == PostStatus.gerando &&
        (provider.contains('vertex_veo') ||
            provider.contains('veo') ||
            provider.contains('motion_auto') ||
            provider.contains('ffmpeg'));
    final stuckWithoutMp4 = post.status == PostStatus.aguardandoArteCursor ||
        post.status == PostStatus.erroGeracao;
    if (!pendingAuto && !stuckWithoutMp4) return;
    _autoVeoStartedForPostId = post.id;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      setState(() {
        _busy = true;
        _error = null;
      });
      try {
        final ran = await context
            .read<GenerationService>()
            .maybeAutoResumeVeoMotion(post);
        if (!mounted) return;
        if (!ran) {
          _autoVeoStartedForPostId = null;
        }
      } on ArtEngineFallbackException catch (e) {
        if (!mounted) return;
        setState(() => _engineOverride = e.toEngine);
      } catch (e) {
        if (!mounted) return;
        _autoVeoStartedForPostId = null;
        setState(() => _error = e.toString());
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    });
  }

  @override
  void dispose() {
    _caption.dispose();
    _imagePrompt.dispose();
    _improve.dispose();
    _reject.dispose();
    super.dispose();
  }

  void _syncFields(SocialPost post) {
    // Só repovoa editores quando o servidor muda status/conteúdo (não a cada frame).
    // Only repopulates editors when server status/content changes (not every frame).
    final key =
        '${post.id}|${post.status.id}|${post.caption}|${post.imagePrompt}';
    if (_boundEditorsKey == key) return;
    _caption.text = post.caption;
    _imagePrompt.text = post.imagePrompt;
    _boundEditorsKey = key;
    // No retry / revisão de still, pré-seleciona o motor já usado no post.
    // On retry / still review, pre-select the engine already used on the post.
    if (_engineOverride == null &&
        post.canConfirmArt &&
        post.artEngine.available) {
      _engineOverride = post.artEngine;
    }
    // Sincroniza duração/estilo a partir do brief quando o post muda.
    // Sync duration/style from the brief when the post changes.
    final motionKey =
        '${post.id}|${post.creativeBrief.videoDuration.id}|${post.creativeBrief.motionStyle.id}|${post.status.id}';
    if (_motionOptionsBoundKey != motionKey) {
      _videoDuration = post.creativeBrief.videoDuration;
      _motionStyle = post.creativeBrief.motionStyle;
      _motionOptionsBoundKey = motionKey;
    }
  }

  /// Peça estática → flip para animação simples a partir do still.
  /// Static piece → flip to simple animation from the still.
  Future<void> _animateStillSimple(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<GenerationService>().enableSimpleStillAnimation(
            post: post,
            duration: _videoDuration,
          );
      if (mounted) {
        setState(() {
          _motionStyle = MotionStyle.simpleFromStill;
          _engineOverride ??= ArtEngine.imagineArt.available
              ? ArtEngine.imagineArt
              : ArtEngine.cursor;
        });
        await showFlowOutcomeDialog(
          context,
          success: true,
          title: 'Motion liberado',
          body:
              'O still NÃO foi publicado. Agora escolha o motor da cena final '
              '(ImagineArt ou Cursor) e confirme. Só depois disso dá para aprovar.',
          primaryLabel: 'Escolher motor neste post',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
        await showFlowOutcomeDialog(
          context,
          success: false,
          title: 'Falha ao liberar motion',
          body: '$e',
          primaryLabel: 'Fechar',
          secondaryLabel: 'Ir para a fila',
          secondaryAction: FlowOutcomeAction.goQueue,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reopenMistakenStill(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<GenerationService>().reopenMistakenStillForMotion(post);
      if (!mounted) return;
      await showFlowOutcomeDialog(
        context,
        success: true,
        title: 'Reaberto para motion',
        body:
            'Agendamento/aprovação do still foi desfeito. '
            'Escolha o motor da cena final e gere o vídeo antes de aprovar de novo.',
        primaryLabel: 'Continuar neste post',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
        await showFlowOutcomeDialog(
          context,
          success: false,
          title: 'Não deu para reabrir',
          body: '$e',
          primaryLabel: 'Fechar',
          secondaryLabel: 'Ir para a fila',
          secondaryAction: FlowOutcomeAction.goQueue,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Gera o MP4 a partir do still e preenche a área de validação do motion.
  /// Generates the MP4 from the still and fills the motion validation area.
  Future<void> _generateMotionFromStill(
    SocialPost post, {
    bool silentStart = false,
  }) async {
    setState(() {
      _busy = true;
      _error = null;
      _engineOverride = ArtEngine.imagineArt;
      _motionStyle = MotionStyle.simpleFromStill;
    });
    try {
      var prompt = _imagePrompt.text.trim().length >= 80
          ? _imagePrompt.text.trim()
          : post.imagePrompt.trim();
      // Upload Reels às vezes chega com prompt curto — completa para I2V.
      // Reels upload sometimes arrives with a short prompt — pad it for I2V.
      if (prompt.length < 80) {
        prompt =
            '${prompt.isEmpty ? post.briefing.trim() : prompt} '
            'Subtle natural motion from the approved still keyframe. '
            'Keep composition, typography and logo locked. No reframe. '
            'Brand: ${post.brand.label}. Format: ${post.format.label}.';
      }
      await context.read<GenerationService>().confirmArtGeneration(
            post: post,
            caption: _caption.text.trim().isNotEmpty
                ? _caption.text
                : post.caption,
            imagePrompt: prompt,
            artEngine: ArtEngine.imagineArt,
            videoDuration: _videoDuration,
            motionStyle: MotionStyle.simpleFromStill,
          );
      if (!mounted) return;
      if (!silentStart) {
        await showFlowOutcomeDialog(
          context,
          success: true,
          title: 'Motion em geração',
          body:
              'ImagineArt está animando o still. Em seguida o vídeo aparece '
              'na área preta para você validar.',
          primaryLabel: 'Continuar neste post',
        );
      }
    } on ArtEngineFallbackException catch (e) {
      // Só chega aqui se Veo também falhou (último motor = Cursor).
      // Only reaches here if Veo also failed (last engine = Cursor).
      if (!mounted) return;
      setState(() => _engineOverride = e.toEngine);
      if (!silentStart) {
        await showFlowOutcomeDialog(
          context,
          success: true,
          title: 'Cadeia automática esgotada',
          body: '${e.messagePt}\n\n'
              'Use o motor ${e.toEngine.label} para anexar o MP4.',
          primaryLabel: 'Continuar neste post',
        );
      }
    } catch (e) {
      if (!mounted) return;
      _autoMotionStartedForPostId = null;
      setState(() => _error = e.toString());
      await showFlowOutcomeDialog(
        context,
        success: false,
        title: 'Falha ao gerar motion',
        body: '$e',
        primaryLabel: 'Fechar',
        secondaryLabel: 'Ir para a fila',
        secondaryAction: FlowOutcomeAction.goQueue,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmStill(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<GenerationService>().confirmStillGeneration(
            post: post,
            caption: _caption.text,
            imagePrompt: _imagePrompt.text,
          );
      if (!mounted) return;
      final action = await showFlowOutcomeDialog(
        context,
        success: true,
        title: 'Texto aprovado',
        body:
            'Próximo passo: gere o still fora do app e use '
            '“Anexar still na aplicação”. ImagineArt ainda NÃO roda agora.',
        primaryLabel: 'Continuar neste post',
      );
      if (mounted && action != null) await _applyFlowOutcome(action);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
        final action = await showFlowOutcomeDialog(
          context,
          success: false,
          title: 'Falha ao liberar still',
          body: '$e',
          primaryLabel: 'Fechar',
          secondaryLabel: 'Ir para a fila',
          secondaryAction: FlowOutcomeAction.goQueue,
        );
        if (mounted && action != null) await _applyFlowOutcome(action);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// STILL (config): still aprovado = arte final → agenda/publica.
  /// STILL (config): approved still = final art → schedule/publish.
  Future<void> _approveStillAsFinal(SocialPost post) async {
    if (!post.isStaticPiece) {
      await showFlowOutcomeDialog(
        context,
        success: false,
        title: 'Peça é MOTION',
        body:
            'Na configuração este post é motion. O still é só intermediário — '
            'gere e valide o vídeo antes de agenda/publicar.',
        primaryLabel: 'Entendi',
      );
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final gen = context.read<GenerationService>();
      final repo = context.read<SocialPostsRepository>();
      // Salva a legenda revisada e libera pendente — sem abrir publicar agora.
      // Saves the reviewed caption and unlocks pending — does not open publish now.
      final edited = _caption.text.trim() != post.captionSuggested.trim();
      await repo.saveCaption(post.id, _caption.text, edited: edited);
      await gen.approveStillAsFinalArt(
        post: post,
        caption: _caption.text,
      );
      if (!mounted) return;
      final stayAction = await showFlowOutcomeDialog(
        context,
        success: true,
        title: 'Still e legenda aprovados',
        body:
            'Ainda NÃO foi publicado. Revise se quiser e use '
            '“Aprovar…” para agendar, publicar ou só baixar.',
        primaryLabel: 'Continuar neste post',
      );
      if (mounted && stayAction != null) {
        await _applyFlowOutcome(stayAction);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
        await showFlowOutcomeDialog(
          context,
          success: false,
          title: 'Falha ao finalizar',
          body: '$e',
          primaryLabel: 'Fechar',
          secondaryLabel: 'Ir para a fila',
          secondaryAction: FlowOutcomeAction.goQueue,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Feedback pós-aprovação + atalho para panorama/fila/worker.
  /// Post-approval feedback + shortcut to panorama/queue/worker.
  Future<void> _showApproveSuccess({DateTime? scheduledAt}) async {
    final fmt = DateFormat('dd/MM/yyyy HH:mm');
    final isNow = scheduledAt == null;
    final action = await showFlowOutcomeDialog(
      context,
      success: true,
      title: isNow ? 'Aprovado — na fila Meta' : 'Aprovado e agendado',
      body: isNow
          ? 'Sucesso. O worker Meta publica em até ~5 min '
              '(dryRun até configurar a página). '
              'Use “Rodar publicação agora” neste post se quiser forçar.'
          : 'Sucesso. Agendado para ${fmt.format(scheduledAt)}. '
              'O panorama abre na semana desse horário '
              '(não na semana de hoje, se for outra).',
      primaryLabel: isNow ? 'Rodar publicação agora' : 'Ver no panorama',
      primaryAction:
          isNow ? FlowOutcomeAction.runPublish : FlowOutcomeAction.goAgenda,
      secondaryLabel: 'Ir para a fila',
      secondaryAction: FlowOutcomeAction.goQueue,
    );
    if (!mounted || action == null) return;
    if (!isNow &&
        action == FlowOutcomeAction.goAgenda &&
        scheduledAt != null) {
      final dayKey =
          '${scheduledAt.year.toString().padLeft(4, '0')}-'
          '${scheduledAt.month.toString().padLeft(2, '0')}-'
          '${scheduledAt.day.toString().padLeft(2, '0')}';
      context.go('/?day=$dayKey');
      return;
    }
    await _applyFlowOutcome(action);
  }

  /// Baixa a arte final no navegador (motion ou still).
  /// Downloads final art in the browser (motion or still).
  Future<void> _downloadFinalArt(SocialPost post) async {
    final url = (post.mediaUrl ?? '').trim();
    if (url.isEmpty) {
      throw StateError('Sem arte final para baixar.');
    }
    final isVideo = SocialPost.looksLikeVideoUrl(url);
    final ext = isVideo
        ? (url.contains('.webm') ? 'webm' : 'mp4')
        : (url.contains('.jpg') || url.contains('.jpeg')
            ? 'jpg'
            : url.contains('.webp')
                ? 'webp'
                : 'png');
    final fileName =
        '${post.brand.id}_${post.format.id}_${post.id}.$ext';
    final mime = isVideo
        ? (ext == 'webm' ? 'video/webm' : 'video/mp4')
        : (ext == 'jpg'
            ? 'image/jpeg'
            : ext == 'webp'
                ? 'image/webp'
                : 'image/png');
    if (url.startsWith('data:')) {
      downloadDataUrlInBrowser(dataUrl: url, fileName: fileName);
      return;
    }
    Uint8List bytes;
    try {
      bytes = await context.read<MediaUploadService>().downloadBytes(url);
    } catch (_) {
      // CDN externo (ex. ImagineArt): baixa via HTTP.
      // External CDN (e.g. ImagineArt): download via HTTP.
      final res = await http.get(Uri.parse(url));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw StateError('Download HTTP ${res.statusCode} para $url');
      }
      bytes = res.bodyBytes;
    }
    if (bytes.isEmpty) {
      throw StateError('Arquivo vazio no download.');
    }
    downloadBytesInBrowser(
      bytes: bytes,
      fileName: fileName,
      mimeType: mime,
    );
  }

  Future<void> _exportForOtherChannels(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = context.read<SocialPostsRepository>();
      final edited = _caption.text.trim() != post.captionSuggested.trim();
      await repo.saveCaption(post.id, _caption.text, edited: edited);
      await _downloadFinalArt(post);
      await repo.markForOtherChannels(post.id);
      if (!mounted) return;
      final action = await showFlowOutcomeDialog(
        context,
        success: true,
        title: post.isMotionPiece
            ? 'Motion baixado'
            : 'Arte baixada',
        body:
            'Download iniciado. Status: Baixado / outros canais — '
            'sem agendar e sem postar no Meta. Use o arquivo em YouTube, '
            'LinkedIn, site, etc.',
        primaryLabel: 'Ir para a fila',
        primaryAction: FlowOutcomeAction.goQueue,
        secondaryLabel: 'Ficar neste post',
        secondaryAction: FlowOutcomeAction.stay,
      );
      if (mounted && action != null) await _applyFlowOutcome(action);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
        await showFlowOutcomeDialog(
          context,
          success: false,
          title: 'Falha ao baixar',
          body: '$e',
          primaryLabel: 'Fechar',
          secondaryLabel: 'Ir para a fila',
          secondaryAction: FlowOutcomeAction.goQueue,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _applyFlowOutcome(FlowOutcomeAction action) async {
    switch (action) {
      case FlowOutcomeAction.stay:
        return;
      case FlowOutcomeAction.goAgenda:
        context.go('/agenda');
      case FlowOutcomeAction.goQueue:
        context.go('/fila');
      case FlowOutcomeAction.runPublish:
        await _runPublishTick();
    }
  }

  Future<void> _confirmArt(SocialPost post) async {
    final engine = _engineOverride;
    if (engine == null) {
      setState(
        () => _error =
            'Escolha o motor da cena final (ImagineArt ou Cursor).',
      );
      return;
    }
    if (!engine.available) {
      setState(() => _error = '${engine.label} ainda não está ligado.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<GenerationService>().confirmArtGeneration(
            post: post,
            caption: _caption.text,
            imagePrompt: _imagePrompt.text,
            artEngine: engine,
            videoDuration: _videoDuration,
            motionStyle: _motionStyle,
          );
      if (!mounted) return;
      if (engine == ArtEngine.cursor) {
        await showFlowOutcomeDialog(
          context,
          success: true,
          title: 'Cursor liberado',
          body:
              'Gere a cena neste chat e anexe a arte no post. '
              'Sem crédito ImagineArt.',
          primaryLabel: 'Continuar neste post',
        );
      }
    } on ArtEngineFallbackException catch (e) {
      if (!mounted) return;
      setState(() => _engineOverride = e.toEngine);
      await showFlowOutcomeDialog(
        context,
        success: true,
        title: 'ImagineArt sem saldo',
        body: '${e.messagePt}\n\n'
            'O pedido já está no motor ${e.toEngine.label}. '
            'Copie o handoff e gere a arte por aqui.',
        primaryLabel: 'Continuar neste post',
      );
    } catch (e) {
      if (!mounted) return;
      // Rede/CF antiga: ainda detecta “sem crédito” e tenta o fallback.
      // Network/old CF: still detects “no credit” and attempts fallback.
      if (engine == ArtEngine.imagineArt && isImagineArtNoCreditError(e)) {
        try {
          await context.read<GenerationService>().confirmArtGeneration(
                post: post,
                caption: _caption.text,
                imagePrompt: _imagePrompt.text,
                artEngine: ArtEngine.cursor,
                videoDuration: _videoDuration,
                motionStyle: _motionStyle,
              );
          if (!mounted) return;
          setState(() => _engineOverride = ArtEngine.cursor);
          await showFlowOutcomeDialog(
            context,
            success: true,
            title: 'ImagineArt sem saldo',
            body: '$imagineArtNoCreditFallbackPt\n\n'
                'Pedido liberado no Cursor.',
            primaryLabel: 'Continuar neste post',
          );
          return;
        } catch (_) {
          // segue para erro genérico abaixo
          // fall through to generic error below
        }
      }
      setState(() => _error = e.toString());
      await showFlowOutcomeDialog(
        context,
        success: false,
        title: 'Falha na cena final',
        body: '$e',
        primaryLabel: 'Fechar',
        secondaryLabel: 'Ir para a fila',
        secondaryAction: FlowOutcomeAction.goQueue,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyCursorHandoff(SocialPost post) async {
    await Clipboard.setData(ClipboardData(text: post.cursorHandoffPt));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pedido copiado — cole neste chat do Cursor.'),
      ),
    );
  }

  Future<void> _copyCursorStillHandoff(SocialPost post) async {
    await Clipboard.setData(ClipboardData(text: post.cursorStillHandoffPt));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pedido do still copiado — cole neste chat do Cursor.'),
      ),
    );
  }

  Future<void> _copyHandoffObjects(SocialPost post) async {
    await Clipboard.setData(ClipboardData(text: post.handoffObjectsBlockPt));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Caminhos de Posts Redes Sociais copiados — anexe no Gemini/outra IA.',
        ),
      ),
    );
  }

  /// Copia o caminho da pasta do kit para colar no Explorer.
  /// Copies the kit folder path to paste into Explorer.
  Future<void> _copyStillKitFolderPath(SocialPost post) async {
    final folder = post.stillKitFolderWindows;
    await Clipboard.setData(ClipboardData(text: folder));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Caminho copiado — cole no Explorer (Ctrl+V):\n$folder'),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  /// Monta/atualiza Envio_IA\{postId} via agentinho local (histórico preservado).
  /// Builds/updates Envio_IA\{postId} via local agent (history preserved).
  Future<void> _prepareStillKitFolder(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final folder =
          await context.read<GenerationService>().prepareStillKitFolder(post);
      await Clipboard.setData(ClipboardData(text: folder));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pasta pronta — caminho copiado:\n$folder'),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _error =
              'Não deu para montar a pasta no disco. '
              'Use Preparar de novo ou avise no chat.\n$e';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Anexa ou troca o still pela aplicação (file picker → Storage → revisão).
  /// Attaches or replaces the still from the app (file picker → Storage → review).
  Future<void> _attachStillFromApp(SocialPost post) async {
    // FileType.image evita filtro Windows só em *.png; blur:false no web.
    // FileType.image avoids Windows *.png-only filter; blur:false on web.
    final files = await FilePicker.pickFiles(
      type: FileType.image,
      webOptions: const FilePickerWebOptions(
        cancelUploadOnWindowBlur: false,
      ),
    );
    if (files.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum arquivo selecionado.')),
      );
      return;
    }
    final file = files.first;
    late final Uint8List raw;
    try {
      raw = await file.readAsBytes();
    } catch (e) {
      setState(() => _error = 'Não foi possível ler o arquivo do still: $e');
      return;
    }
    if (raw.isEmpty) {
      setState(() => _error = 'Arquivo do still vazio.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Anexando still (${file.name})…')),
      );
    }
    try {
      setState(() => _localStillBytes = raw);
      await context.read<GenerationService>().attachCursorStillBytes(
            post: post,
            bytes: raw,
            fileName: file.name,
          );
      if (!mounted) return;
      // Próximo passo é neste post — sem atalho para a fila.
      // Next step is on this post — no queue shortcut.
      final replacing = post.canReplaceAttachedStill;
      final action = await showFlowOutcomeDialog(
        context,
        success: true,
        title: replacing ? 'Still trocado' : 'Still anexado',
        body: post.isStaticPiece
            ? 'Legenda gerada pela imagem. Revise a legenda e use '
                '“Aprovar still e legenda” — ainda sem publicar.'
            : 'Still anexado e legenda gerada pela imagem. '
                'Revise a legenda; depois escolha o motor e valide o vídeo.',
        primaryLabel: 'Continuar neste post',
      );
      if (mounted && action != null) await _applyFlowOutcome(action);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Falha ao anexar still: $e');
        final action = await showFlowOutcomeDialog(
          context,
          success: false,
          title: 'Falha ao anexar still',
          body: '$e',
          primaryLabel: 'Fechar',
          secondaryLabel: 'Ir para a fila',
          secondaryAction: FlowOutcomeAction.goQueue,
        );
        if (mounted && action != null) await _applyFlowOutcome(action);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approve(SocialPost post) async {
    if (!post.canApprove) return;
    final result = await showApproveConfirmDialog(context, post: post);
    if (result == null || !mounted) return;
    if (result.choice == ApproveChoice.downloadOnly) {
      await _exportForOtherChannels(post);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = context.read<SocialPostsRepository>();
      final edited = _caption.text.trim() != post.captionSuggested.trim();
      await repo.saveCaption(post.id, _caption.text, edited: edited);
      if (result.choice == ApproveChoice.now) {
        await repo.approveNow(post.id);
      } else {
        await repo.approveSchedule(post.id, result.scheduleAt!);
      }
      if (!mounted) return;
      await _showApproveSuccess(
        scheduledAt: result.choice == ApproveChoice.schedule
            ? result.scheduleAt
            : null,
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
        await showFlowOutcomeDialog(
          context,
          success: false,
          title: 'Falha na aprovação',
          body: '$e',
          primaryLabel: 'Fechar',
          secondaryLabel: 'Ir para a fila',
          secondaryAction: FlowOutcomeAction.goQueue,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _doReject(SocialPost post) async {
    if (!post.canRejectAndRemount) return;
    final cat = _rejectCategory;
    if (cat == null) {
      setState(() => _error = 'Escolha o tipo de problema na reprovação.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<GenerationService>().rejectAndRotateTextEngine(
            post: post,
            reason: cat.toFeedback(_reject.text),
          );
      _reject.clear();
      _rejectCategory = null;
      _boundEditorsKey = null;
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Só a legenda — still permanece; operador também pode editar à mão.
  /// Caption only — still stays; operator may also edit by hand.
  Future<void> _regenerateCaption(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final cap = await context
          .read<GenerationService>()
          .regenerateCaptionFromStill(post: post);
      _boundEditorsKey = null;
      setState(() => _caption.text = cap);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runPublishTick() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final summary =
          await context.read<GenerationService>().runPublishTick();
      if (!mounted) return;
      final published = summary['published'] ?? 0;
      final failed = summary['failed'] ?? 0;
      final dry = summary['dryRun'];
      final ok = failed == 0;
      await showFlowOutcomeDialog(
        context,
        success: ok,
        title: ok ? 'Publicação OK' : 'Publicação com falhas',
        body:
            'Worker terminou.\nPublicados: $published\nFalhas: $failed\n'
            'dryRun=$dry'
            '${ok ? '\n\nSe dryRun=true, foi só simulação (Meta ainda não posta de verdade).' : ''}',
        primaryLabel: ok ? 'Ver fila' : 'Ficar neste post',
        primaryAction:
            ok ? FlowOutcomeAction.goQueue : FlowOutcomeAction.stay,
        secondaryLabel: 'Ver agenda',
        secondaryAction: FlowOutcomeAction.goAgenda,
      ).then((action) async {
        if (!mounted || action == null) return;
        await _applyFlowOutcome(action);
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Falha no worker de publicação: $e');
        await showFlowOutcomeDialog(
          context,
          success: false,
          title: 'Worker falhou',
          body: '$e',
          primaryLabel: 'Fechar',
          secondaryLabel: 'Ir para a fila',
          secondaryAction: FlowOutcomeAction.goQueue,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _retryPublish(String postId) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final summary =
          await context.read<GenerationService>().retryPublish(postId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Retry: publicados ${summary['published'] ?? 0}, '
            'falhas ${summary['failed'] ?? 0}.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = 'Falha ao republicar: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _doImprove(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<GenerationService>().requestImprovement(
            post: post,
            instructions: _improve.text,
          );
      _improve.clear();
      _boundEditorsKey = null;
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _brandHeader(PostBrand brand) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'MARCA EM TRABALHO',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: AppColors.text.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            brand.label,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              height: 1.1,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<SocialPostsRepository>();
    return StreamBuilder<SocialPost?>(
      stream: repo.watchById(widget.postId),
      builder: (context, snap) {
        final postTitle = snap.data?.brand.label;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              postTitle ?? 'Detalhe do post',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go('/'),
            ),
          ),
          body: Builder(
            builder: (context) {
              if (snap.hasError) {
                return Center(child: Text('${snap.error}'));
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final post = snap.data;
              if (post == null) {
                return const Center(child: Text('Post não encontrado.'));
              }
              _syncFields(post);
              _maybeAutoResumeVeo(post);
              _maybeAutoGenerateMotionFromStill(post);

              final reviewingPrompt = post.status == PostStatus.revisaoPrompt;
              final reviewingStill = post.status == PostStatus.revisaoStill;
              final waitingStill =
                  post.status == PostStatus.aguardandoStillCursor;
              final waitingCursor =
                  post.status == PostStatus.aguardandoArteCursor;
              final captionEditable = reviewingPrompt ||
                  reviewingStill ||
                  waitingStill ||
                  waitingCursor ||
                  post.status == PostStatus.pendente ||
                  post.status == PostStatus.rascunho;
              // Um só player quando VALIDAR MOTION já cobre a prévia.
              // Single player when VALIDAR MOTION already covers the preview.
              final showValidateMotion =
                  post.canApprove && post.isMotionPiece;
              final captionText = _caption.text.trim().toLowerCase();
              // Placeholder / passo ainda sem legenda real → não mostra o campo.
              // Placeholder / step without real caption → do not show the field.
              final captionIsPlaceholder = captionText.isEmpty ||
                  captionText.contains('legenda final será gerada') ||
                  captionText.startsWith('revise o prompt') ||
                  reviewingPrompt ||
                  waitingStill;

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (widget.uploadJustSucceeded) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppColors.primary,
                              width: 2,
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.check_circle,
                                color: AppColors.primary,
                                size: 26,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Arquivo enviado com sucesso. '
                                  'A arte abaixo é a que subiu no Storage/fila.',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      _brandHeader(post.brand),
                      const SizedBox(height: 12),
                      const TipBanner(text: BrandGoldenRule.uiBannerPt),
                  const SizedBox(height: 8),
                  TipBanner(
                    text: reviewingPrompt
                        ? 'Aprove o texto → liberar still fora do app (Cursor). ImagineArt só no final.'
                        : waitingStill
                            ? 'Still fora do app: gere na IA e anexe o arquivo aqui (Anexar still na aplicação).'
                            : post.canApproveStillAsFinal
                                ? 'Config STILL: anexar still → revisar legenda → Aprovar…'
                                : reviewingStill ||
                                        (post.status == PostStatus.erroGeracao &&
                                            post.canConfirmArt)
                                    ? 'Config MOTION: still ok → gerar e validar o vídeo antes de agenda/publicar.'
                                    : post.status ==
                                            PostStatus.aguardandoArteCursor
                                        ? 'Proposta liberada para o Cursor. Copie o pedido, cole neste chat '
                                            'e peça para gerar a cena final do post.'
                                        : post.isMotionPiece
                                            ? 'Config MOTION: valide o vídeo final, depois Aprovar → agenda/publica.'
                                            : 'Config STILL: valide a arte, depois Aprovar → agenda/publica.',
                  ),
                  if (post.status == PostStatus.aprovado) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: post.canReopenMistakenStillAsMotion
                            ? const Color(0xFFFFF3E0)
                            : const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: post.canReopenMistakenStillAsMotion
                              ? const Color(0xFFF57C00)
                              : AppColors.success,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                post.canReopenMistakenStillAsMotion
                                    ? Icons.warning_amber_rounded
                                    : Icons.check_circle,
                                color: post.canReopenMistakenStillAsMotion
                                    ? const Color(0xFFF57C00)
                                    : AppColors.success,
                                size: 28,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  post.canReopenMistakenStillAsMotion
                                      ? 'Aprovado com o STILL — falta o vídeo'
                                      : 'Aprovado com sucesso',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17,
                                    color: post.canReopenMistakenStillAsMotion
                                        ? const Color(0xFFE65100)
                                        : const Color(0xFF1B5E20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            post.canReopenMistakenStillAsMotion
                                ? 'Este item foi agendado/aprovado com a imagem '
                                    'parada no lugar do motion. Ainda NÃO é o '
                                    'vídeo final. Reabra para gerar a cena.'
                                : post.scheduleAt != null
                                    ? 'Agendado para ${DateFormat('dd/MM/yyyy HH:mm').format(post.scheduleAt!)}. '
                                        'O worker Meta publica nesse horário '
                                        '(dryRun = simulação até configurar a página).'
                                    : 'Na fila do worker Meta (~5 min) ou use '
                                        '“Rodar publicação agora” abaixo. '
                                        'dryRun = simulação até configurar a página.',
                            style: const TextStyle(height: 1.4, fontSize: 14),
                          ),
                          if ((post.publishNote ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Nota: ${post.publishNote}',
                              style: const TextStyle(
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (post.canReopenMistakenStillAsMotion) ...[
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _reopenMistakenStill(post),
                              icon: const Icon(Icons.undo),
                              label: const Text(
                                'Reabrir — gerar motion (desfaz agendamento)',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  if (post.needsMotionFromStill &&
                      !post.canConfirmArt) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F2FD),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFF1565C0),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'MOTION A PARTIR DO STILL',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: Color(0xFF0D47A1),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _busy || post.status == PostStatus.gerando
                                ? 'Gerando o vídeo a partir do still… '
                                    'em seguida ele aparece na área preta.'
                                : 'Neste ponto o vídeo nasce do still e '
                                    'aparece na área preta. A geração inicia '
                                    'automaticamente.',
                            style: const TextStyle(fontSize: 13, height: 1.4),
                          ),
                          if (post.motionKeyframeUrl.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            AspectRatio(
                              aspectRatio: post.format == PostFormat.feed
                                  ? 1.0
                                  : 9 / 16,
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  color: Colors.black,
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(8)),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.network(
                                        post.motionKeyframeUrl,
                                        fit: BoxFit.contain,
                                        webHtmlElementStrategy:
                                            WebHtmlElementStrategy.prefer,
                                        errorBuilder: (_, __, ___) =>
                                            const Center(
                                          child: Text(
                                            'Still não carregou.',
                                            style:
                                                TextStyle(color: Colors.white),
                                          ),
                                        ),
                                      ),
                                      if (_busy ||
                                          post.status == PostStatus.gerando)
                                        const ColoredBox(
                                          color: Color(0x99000000),
                                          child: Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                CircularProgressIndicator(
                                                  color: Colors.white,
                                                ),
                                                SizedBox(height: 12),
                                                Text(
                                                  'Gerando motion…',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _generateMotionFromStill(post),
                            icon: const Icon(Icons.animation),
                            label: Text(
                              _busy || post.status == PostStatus.gerando
                                  ? 'Gerando motion…'
                                  : 'Gerar motion a partir do still',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (post.status == PostStatus.usoExterno) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F2FD),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: const Color(0xFF1565C0),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.download_done,
                                color: Color(0xFF1565C0),
                                size: 28,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Baixado / outros canais',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17,
                                    color: Color(0xFF0D47A1),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Arte validada sem postar no Meta. '
                            'Pode baixar de novo se precisar.',
                            style: TextStyle(height: 1.4, fontSize: 14),
                          ),
                          if ((post.publishNote ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Nota: ${post.publishNote}',
                              style: const TextStyle(
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () async {
                                    setState(() {
                                      _busy = true;
                                      _error = null;
                                    });
                                    try {
                                      await _downloadFinalArt(post);
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text('Download iniciado.'),
                                        ),
                                      );
                                    } catch (e) {
                                      if (mounted) {
                                        setState(() => _error = '$e');
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() => _busy = false);
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.download),
                            label: Text(
                              post.isMotionPiece
                                  ? 'Baixar motion de novo'
                                  : 'Baixar arte de novo',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (post.status == PostStatus.erro ||
                      post.isPublishFailure) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.exception,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: AppColors.exception,
                                size: 28,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Falha na publicação',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17,
                                    color: AppColors.exception,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            post.errorMessage ??
                                post.publishNote ??
                                'Erro sem detalhe. Use “Tentar publicar de novo”.',
                            style: const TextStyle(height: 1.4, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                  // Still intermediário: some se já há arte final / bloco VALIDAR MOTION.
                  // Intermediate still: hide if final art / VALIDAR MOTION is already shown.
                  if ((post.stillUrl ?? '').trim().isNotEmpty &&
                      !showValidateMotion &&
                      ((post.mediaUrl ?? '').trim().isEmpty ||
                          ((post.mediaUrl ?? '').trim() !=
                                  (post.stillUrl ?? '').trim() &&
                              !post.isMotionPiece))) ...[
                    const SizedBox(height: 12),
                    _StillPreviewCard(
                      stillUrl: post.stillUrl!,
                      stillEngine: post.stillEngine,
                      format: post.format,
                      localBytes: _localStillBytes,
                      onBytesLoaded: (url, bytes) {
                        _localStillBytes = bytes;
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  DidacticHelp(
                    initiallyExpanded: reviewingStill || waitingStill,
                    title: reviewingPrompt
                        ? 'Passo 1 — texto (sem crédito ImagineArt)'
                        : waitingStill
                            ? 'Passo 2 — still fora do app'
                            : reviewingStill
                                ? 'Passo 3 — still → motor final'
                                : post.status == PostStatus.aguardandoArteCursor
                                    ? 'Aguardando arte no chat Cursor'
                                    : 'Guia rápido desta tela',
                    body: reviewingPrompt
                        ? '1) Revise o PROMPT do still (cena/arte).\n'
                            '2) Aprovar texto → libera geração do still.\n'
                            '3) A LEGENDA FINAL nasce ao anexar o still.\n'
                            '4) ImagineArt ainda NÃO roda neste passo.'
                        : waitingStill
                            ? '1) Gere o still a partir do prompt/brief.\n'
                                '2) Anexe o arquivo na aplicação.\n'
                                '3) Sem crédito ImagineArt neste passo.\n'
                                '4) Ao anexar, a legenda é gerada — ainda sem publicar.'
                            : post.canApproveStillAsFinal
                                ? '1) Confira o still e a legenda gerada.\n'
                                    '2) Se errou a arte, use Trocar still.\n'
                                    '3) “Aprovar still e legenda” — ainda SEM publicar.\n'
                                    '4) Depois use Aprovar… para agendar/publicar.'
                                : reviewingStill
                                    ? '1) Confira o still e a legenda gerada.\n'
                                        '2) Se errou, use Trocar still.\n'
                                        '3) Revise a legenda antes do motor da motion.\n'
                                        '4) Depois escolha o motor da motion.'
                                : post.status == PostStatus.aguardandoArteCursor
                                    ? '1) Copiar pedido (texto).\n'
                                        '2) Copiar caminhos dos arquivos do kit e anexar um a um na IA.\n'
                                        '3) Gerar/entregar a arte.\n'
                                        '4) Ou volte a ajustar a proposta se quiser.'
                                    : '• Legenda = o texto que acompanha a arte nas redes.\n'
                                        '• “Restaurar sugestão IA” volta o texto que a IA propôs.\n'
                                        '• Legenda: edite à mão, “Gerar outra legenda” (still fica) '
                                    'ou reprove/melhoria para nova proposta.\n'
                                    '• Melhoria = nova proposta (descarta still/arte).\n'
                                    '• Reprovar = nova proposta com motivo (obrigatório).\n\n'
                                    'Lembrete: aprovar não é o mesmo que “já postei no Instagram à mão”. '
                                    'É liberar este sistema a enviar (agora ou no horário agendado).',
                    action: post.canReplaceAttachedStill
                        ? Align(
                            alignment: Alignment.centerLeft,
                            child: FilledButton.tonalIcon(
                              onPressed: _busy
                                  ? null
                                  : () => _attachStillFromApp(post),
                              icon: const Icon(Icons.upload_file),
                              label: const Text('Trocar still'),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${post.brand.label} · ${post.format.label} · ${post.status.labelPt}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'IA texto: ${post.textEngine.label} · arte: ${post.artEngine.label}',
                          ),
                          Text(
                            'Canais: ${post.channels.map((c) => c.label).join(', ')}',
                          ),
                          if (post.wantsYoutube) ...[
                            Text(
                              (post.youtubeVideoId ?? '').trim().isNotEmpty
                                  ? 'YouTube: publicado (${post.youtubeVideoId})'
                                  : (post.youtubePublishNote ?? '').trim().isNotEmpty
                                      ? 'YouTube: ${post.youtubePublishNote}'
                                      : 'YouTube: Shorts no mesmo horário do Reels '
                                          '(mesmo vídeo; worker API).',
                              style: const TextStyle(height: 1.35),
                            ),
                          ],
                          Text(
                            'Origem: ${post.origin.id} · melhorias ${post.improvementCount}/${SocialPost.maxImprovements}',
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Brief criativo: ${post.creativeBrief.summaryPt}',
                            style: const TextStyle(height: 1.35),
                          ),
                          if (post.creativeBrief.objective.trim().isNotEmpty)
                            Text(
                              'Objetivo: ${post.creativeBrief.objective}',
                              style: const TextStyle(height: 1.35),
                            ),
                          if (post.creativeBrief.hookOnArt.trim().isNotEmpty)
                            Text(
                              'Gancho na arte: ${post.creativeBrief.hookOnArt}',
                              style: const TextStyle(height: 1.35),
                            ),
                          if (post.imagineArtPlan.steps.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              'ImagineArt (${post.imagineArtPlan.confidence.labelPt}): '
                              '${post.imagineArtPlan.summaryPt}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                            Text(
                              post.imagineArtPlan.toolsLine,
                              style: const TextStyle(height: 1.35),
                            ),
                            Text(
                              post.imagineArtPlan.creditWarningPt,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                            for (final r in post.imagineArtPlan.rationalePt)
                              Text(
                                '· $r',
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            for (var i = 0;
                                i < post.imagineArtPlan.steps.length;
                                i++)
                              Text(
                                '${i + 1}. ${post.imagineArtPlan.steps[i].capability.productName} — '
                                '${post.imagineArtPlan.steps[i].reasonPt}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            if (post.imagineArtPlan.blockersPt.isNotEmpty)
                              Text(
                                'Bloqueios:\n${post.imagineArtPlan.blockersPt.map((e) => '• $e').join('\n')}',
                                style: const TextStyle(
                                  color: AppColors.exception,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                ),
                              ),
                          ],
                          if ((post.publishNote ?? '').trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Publicação: ${post.publishNote}',
                                style: const TextStyle(height: 1.35),
                              ),
                            ),
                          if (post.statusPublishQueued &&
                              post.status == PostStatus.aprovado)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                'Na fila do worker — publicação em até ~5 min '
                                '(ou use “Rodar publicação agora”).',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          if (post.errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                post.errorMessage!,
                                style: const TextStyle(color: AppColors.exception),
                              ),
                            ),
                          if (post.rejectReason != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text('Reprovado: ${post.rejectReason}'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (post.status == PostStatus.aprovado ||
                      post.isPublishFailure) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (post.status == PostStatus.aprovado)
                          OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _runPublishTick(),
                            icon: const Icon(Icons.cloud_upload_outlined),
                            label: const Text('Rodar publicação agora'),
                          ),
                        if (post.isPublishFailure)
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _retryPublish(post.id),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Tentar publicar de novo'),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (post.status == PostStatus.gerando) ...[
                    Card(
                      child: ListTile(
                        leading: const CircularProgressIndicator(),
                        title: Text(
                          post.imagePrompt.trim().isEmpty
                              ? 'IA montando legenda e prompt…'
                              : '${post.artEngine.label} gerando a arte final…',
                        ),
                      ),
                    ),
                    if (post.imagePrompt.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const TipBanner(
                        text:
                            'Aguarde a arte. Nesta build ainda é placeholder local — '
                            'quando ImagineArt estiver ligado, este passo consome crédito.',
                      ),
                    ],
                  ],
                  if (reviewingPrompt) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFF9800)),
                      ),
                      child: Text(
                        waitingStill
                            ? 'Still ainda não anexado.\n\n'
                                'Use “Anexar still na aplicação” e escolha o arquivo gerado.'
                            : 'Nenhum still ainda.\n\n'
                                'Revise o prompt. Aprovar texto libera o still '
                                'fora do app (Cursor) — sem crédito ImagineArt.',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE65100),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (post.status == PostStatus.gerandoStill) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    const Text('Gerando still…'),
                    const SizedBox(height: 16),
                  ],
                  if (post.isStubMedia) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFF9800)),
                      ),
                      child: const Text(
                        'Isto NÃO é a arte final de marketing.\n\n'
                        'É só um retângulo temporário de teste (placeholder), '
                        'para validar a fila gerar → revisar → aprovar.\n\n'
                        'A geração real com ImagineArt (imagem de verdade) '
                        'ainda não está ligada nesta build.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE65100),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if ((post.mediaUrl ?? '').trim().isNotEmpty &&
                      !showValidateMotion) ...[
                    const SizedBox(height: 12),
                    _FinalMediaPreviewCard(
                      mediaUrl: post.mediaUrl!,
                      format: post.format,
                      isStub: post.isStubMedia,
                      isVideo: _shouldPreviewAsVideo(post),
                      sameAsStill: (post.stillUrl ?? '').trim() ==
                          (post.mediaUrl ?? '').trim(),
                      isMotionPiece: post.isMotionPiece,
                      localBytes: (post.stillUrl ?? '').trim() ==
                              (post.mediaUrl ?? '').trim()
                          ? _localStillBytes
                          : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (!captionIsPlaceholder) ...[
                    TextField(
                      controller: _caption,
                      maxLines: 8,
                      decoration: InputDecoration(
                        labelText: 'Legenda',
                        helperText: post.status == PostStatus.revisaoStill
                            ? (post.captionSuggested.trim().isNotEmpty
                                ? 'Edite à mão, gere outra legenda, ou reprove para nova proposta.'
                                : null)
                            : (post.captionSuggested.isEmpty
                                ? null
                                : 'Sugestão IA — edite à mão, gere outra ou reprove.'),
                      ),
                      enabled: captionEditable,
                    ),
                    if (captionEditable) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if ((post.stillUrl ?? '').trim().isNotEmpty &&
                              (post.status == PostStatus.revisaoStill ||
                                  post.status == PostStatus.pendente ||
                                  post.status == PostStatus.erroGeracao))
                            FilledButton.tonalIcon(
                              onPressed: _busy
                                  ? null
                                  : () => _regenerateCaption(post),
                              icon: const Icon(Icons.autorenew, size: 18),
                              label: const Text('Gerar outra legenda'),
                            ),
                          if (post.captionSuggested.isNotEmpty)
                            OutlinedButton(
                              onPressed: () => setState(
                                () => _caption.text = post.captionSuggested,
                              ),
                              child: const Text('Restaurar sugestão IA'),
                            ),
                          OutlinedButton(
                            onPressed: () => setState(() => _caption.clear()),
                            child: const Text('Limpar e escrever à mão'),
                          ),
                        ],
                      ),
                    ],
                  ],
                  if (reviewingPrompt || post.imagePrompt.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Roteiro didático',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Leia isto para validar a cena. Não é o prompt técnico.',
                      style: TextStyle(fontSize: 12, height: 1.35),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.muted.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: SelectableText(
                        const DidacticScriptBuilder().build(
                          brand: post.brand,
                          format: post.format,
                          brief: post.creativeBrief,
                          stillEngine: post.stillEngine ?? '',
                        ),
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _imagePrompt,
                      maxLines: 8,
                      decoration: const InputDecoration(
                        labelText: 'Prompt técnico (todos os motores · EN)',
                        alignLabelWithHint: true,
                        helperText:
                            'Contrato único EN para ImagineArt, Cursor e outros motores. '
                                'Citações na arte/narração ficam em PT-BR. '
                                'Edite só se souber o que está mudando.',
                      ),
                      enabled: reviewingPrompt ||
                          waitingCursor ||
                          post.status == PostStatus.erroGeracao,
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.exception),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (post.canConfirmStill) ...[
                    FilledButton.icon(
                      onPressed: _busy || _imagePrompt.text.trim().length < 80
                          ? null
                          : () => _confirmStill(post),
                      icon: const Icon(Icons.image_outlined),
                      label: const Text(
                        'Aprovar texto → liberar still (fora do app)',
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canAttachCursorStill) ...[
                    Card(
                      color: const Color(0xFFE8F5E9),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Still fora do app (Cursor)',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '1) Preparar pasta do kit.\n'
                              '2) Copiar caminho e colar na barra do Explorer.\n'
                              '3) Copiar pedido do still e colar na IA.\n'
                              '4) Na IA, anexar TODOS os arquivos da pasta.\n'
                              '5) Gerar o still e anexar aqui. Sem crédito ImagineArt.',
                              style: TextStyle(fontSize: 13, height: 1.35),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Pasta do kit (pegue tudo daqui):',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            SelectableText(
                              post.stillKitFolderWindows,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.45,
                                fontFamily: 'Consolas',
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.tonalIcon(
                              onPressed: _busy
                                  ? null
                                  : () => _prepareStillKitFolder(post),
                              icon: const Icon(Icons.create_new_folder_outlined),
                              label: const Text('Preparar pasta do kit'),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.tonalIcon(
                              onPressed: _busy
                                  ? null
                                  : () => _copyStillKitFolderPath(post),
                              icon: const Icon(Icons.folder_open),
                              label: const Text('Copiar caminho da pasta'),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.tonalIcon(
                              onPressed: _busy
                                  ? null
                                  : () => _copyCursorStillHandoff(post),
                              icon: const Icon(Icons.copy),
                              label: const Text('Copiar pedido do still'),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _attachStillFromApp(post),
                              icon: const Icon(Icons.upload_file),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2E7D32),
                              ),
                              label: const Text('Anexar still na aplicação'),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      setState(() {
                                        _busy = true;
                                        _error = null;
                                      });
                                      try {
                                        await context
                                            .read<GenerationService>()
                                            .reopenPromptReview(post);
                                        _boundEditorsKey = null;
                                      } catch (e) {
                                        setState(() => _error = e.toString());
                                      } finally {
                                        if (mounted) {
                                          setState(() => _busy = false);
                                        }
                                      }
                                    },
                              child: const Text('Voltar a ajustar a proposta'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canApproveStillAsFinal) ...[
                    Card(
                      color: const Color(0xFFE8F5E9),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Peça STILL — still pronto',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              post.fromWeeklyGrid
                                  ? 'Post da grade: peça definida na proposta. '
                                      'Revise a legenda, aprove still+legenda '
                                      '(sem publicar ainda) e depois use Aprovar…'
                                  : 'Regra: STILL → anexar gera a legenda → você '
                                      'aprova still+legenda → só depois Aprovar… '
                                      'para agendar/publicar.',
                              style: const TextStyle(fontSize: 13, height: 1.35),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _approveStillAsFinal(post),
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text(
                                'Aprovar still e legenda (sem publicar)',
                              ),
                            ),
                            // Trocar still fica só no Passo 3 (DidacticHelp).
                            // Replace still lives only in Step 3 (DidacticHelp).
                            // Grade automática: formato já decidido (Feed/Reels).
                            // Automatic grid: format already decided (Feed/Reels).
                            if (post.allowsStillToMotionConvert) ...[
                              const SizedBox(height: 12),
                              Text(
                                'Opcional — converter para motion',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              SegmentedButton<VideoDurationPreset>(
                                showSelectedIcon: false,
                                segments: [
                                  for (final d in VideoDurationPreset.values)
                                    ButtonSegment(
                                      value: d,
                                      label: Text(d.id),
                                    ),
                                ],
                                selected: {_videoDuration},
                                onSelectionChanged: (s) {
                                  if (s.isEmpty) return;
                                  setState(() => _videoDuration = s.first);
                                },
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _animateStillSimple(post),
                                icon: const Icon(Icons.animation),
                                label: Text(
                                  'Converter para motion · ${_videoDuration.id}',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canConfirmArt) ...[
                    Builder(
                      builder: (context) {
                        final engine = _engineOverride;
                        final plan = post.imagineArtPlan;
                        final promptOk = _imagePrompt.text.trim().length >= 80;
                        final engineChosen = engine != null;
                        final engineOk = engineChosen && engine.available;
                        final imagineOk = engine != ArtEngine.imagineArt ||
                            plan.canSpendCredits;
                        final ready = engineOk && promptOk && imagineOk;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Card(
                              color: AppColors.muted.withValues(alpha: 0.5),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      'Peça MOTION — validar vídeo',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Regra: config = MOTION → o still é só '
                                      'intermediário. Gere a cena, valide o '
                                      'vídeo e só então agenda/publica.',
                                      style:
                                          TextStyle(fontSize: 13, height: 1.35),
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Duração do vídeo',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    SegmentedButton<VideoDurationPreset>(
                                      showSelectedIcon: false,
                                      segments: [
                                        for (final d
                                            in VideoDurationPreset.values)
                                          ButtonSegment(
                                            value: d,
                                            label: Text(d.id),
                                          ),
                                      ],
                                      selected: {_videoDuration},
                                      onSelectionChanged: (s) {
                                        if (s.isEmpty) return;
                                        setState(
                                          () => _videoDuration = s.first,
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'Estilo de motion',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    SegmentedButton<MotionStyle>(
                                      showSelectedIcon: false,
                                      segments: [
                                        for (final m in MotionStyle.values)
                                          ButtonSegment(
                                            value: m,
                                            label: Text(
                                              m == MotionStyle.simpleFromStill
                                                  ? 'Simples'
                                                  : 'Completo',
                                            ),
                                          ),
                                      ],
                                      selected: {_motionStyle},
                                      onSelectionChanged: (s) {
                                        if (s.isEmpty) return;
                                        setState(() => _motionStyle = s.first);
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                    SegmentedButton<ArtEngine>(
                                      emptySelectionAllowed: true,
                                      showSelectedIcon: false,
                                      segments: [
                                        for (final e in ArtEngine.values)
                                          ButtonSegment(
                                            value: e,
                                            enabled: e.available,
                                            label: Text(e.label),
                                            icon: Icon(
                                              e == ArtEngine.imagineArt
                                                  ? Icons.brush_outlined
                                                  : Icons.terminal,
                                            ),
                                          ),
                                      ],
                                      selected: {
                                        if (engine != null) engine,
                                      },
                                      onSelectionChanged: (s) => setState(
                                        () => _engineOverride =
                                            s.isEmpty ? null : s.first,
                                      ),
                                    ),
                                    if (engine != null) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        engine.helpPt,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: ready
                                    ? const Color(0xFFE8F5E9)
                                    : const Color(0xFFFFEBEE),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: ready
                                      ? AppColors.success
                                      : AppColors.exception,
                                ),
                              ),
                              child: Text(
                                ready
                                    ? (engine == ArtEngine.imagineArt
                                        ? 'Still OK. Confirmar → ImagineArt gera a cena final (crédito).'
                                        : 'Still OK. Confirmar → Cursor gera a cena final neste chat.')
                                    : [
                                        if (!engineChosen)
                                          '• Escolha o motor da cena final.',
                                        if (engine == ArtEngine.imagineArt &&
                                            plan.blockersPt.isNotEmpty)
                                          'Bloqueios:\n${plan.blockersPt.map((e) => '• $e').join('\n')}',
                                        if (engine == ArtEngine.imagineArt &&
                                            !plan.canSpendCredits &&
                                            plan.blockersPt.isEmpty)
                                          '• Confiança baixa demais para gastar crédito ImagineArt.',
                                        if (engineChosen && !promptOk)
                                          '• Prompt curto demais.',
                                      ].where((e) => e.isNotEmpty).join('\n'),
                                style: TextStyle(
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: ready
                                      ? const Color(0xFF1B5E20)
                                      : AppColors.exception,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _busy || !ready
                                  ? null
                                  : () => _confirmArt(post),
                              icon: Icon(
                                engine == ArtEngine.cursor
                                    ? Icons.terminal
                                    : Icons.brush_outlined,
                              ),
                              label: Text(
                                engine == null
                                    ? 'Escolha o motor da cena final'
                                    : engine == ArtEngine.imagineArt
                                        ? (post.status ==
                                                PostStatus.erroGeracao
                                            ? 'Tentar cena final ImagineArt de novo'
                                            : 'Gerar cena final com ImagineArt')
                                        : (post.status ==
                                                PostStatus.erroGeracao
                                            ? 'Tentar cena final Cursor de novo'
                                            : 'Confirmar → Cursor gera a cena final'),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      },
                    ),
                  ],
                  if (post.status == PostStatus.aguardandoArteCursor) ...[
                    if (post.fellBackFromImagineArtNoCredit) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFF57C00),
                            width: 2,
                          ),
                        ),
                        child: Text(
                          (post.engineFallbackNotePt ??
                                  imagineArtNoCreditFallbackPt)
                              .trim(),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                            color: Color(0xFFE65100),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Card(
                      color: const Color(0xFFE8F5E9),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              post.fellBackFromImagineArtNoCredit
                                  ? 'Fallback: gerar no Cursor'
                                  : 'Próximo passo: neste chat do Cursor',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '1) Copiar pedido (texto).\n'
                              '2) Copiar caminhos dos arquivos e anexar um a um '
                              'no Gemini (ou outra IA).\n'
                              '3) Gerar/entregar a arte. Sem crédito ImagineArt.',
                              style: TextStyle(fontSize: 13, height: 1.35),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed:
                                  _busy ? null : () => _copyCursorHandoff(post),
                              icon: const Icon(Icons.copy),
                              label: const Text('Copiar pedido para o Cursor'),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.tonalIcon(
                              onPressed:
                                  _busy ? null : () => _copyHandoffObjects(post),
                              icon: const Icon(Icons.folder_open),
                              label: const Text(
                                'Copiar caminhos (Posts Redes Sociais)',
                              ),
                            ),
                            const SizedBox(height: 10),
                            SelectableText(
                              post.handoffKitPathsOnly,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 1.45,
                                fontFamily: 'Consolas',
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: _busy
                                  ? null
                                  : () async {
                                      setState(() {
                                        _busy = true;
                                        _error = null;
                                      });
                                      try {
                                        await context
                                            .read<GenerationService>()
                                            .reopenPromptReview(post);
                                        _boundEditorsKey = null;
                                        setState(
                                          () =>
                                              _engineOverride = ArtEngine.cursor,
                                        );
                                      } catch (e) {
                                        setState(() => _error = e.toString());
                                      } finally {
                                        if (mounted) {
                                          setState(() => _busy = false);
                                        }
                                      }
                                    },
                              child: const Text('Voltar a ajustar a proposta'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canApprove) ...[
                    if (post.isMotionPiece) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE3F2FD),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFF1565C0),
                            width: 2,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'VALIDAR MOTION (obrigatório)',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Color(0xFF0D47A1),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Assista o vídeo abaixo (retorno ImagineArt/Cursor). '
                              'Só depois escolha: publicar agora, agendar ou '
                              'só baixar para outros canais.',
                              style: TextStyle(fontSize: 13, height: 1.4),
                            ),
                            if ((post.mediaUrl ?? '').trim().isNotEmpty) ...[
                              const SizedBox(height: 12),
                              AspectRatio(
                                aspectRatio: post.format == PostFormat.feed
                                    ? 1.0
                                    : 9 / 16,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: _shouldPreviewAsVideo(post)
                                        ? Colors.black
                                        : const Color(0xFFF5F5F5),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _shouldPreviewAsVideo(post)
                                          ? const Color(0xFF1565C0)
                                          : const Color(0xFFF57C00),
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: _shouldPreviewAsVideo(post)
                                        ? WebVideoPlayer(
                                            url: post.mediaUrl!,
                                          )
                                        : Image.network(
                                            // Prefere still (já exibido no fluxo) se a
                                            // “arte final” ainda for imagem.
                                            // Prefer still (already in flow) if “final”
                                            // art is still an image.
                                            ((post.stillUrl ?? '')
                                                        .trim()
                                                        .isNotEmpty
                                                    ? post.stillUrl!
                                                    : post.mediaUrl!),
                                            fit: BoxFit.contain,
                                            webHtmlElementStrategy:
                                                WebHtmlElementStrategy.prefer,
                                            errorBuilder: (_, __, ___) =>
                                                const Center(
                                              child: Padding(
                                                padding: EdgeInsets.all(12),
                                                child: Text(
                                                  'Motion ainda não é vídeo. '
                                                  'Regenere a cena final '
                                                  '(Image-to-Video) ou anexe MP4.',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    color: Color(0xFFE65100),
                                                    height: 1.35,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                              if (!_shouldPreviewAsVideo(post)) ...[
                                const SizedBox(height: 8),
                                const Text(
                                  'Ainda é imagem/still — o motion (MP4) não '
                                  'foi gerado. Use “Gerar cena final” de novo '
                                  'ou anexe um vídeo.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFE65100),
                                  ),
                                ),
                              ],
                            ] else
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Text(
                                  'Sem mediaUrl — a ImagineArt ainda não '
                                  'devolveu o motion.',
                                  style: TextStyle(
                                    color: AppColors.exception,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _approve(post),
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(
                        post.isMotionPiece
                            ? 'Motion ok → publicar / agendar / baixar'
                            : 'Aprovar…',
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (post.canRejectAndRemount) ...[
                    Text(
                      'Reprovar → nova proposta',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Descarta still/arte e remonta a proposta. '
                      'Se só a legenda estiver ruim, prefira editar ou '
                      '“Gerar outra legenda”.',
                      style: TextStyle(fontSize: 12, height: 1.35),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in RejectReasonCategory.values)
                          ChoiceChip(
                            label: Text(c.labelPt),
                            selected: _rejectCategory == c,
                            onSelected: _busy
                                ? null
                                : (v) => setState(
                                      () => _rejectCategory = v ? c : null,
                                    ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _reject,
                      decoration: const InputDecoration(
                        labelText: 'Detalhe (opcional)',
                        helperText:
                            'Vai para a próxima IA de texto — quanto mais claro, melhor.',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _busy ? null : () => _doReject(post),
                      child: const Text('Reprovar e nova proposta'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canImprove) ...[
                    TextField(
                      controller: _improve,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Pedido de melhoria à IA',
                        alignLabelWithHint: true,
                        helperText:
                            'Remonta proposta (novo prompt + ângulo). '
                            'Still/arte atuais são descartados.',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _doImprove(post),
                      icon: const Icon(Icons.tune),
                      label: const Text('Solicitar melhoria (nova proposta)'),
                    ),
                  ] else if (post.improvementCount >= SocialPost.maxImprovements)
                    Text(
                      'Teto de ${SocialPost.maxImprovements} melhorias atingido. '
                      'Edite a legenda à mão, gere outra, ou faça nova solicitação.',
                    ),
                  if (post.status == PostStatus.erroGeracao) ...[
                    const SizedBox(height: 12),
                    if (post.canApproveStillAsFinal)
                      const TipBanner(
                        text:
                            'Erro anterior: peça estática — aprove o still '
                            'como arte final (botão verde acima).',
                      )
                    else if (post.canConfirmArt)
                      const TipBanner(
                        text:
                            'Erro na cena final: escolha o motor acima '
                            '(ImagineArt ou Cursor) e confirme de novo.',
                      )
                    else
                      const SizedBox(height: 4),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () {
                              _boundEditorsKey = null;
                              context
                                  .read<GenerationService>()
                                  .retryGeneration(post);
                            },
                      child: const Text('Remontar prompt / legenda'),
                    ),
                  ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Motion: só player de vídeo com URL de vídeo real.
/// Motion: video player only with a real video URL.
bool _shouldPreviewAsVideo(SocialPost post) {
  final media = (post.mediaUrl ?? '').trim();
  if (media.isEmpty) return false;
  return SocialPost.looksLikeVideoUrl(media);
}

/// Arte final após agendar/aprovar — img HTML (sem “Prévia indisponível” por CORS).
/// Final art after schedule/approve — HTML img (no CORS “Preview unavailable”).
class _FinalMediaPreviewCard extends StatelessWidget {
  const _FinalMediaPreviewCard({
    required this.mediaUrl,
    required this.format,
    required this.isStub,
    required this.isVideo,
    required this.sameAsStill,
    this.isMotionPiece = false,
    this.localBytes,
  });

  final String mediaUrl;
  final PostFormat format;
  final bool isStub;
  final bool isVideo;
  final bool sameAsStill;
  final bool isMotionPiece;
  final Uint8List? localBytes;

  @override
  Widget build(BuildContext context) {
    final ratio = format == PostFormat.feed ? 1.0 : 9 / 16;
    final title = sameAsStill
        ? 'Arte final (estático — still aprovado)'
        : isVideo
            ? 'Motion gerado — assista para validar'
            : isMotionPiece
                ? 'Arte final (esperado vídeo)'
                : 'Arte final';
    final subtitle = sameAsStill
        ? 'Esta é a peça que será publicada/agendada (mesmo arquivo do still).'
        : isVideo
            ? 'Player abaixo = retorno da API. Valide antes de publicar, '
                'agendar ou baixar.'
            : 'Peça final distinta do still intermediário.';

    final Widget body = _buildFinalBody();

    return Card(
      color: isVideo ? const Color(0xFFE3F2FD) : const Color(0xFFE8F5E9),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: isVideo ? const Color(0xFF0D47A1) : null,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 13, height: 1.35),
            ),
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: isVideo ? Colors.black : Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isVideo
                      ? const Color(0xFF1565C0)
                      : const Color(0xFFA5D6A7),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AspectRatio(
                  aspectRatio: ratio,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: isVideo
                            ? Colors.black
                            : const Color(0xFFF5F5F5),
                        child: body,
                      ),
                      if (isStub)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: double.infinity,
                            color: Colors.black54,
                            padding: const EdgeInsets.all(10),
                            child: const Text(
                              'PLACEHOLDER DE TESTE — não publicar como arte final',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (isVideo) ...[
              const SizedBox(height: 8),
              SelectableText(
                mediaUrl,
                style: const TextStyle(fontSize: 10, height: 1.3),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFinalBody() {
    if (isVideo) {
      return WebVideoPlayer(url: mediaUrl);
    }
    if (localBytes != null && localBytes!.isNotEmpty) {
      return Image.memory(localBytes!, fit: BoxFit.contain);
    }
    if (mediaUrl.startsWith('data:')) {
      try {
        final comma = mediaUrl.indexOf(',');
        final bytes =
            Uint8List.fromList(base64Decode(mediaUrl.substring(comma + 1)));
        return Image.memory(bytes, fit: BoxFit.contain);
      } catch (e) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Não foi possível ler a arte (data-URL).\n$e',
            textAlign: TextAlign.center,
          ),
        );
      }
    }
    return Image.network(
      mediaUrl,
      fit: BoxFit.contain,
      webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(child: CircularProgressIndicator());
      },
      errorBuilder: (_, error, __) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Não foi possível carregar a arte final.\n$error',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

/// Prévia do still: bytes locais ou URL via img HTML (sem fetch/CORS).
/// Still preview: local bytes or URL via HTML img (no fetch/CORS).
class _StillPreviewCard extends StatefulWidget {
  const _StillPreviewCard({
    required this.stillUrl,
    required this.format,
    this.stillEngine,
    this.localBytes,
    this.onBytesLoaded,
  });

  final String stillUrl;
  final PostFormat format;
  final String? stillEngine;
  final Uint8List? localBytes;
  final void Function(String url, Uint8List bytes)? onBytesLoaded;

  @override
  State<_StillPreviewCard> createState() => _StillPreviewCardState();
}

class _StillPreviewCardState extends State<_StillPreviewCard> {
  Uint8List? _dataUrlBytes;
  String? _dataUrlError;
  String? _decodedForUrl;

  @override
  void initState() {
    super.initState();
    _decodeDataUrlIfNeeded();
  }

  @override
  void didUpdateWidget(covariant _StillPreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stillUrl != widget.stillUrl ||
        oldWidget.localBytes != widget.localBytes) {
      _decodeDataUrlIfNeeded();
    }
  }

  void _decodeDataUrlIfNeeded() {
    final local = widget.localBytes;
    if (local != null && local.isNotEmpty) {
      _dataUrlBytes = null;
      _dataUrlError = null;
      _decodedForUrl = null;
      return;
    }
    final url = widget.stillUrl.trim();
    if (!url.startsWith('data:')) {
      _dataUrlBytes = null;
      _dataUrlError = null;
      _decodedForUrl = null;
      return;
    }
    if (_decodedForUrl == url && _dataUrlBytes != null) return;
    try {
      final comma = url.indexOf(',');
      if (comma < 0) throw ArgumentError('data-URL inválida');
      final bytes =
          Uint8List.fromList(base64Decode(url.substring(comma + 1)));
      _dataUrlBytes = bytes;
      _dataUrlError = null;
      _decodedForUrl = url;
      widget.onBytesLoaded?.call(url, bytes);
    } catch (e) {
      _dataUrlBytes = null;
      _dataUrlError = 'Não foi possível ler o still (data-URL).\n$e';
      _decodedForUrl = url;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ratio = widget.format == PostFormat.feed ? 1.0 : 9 / 16;
    final local = widget.localBytes;
    final url = widget.stillUrl.trim();
    final Widget preview;
    if (local != null && local.isNotEmpty) {
      preview = Image.memory(local, fit: BoxFit.contain);
    } else if (_dataUrlBytes != null) {
      preview = Image.memory(_dataUrlBytes!, fit: BoxFit.contain);
    } else if (_dataUrlError != null) {
      preview = Padding(
        padding: const EdgeInsets.all(16),
        child: Text(_dataUrlError!, textAlign: TextAlign.center),
      );
    } else if (url.startsWith('http://') || url.startsWith('https://')) {
      // img HTML no web: exibe sem fetch/CORS (Firebase Storage).
      // HTML img on web: display without fetch/CORS (Firebase Storage).
      preview = Image.network(
        url,
        fit: BoxFit.contain,
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(child: CircularProgressIndicator());
        },
        errorBuilder: (_, error, __) => Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Não foi possível carregar o still.\n$error',
            textAlign: TextAlign.center,
          ),
        ),
      );
    } else {
      preview = const Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'Não foi possível carregar o still.',
          textAlign: TextAlign.center,
        ),
      );
    }

    return Card(
      color: const Color(0xFFE8F5E9),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Still anexado${widget.stillEngine != null ? ' (${widget.stillEngine})' : ''}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Confira a imagem abaixo antes de aprovar.',
              style: TextStyle(fontSize: 13, height: 1.35),
            ),
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFA5D6A7)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: AspectRatio(
                  aspectRatio: ratio,
                  child: ColoredBox(
                    color: const Color(0xFFF5F5F5),
                    child: preview,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
