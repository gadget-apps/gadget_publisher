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
import '../../generation/domain/caption_quality.dart';
import '../../generation/domain/imagineart_credit.dart';
import '../../generation/domain/motion_error_message.dart';
import '../../generation/domain/reject_reason_category.dart';
import '../../generation/domain/still_kit_zip.dart';
import '../data/social_posts_repository.dart';
import '../domain/art_engine.dart';
import '../domain/creative_brief.dart';
import '../domain/post_flow_step.dart';
import '../domain/social_post.dart';
import 'widgets/approve_dialog.dart';
import 'widgets/didactic_help.dart';
import 'widgets/flow_outcome_dialog.dart';
import 'widgets/post_step_bar.dart';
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
  MotionStyle _motionStyle = MotionStyle.simpleFromStill;
  String? _motionOptionsBoundKey;
  /// Bytes do still recém-anexado (preview imediato sem CORS).
  /// Bytes of the just-attached still (instant preview without CORS).
  Uint8List? _localStillBytes;
  /// Evita disparar I2V automático mais de uma vez por post nesta tela.
  /// Prevents firing auto I2V more than once per post on this screen.
  String? _autoMotionStartedForPostId;
  String? _autoVeoStartedForPostId;
  String? _autoCaptionTriedForPostId;
  bool _captionBusy = false;

  @override
  void initState() {
    super.initState();
    _caption = TextEditingController();
    _imagePrompt = TextEditingController();
    _improve = TextEditingController();
    _reject = TextEditingController();
  }

  /// Fluxo motion: still externo → legenda → anexar MP4 externo → publicar.
  /// Motion flow: external still → caption → attach external MP4 → publish.

  /// Se há still e a legenda ainda é placeholder, gera agora (still + prompt).
  /// If still exists and caption is still placeholder, generate now (still + prompt).
  void _maybeGenerateCaptionFromStill(SocialPost post) {
    // Não espera o motion — legenda usa o still já anexado.
    // Do not wait for motion — caption uses the already-attached still.
    if (_captionBusy) return;
    if (_autoCaptionTriedForPostId == post.id) return;
    final still = (post.stillUrl ?? post.motionKeyframeUrl).trim();
    if (still.isEmpty) return;
    final may = post.status == PostStatus.revisaoStill ||
        post.status == PostStatus.erroGeracao ||
        post.status == PostStatus.gerando ||
        post.status == PostStatus.aguardandoArteCursor ||
        post.status == PostStatus.pendente;
    if (!may) return;
    if (!isCaptionPlaceholder(post.caption)) return;
    _autoCaptionTriedForPostId = post.id;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Auto silencioso — não joga erro na tela (evita piscar).
      // Silent auto — do not throw error on screen (avoids blink).
      setState(() => _captionBusy = true);
      try {
        final cap = await context
            .read<GenerationService>()
            .regenerateCaptionFromStill(
              post: post,
              stillBytesHint: _localStillBytes,
            );
        if (!mounted) return;
        _boundEditorsKey = null;
        setState(() => _caption.text = cap);
      } catch (_) {
        // Manual “Gerar legenda” ainda funciona; auto não fica em loop.
        // Manual “Gerar legenda” still works; auto does not loop.
      } finally {
        if (mounted) setState(() => _captionBusy = false);
      }
    });
  }

  /// Retoma Veo só se já estava gerando de verdade — nunca em erro (pisca a tela).
  /// Resumes Veo only if truly generating — never on error (screen blinks).
  void _maybeAutoResumeVeo(SocialPost post) {
    if (_busy) return;
    if (_autoVeoStartedForPostId == post.id) return;
    if (!post.isMotionPiece || post.motionKeyframeUrl.isEmpty) return;
    // erroGeracao: operador usa o botão — auto aqui = loop de busy/setState.
    // erroGeracao: operator uses the button — auto here = busy/setState loop.
    if (post.status == PostStatus.erroGeracao) return;
    final media = (post.mediaUrl ?? '').trim();
    if (media.isNotEmpty && SocialPost.looksLikeVideoUrl(media)) return;
    final provider = (post.generationProvider ?? '').toLowerCase();
    final pendingAuto = post.status == PostStatus.gerando &&
        (provider.contains('vertex_veo') ||
            provider.contains('veo') ||
            provider.contains('motion_auto') ||
            provider.contains('ffmpeg'));
    if (!pendingAuto) return;
    _autoVeoStartedForPostId = post.id;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      setState(() {
        _busy = true;
        _error = null;
      });
      try {
        await context.read<GenerationService>().maybeAutoResumeVeoMotion(post);
      } on ArtEngineFallbackException catch (e) {
        if (!mounted) return;
        setState(() => _engineOverride = e.toEngine);
      } catch (e) {
        if (!mounted) return;
        // Mantém o id — 1 tentativa por abertura do post (sem piscar).
        // Keep the id — 1 attempt per post open (no blink).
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

  /// Gera o MP4 a partir do still — cadeia ImagineArt→Veo sem modal de falha.
  /// Generates MP4 from the still — ImagineArt→Veo chain without failure modal.
  Future<void> _generateMotionFromStill(
    SocialPost post, {
    bool silentStart = true,
    bool statusRetried = false,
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
            'Keep composition, typography and logo locked identical through the LAST frame. '
            'Never fade, rewrite, morph or erase on-image text. No reframe. '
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
      // Sem modal: o vídeo aparece na área quando a cadeia terminar.
      // No modal: video appears in the area when the chain finishes.
    } on ArtEngineFallbackException catch (e) {
      // Cadeia esgotada → Cursor; sem popup — operador anexa se precisar.
      // Chain exhausted → Cursor; no popup — operator attaches if needed.
      if (!mounted) return;
      setState(() => _engineOverride = e.toEngine);
    } catch (e) {
      if (!mounted) return;
      final blob = '$e';
      // Status antigo: relê e passa o bastão de novo (1×).
      // Stale status: re-read and pass the baton again (once).
      final staleStatus = !statusRetried &&
          (blob.contains('aguardando_still') ||
              blob.contains('revisar o still'));
      if (staleStatus) {
        final fresh =
            await context.read<SocialPostsRepository>().getById(post.id);
        if (!mounted) return;
        if (fresh != null &&
            (fresh.status == PostStatus.revisaoStill ||
                fresh.needsMotionFromStill)) {
          await _generateMotionFromStill(
            fresh,
            silentStart: true,
            statusRetried: true,
          );
          return;
        }
      }
      // Marca erro no post — evita loop infinito de auto-retry em revisaoStill.
      // Mark post as error — avoids infinite auto-retry loop on revisaoStill.
      try {
        final human = motionErrorMessagePt(e);
        await context.read<SocialPostsRepository>().updateFields(post.id, {
          'status': PostStatus.erroGeracao.id,
          'errorMessage': human.startsWith('Motion')
              ? human
              : 'Motion automático falhou: $human',
          if ('$e'.toLowerCase().contains('person/face') ||
              '$e'.toLowerCase().contains('17301594') ||
              '$e'.toLowerCase().contains('safety'))
            'motionErrorCode': 'veo_safety_person_face',
        });
        if (mounted) setState(() => _error = human);
      } catch (_) {}
      // Mantém o id: não re-dispara auto até o operador pedir “de novo”.
      // Keep the id: do not re-fire auto until the operator asks “again”.
      _autoMotionStartedForPostId = post.id;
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
      // Já estamos no post — a UI sobe sozinha para Arte (sem modal “Continuar”).
      // Already on this post — UI advances to Art by itself (no “Continue” modal).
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
            'Neste post o still é só referência. Anexe o MP4 gerado na IA '
            'externa e publique — sem etapa de validar motion no Publisher.',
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
    final fileName = '${post.displayCode}_${post.format.id}.$ext';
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

  /// Bullets do wizard: volta/avança só em etapas já liberadas.
  /// Wizard bullets: go back/forward only on unlocked stages.
  Future<void> _onWizardStepTap(SocialPost post, PostFlowStep target) async {
    final reached = PostFlowStep.fromPost(post);
    if (target.number > reached.number) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conclua a etapa atual antes de avançar.'),
        ),
      );
      return;
    }
    if (target == reached) return;

    if (target == PostFlowStep.pedido) {
      context.push(
        '/solicitar?brand=${post.brand.id}&format=${post.format.id}',
      );
      return;
    }

    final generation = context.read<GenerationService>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await generation.goToWizardStep(post: post, target: target);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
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

  Future<void> _copyCursorStillHandoff(SocialPost post) async {
    await Clipboard.setData(ClipboardData(text: post.cursorArtHandoffPt));
    if (!mounted) return;
    final kind = post.isMotionPiece ? 'motion' : 'still';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Pedido do $kind copiado — cole na IA externa e anexe o arquivo.',
        ),
      ),
    );
  }

  /// Só baixa o ZIP do kit (vai pra Downloads do browser).
  /// Only downloads the kit ZIP (goes to the browser Downloads folder).
  Future<void> _downloadStillKitToDownloads(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final zipBytes = await buildStillKitZipBytes(post: post);
      downloadBytesInBrowser(
        bytes: zipBytes,
        fileName: stillKitZipFileName(post),
        mimeType: 'application/zip',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Não deu para baixar o kit.\n$e');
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
      // Relê o post: attach já mudou status para revisaoStill (+ stillUrl).
      // Re-read post: attach already moved status to revisaoStill (+ stillUrl).
      final fresh =
          await context.read<SocialPostsRepository>().getById(post.id);
      if (!mounted) return;
      // Still anexado + legenda gerada no service — operador valida a legenda.
      // Still attached + caption generated in service — operator validates caption.
      final current = fresh ?? post;
      if (mounted && current.caption.trim().isNotEmpty) {
        setState(() => _caption.text = current.caption);
      }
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

  /// Anexa MP4/WebM/MOV já gerado fora — espelho do Anexar still.
  /// Attaches an externally generated MP4/WebM/MOV — mirrors Attach still.
  Future<void> _attachMotionFromApp(SocialPost post) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['mp4', 'webm', 'mov'],
      webOptions: const FilePickerWebOptions(
        cancelUploadOnWindowBlur: false,
      ),
    );
    if (files.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum vídeo selecionado.')),
      );
      return;
    }
    final file = files.first;
    late final Uint8List raw;
    try {
      raw = await file.readAsBytes();
    } catch (e) {
      setState(() => _error = 'Não foi possível ler o vídeo: $e');
      return;
    }
    if (raw.isEmpty) {
      setState(() => _error = 'Arquivo do vídeo vazio.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      // Impede auto-motion após o upload manual.
      // Blocks auto-motion after the manual upload.
      _autoMotionStartedForPostId = post.id;
      _autoVeoStartedForPostId = post.id;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Anexando vídeo (${file.name})…')),
      );
    }
    try {
      await context.read<GenerationService>().attachMotionBytes(
            post: post,
            bytes: raw,
            fileName: file.name,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vídeo anexado — pronto para publicar.')),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Falha ao anexar vídeo: $e');
        final action = await showFlowOutcomeDialog(
          context,
          success: false,
          title: 'Falha ao anexar vídeo',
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

  /// Salva a legenda; motion vem da IA externa (anexar MP4) — igual still.
  /// Saves caption; motion comes from external AI (attach MP4) — same as still.
  Future<void> _approveCaptionAndGenerateMotion(SocialPost post) async {
    var cap = _caption.text.trim();
    final placeholder = isCaptionPlaceholder(cap);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (placeholder) {
        try {
          cap = await context
              .read<GenerationService>()
              .regenerateCaptionFromStill(
                post: post,
                stillBytesHint: _localStillBytes,
              );
          if (mounted) setState(() => _caption.text = cap);
        } catch (_) {
          cap = _caption.text.trim();
        }
      }
      if (!isCaptionPlaceholder(cap)) {
        final edited = cap != post.captionSuggested.trim();
        await context.read<SocialPostsRepository>().saveCaption(
              post.id,
              cap,
              edited: edited,
            );
      }
      if (!mounted) return;
      // Não dispara I2V interno — operador anexa o vídeo já validado fora.
      // Do not fire internal I2V — operator attaches the already-validated video.
      _autoMotionStartedForPostId = post.id;
      _autoVeoStartedForPostId = post.id;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Legenda salva. Anexe o MP4 gerado na IA externa para publicar.',
          ),
        ),
      );
      if (post.canAttachMotion) {
        await _attachMotionFromApp(post);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _regenerateCaption(SocialPost post) async {
    // Trava auto-retry neste post (falha não reabre o loop).
    // Lock auto-retry on this post (failure does not reopen the loop).
    _autoCaptionTriedForPostId = post.id;
    setState(() {
      _captionBusy = true;
      _error = null;
    });
    try {
      final cap = await context
          .read<GenerationService>()
          .regenerateCaptionFromStill(
            post: post,
            stillBytesHint: _localStillBytes,
          );
      _boundEditorsKey = null;
      if (!mounted) return;
      setState(() => _caption.text = cap);
    } catch (e) {
      // A CF pode ter gravado legenda boa e o cliente antigo rejeitar à toa.
      // Recupera do Firestore para não deixar erro vermelho com texto válido.
      // CF may have saved a good caption while an old client falsely rejected.
      // Recover from Firestore so a valid text is not left under a red error.
      if (!mounted) return;
      try {
        final refreshed =
            await context.read<SocialPostsRepository>().getById(post.id);
        final recovered = (refreshed?.caption ?? '').trim();
        final low = recovered.toLowerCase();
        // Aceita recuperação sem o filtro antigo “execução” (falso positivo B2B).
        // Accept recovery without the old “execução” filter (B2B false positive).
        final looksLikeDump = low.contains('afirmar a gadget') ||
            low.contains('tom b2b') ||
            low.contains('sem hype vazio');
        // Não “recupera” a mesma legenda anterior (parece que regenerar não muda).
        // Do not “recover” the same previous caption (looks like regen does nothing).
        final prevCap = post.caption.trim().toLowerCase();
        final sameAsPrev = recovered.toLowerCase() == prevCap ||
            (prevCap.length >= 40 &&
                recovered.toLowerCase().startsWith(
                      prevCap.substring(
                        0,
                        prevCap.length > 80 ? 80 : prevCap.length,
                      ),
                    ));
        if (recovered.length >= 80 &&
            !isCaptionPlaceholder(recovered) &&
            !looksLikeDump &&
            !sameAsPrev) {
          _boundEditorsKey = null;
          setState(() {
            _caption.text = recovered;
            _error = null;
          });
          return;
        }
      } catch (_) {}
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _captionBusy = false);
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
        final post = snap.data;
        final postTitle = post == null
            ? 'Detalhe do post'
            : '${post.displayCode} · ${post.brand.label}';
        return Scaffold(
          appBar: AppBar(
            title: Text(
              postTitle,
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
              _maybeGenerateCaptionFromStill(post);
              // Só retoma Veo se o motion já foi pedido (gerando / preso).
              // Only resume Veo if motion was already requested (generating / stuck).
              _maybeAutoResumeVeo(post);

              final flowStep = PostFlowStep.fromPost(post);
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
                  post.status == PostStatus.rascunho ||
                  post.status == PostStatus.erroGeracao ||
                  post.status == PostStatus.gerando;
              // Um só player quando a prévia do motion já está no bloco de publicar.
              // Single player when motion preview is already in the publish block.
              final showValidateMotion =
                  post.canApprove && post.isMotionPiece;
              final isPlaceholderText = isCaptionPlaceholder(_caption.text);
              // Na aprovação/revisão a legenda SEMPRE aparece (mesmo placeholder).
              // On approve/review the caption ALWAYS shows (even if placeholder).
              final mustShowCaption = post.canApprove ||
                  post.canApproveStillAsFinal ||
                  reviewingStill ||
                  post.needsMotionFromStill ||
                  post.canConfirmArt ||
                  post.status == PostStatus.erroGeracao ||
                  post.status == PostStatus.gerando ||
                  waitingCursor;
              final showCaptionField = mustShowCaption ||
                  (!reviewingPrompt && !waitingStill && !isPlaceholderText);

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      PostStepBar(
                        current: flowStep,
                        onStepTap: (step) => _onWizardStepTap(post, step),
                      ),
                      const SizedBox(height: 16),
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
                          if (post.canAttachMotion && !_busy) ...[
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: () => _attachMotionFromApp(post),
                              icon: const Icon(Icons.upload_file),
                              label: const Text(
                                'Anexar vídeo (IA externa)',
                              ),
                            ),
                          ],
                          if (!_busy &&
                              post.status != PostStatus.gerando) ...[
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () => _generateMotionFromStill(post),
                              icon: const Icon(Icons.animation),
                              label: const Text(
                                'Gerar na IA do Publisher (opcional)',
                              ),
                            ),
                          ],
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
                  // Still na revisão de legenda (estático ou motion ainda sem MP4).
                  // Still during caption review (static or motion still without MP4).
                  if ((post.stillUrl ?? '').trim().isNotEmpty &&
                      !showValidateMotion &&
                      (post.status == PostStatus.revisaoStill ||
                          post.status == PostStatus.erroGeracao ||
                          (!post.isMotionPiece &&
                              ((post.mediaUrl ?? '').trim().isEmpty ||
                                  (post.mediaUrl ?? '').trim() !=
                                      (post.stillUrl ?? '').trim())))) ...[
                    const SizedBox(height: 12),
                    _StillPreviewCard(
                      stillUrl: post.stillUrl!,
                      format: post.format,
                      localBytes: _localStillBytes,
                      onBytesLoaded: (url, bytes) {
                        _localStillBytes = bytes;
                      },
                    ),
                  ],
                  if (post.canReplaceAttachedStill) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed:
                            _busy ? null : () => _attachStillFromApp(post),
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Trocar still'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            // Erro de publish já está na barra vermelha acima — não repete no título.
                            // Publish error already sits in the red bar above — do not repeat in title.
                            (post.status == PostStatus.erro ||
                                    post.isPublishFailure)
                                ? '${post.brand.label} · ${post.format.label}'
                                : '${post.brand.label} · ${post.format.label} · ${post.status.labelPt}',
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
                          // Nota/erro de publish só na barra vermelha do topo (sem duplicar aqui).
                          // Publish note/error only in the top red bar (no duplicate here).
                          if ((post.publishNote ?? '').trim().isNotEmpty &&
                              post.status != PostStatus.erro &&
                              !post.isPublishFailure)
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
                  if (post.status == PostStatus.gerandoStill) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    const Text('Gerando still…'),
                    const SizedBox(height: 16),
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
                  if (reviewingPrompt || post.imagePrompt.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    // Fora da etapa Texto o prompt fica recolhido — a legenda
                    // não some atrás do bloco EN.
                    // Outside Text step the prompt is collapsed — caption
                    // does not hide behind the EN block.
                    if (reviewingPrompt)
                      TextField(
                        controller: _imagePrompt,
                        maxLines: 8,
                        decoration: const InputDecoration(
                          labelText: 'Prompt técnico (EN)',
                          alignLabelWithHint: true,
                          helperText:
                              'Na etapa Arte o pedido completo fica acima, pronto para copiar.',
                        ),
                        enableInteractiveSelection: true,
                      )
                    else
                      ExpansionTile(
                        initiallyExpanded: false,
                        tilePadding: EdgeInsets.zero,
                        title: const Text(
                          'Prompt técnico (EN) — opcional',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        children: [
                          TextField(
                            controller: _imagePrompt,
                            maxLines: 8,
                            decoration: const InputDecoration(
                              labelText: 'Prompt técnico (EN)',
                              alignLabelWithHint: true,
                            ),
                            readOnly: !(waitingCursor ||
                                post.status == PostStatus.erroGeracao),
                            enableInteractiveSelection: true,
                          ),
                        ],
                      ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.exception),
                    ),
                  ],
                  // Arte: legenda em destaque. Publicar: só aprovar postagem.
                  // Art: caption front-and-center. Publish: only approve the post.
                  if (showCaptionField && !post.canApprove) ...[
                    const SizedBox(height: 16),
                    Card(
                      color: const Color(0xFFFFF8E1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(
                          color: Color(0xFFF9A825),
                          width: 2,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              '2) LEGENDA (contexto do still)',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Color(0xFFF57F17),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _captionBusy
                                  ? 'Gerando legenda a partir do still + prompt…'
                                  : 'Still + prompt da arte. Nesta tela você '
                                      'fecha a legenda; depois só aprova a postagem.',
                              style: const TextStyle(fontSize: 13, height: 1.35),
                            ),
                            if (_captionBusy) ...[
                              const SizedBox(height: 12),
                              const Center(
                                child: SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            TextField(
                              controller: _caption,
                              maxLines: 8,
                              decoration: InputDecoration(
                                labelText: 'Legenda do post',
                                filled: true,
                                fillColor: Colors.white,
                                helperText: isPlaceholderText && !_captionBusy
                                    ? 'Ainda sem legenda — Gerar legenda usa o still.'
                                    : null,
                              ),
                              enabled: !_captionBusy &&
                                  (captionEditable ||
                                      post.canApproveStillAsFinal),
                            ),
                            if (!_captionBusy &&
                                (captionEditable ||
                                    post.canApproveStillAsFinal)) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if ((post.stillUrl ?? '')
                                          .trim()
                                          .isNotEmpty ||
                                      post.motionKeyframeUrl.isNotEmpty)
                                    FilledButton.tonalIcon(
                                      onPressed: () =>
                                          _regenerateCaption(post),
                                      icon: const Icon(
                                        Icons.autorenew,
                                        size: 18,
                                      ),
                                      label: Text(
                                        isPlaceholderText
                                            ? 'Gerar legenda do still'
                                            : 'Gerar outra legenda',
                                      ),
                                    ),
                                  if (post.captionSuggested.isNotEmpty)
                                    OutlinedButton(
                                      onPressed: () => setState(
                                        () => _caption.text =
                                            post.captionSuggested,
                                      ),
                                      child: const Text(
                                        'Restaurar sugestão IA',
                                      ),
                                    ),
                                  OutlinedButton(
                                    onPressed: () => setState(
                                      () => _caption.clear(),
                                    ),
                                    child: const Text(
                                      'Limpar e escrever à mão',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (post.isMotionPiece &&
                                post.canConfirmArt &&
                                !_captionBusy) ...[
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () =>
                                        _approveCaptionAndGenerateMotion(post),
                                icon: const Icon(Icons.check_circle_outline),
                                label: Text(
                                  motionCaptionCtaLabelPt(
                                    captionPlaceholder: isPlaceholderText,
                                    isRetry:
                                        post.status == PostStatus.erroGeracao,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canApprove) ...[
                    const SizedBox(height: 8),
                    ExpansionTile(
                      initiallyExpanded: false,
                      tilePadding: EdgeInsets.zero,
                      title: const Text(
                        'Legenda (já definida na arte)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      children: [
                        TextField(
                          controller: _caption,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            labelText: 'Legenda',
                            helperText: 'Opcional ajustar antes de aprovar.',
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (post.canConfirmStill) ...[
                    FilledButton.icon(
                      onPressed: _busy || _imagePrompt.text.trim().length < 80
                          ? null
                          : () => _confirmStill(post),
                      icon: const Icon(Icons.check),
                      label: const Text('Aprovar texto'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canAttachCursorStill ||
                      (post.isMotionPiece && post.canAttachMotion)) ...[
                    Card(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(
                          color: AppColors.primary,
                          width: 2,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              post.isMotionPiece
                                  ? 'Etapa Arte — pedido do motion'
                                  : 'Etapa Arte — pedido do still',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              post.isMotionPiece
                                  ? '1) Copie o pedido, gere o MP4 na IA externa '
                                      '(valide lá) e anexe aqui. Sem still. '
                                      '2) Publique / agende / baixe.'
                                  : '1) Copie o pedido, gere o still na IA externa '
                                      '(valide lá) e anexe. '
                                      '2) Legenda → 3) publicar.',
                              style: const TextStyle(fontSize: 13, height: 1.35),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              constraints: const BoxConstraints(maxHeight: 220),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.pageBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: SingleChildScrollView(
                                child: SelectableText(
                                  post.cursorArtHandoffPt,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    fontFamily: 'Consolas',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _copyCursorStillHandoff(post),
                              icon: const Icon(Icons.copy_all),
                              label: const Text('Copiar pedido completo'),
                            ),
                            if (post.isStaticPiece) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _downloadStillKitToDownloads(post),
                                icon: const Icon(Icons.download_outlined),
                                label: const Text(
                                  'Baixar kit (Downloads)',
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => post.isMotionPiece
                                      ? _attachMotionFromApp(post)
                                      : _attachStillFromApp(post),
                              icon: const Icon(Icons.upload_file),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.success,
                              ),
                              label: Text(
                                post.isMotionPiece
                                    ? 'Anexar motion (MP4)'
                                    : 'Anexar still',
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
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
                              child: const Text('Voltar ao texto'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canApproveStillAsFinal) ...[
                    // Sem card verde de instrução — só ações.
                    // No green instruction card — actions only.
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _approveStillAsFinal(post),
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text(
                                '3) Aprovar still e legenda (sem publicar)',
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
                    const SizedBox(height: 16),
                  ],
                  // Card azul só enquanto gera ou falhou — o start é na legenda.
                  // Blue card only while generating or failed — start is on caption.
                  if (post.canConfirmArt &&
                      post.isMotionPiece &&
                      (post.status == PostStatus.erroGeracao ||
                          post.status == PostStatus.gerando ||
                          post.status == PostStatus.aguardandoArteCursor ||
                          _busy)) ...[
                    Builder(
                      builder: (context) {
                        final failed =
                            post.status == PostStatus.erroGeracao && !_busy;
                        final running = _busy ||
                            post.status == PostStatus.gerando ||
                            post.status == PostStatus.aguardandoArteCursor;
                        return Card(
                          color: const Color(0xFFE3F2FD),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  failed
                                      ? 'Falha ao gerar o vídeo'
                                      : '3) Gerando vídeo…',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  failed
                                      ? 'Ajuste a legenda acima e aprove de novo. Anexar vídeo é opcional.'
                                      : 'Legenda já aprovada — gerando motion a partir do still.',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                  ),
                                ),
                                if (running) ...[
                                  const SizedBox(height: 14),
                                  const Center(
                                    child: SizedBox(
                                      width: 28,
                                      height: 28,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 3,
                                      ),
                                    ),
                                  ),
                                ],
                                if (post.canAttachMotion) ...[
                                  const SizedBox(height: 8),
                                  FilledButton.icon(
                                    onPressed: () =>
                                        _attachMotionFromApp(post),
                                    icon: const Icon(Icons.upload_file),
                                    label: const Text(
                                      'Anexar vídeo (IA externa)',
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.status == PostStatus.aguardandoArteCursor ||
                      post.status == PostStatus.gerando) ...[
                    Card(
                      color: const Color(0xFFE3F2FD),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Gerando vídeo…',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              (post.engineFallbackNotePt ??
                                      'Motion automático em andamento a partir do still.')
                                  .trim(),
                              style: const TextStyle(fontSize: 13, height: 1.35),
                            ),
                            if (post.status ==
                                PostStatus.aguardandoArteCursor) ...[
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _generateMotionFromStill(post),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Retomar geração do vídeo'),
                              ),
                            ],
                            if (post.canAttachMotion) ...[
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                onPressed: () => _attachMotionFromApp(post),
                                icon: const Icon(Icons.upload_file),
                                label: const Text('Anexar vídeo (IA externa)'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Anexar vídeo também fora dos cards (ex.: needsMotionFromStill).
                  // Attach video also outside the cards (e.g. needsMotionFromStill).
                  if (post.canAttachMotion &&
                      !(post.canConfirmArt && post.isMotionPiece) &&
                      post.status != PostStatus.aguardandoArteCursor &&
                      post.status != PostStatus.gerando) ...[
                    FilledButton.icon(
                      onPressed: () => _attachMotionFromApp(post),
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Anexar vídeo (IA externa)'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (post.canReplaceAttachedMotion) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: () => _attachMotionFromApp(post),
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Trocar vídeo'),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (post.canApprove) ...[
                    if (post.isMotionPiece) ...[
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Vídeo pronto — publicar',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Color(0xFF1B5E20),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Sem validação obrigatória. Publique agora, '
                              'agende ou baixe para outros canais.',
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
                                          ? AppColors.primary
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
                                                  'Ainda não é vídeo. '
                                                  'Gere de novo ou anexe MP4.',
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
                                  'Ainda é imagem/still — falta o MP4. '
                                  'Gere o motion ou anexe um vídeo.',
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
                                  'Sem mediaUrl — o motion ainda não chegou.',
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
                      icon: const Icon(Icons.publish_outlined),
                      label: Text(
                        post.isMotionPiece
                            ? 'Publicar / agendar / baixar'
                            : '4) Aprovar postagem (publicar / agendar / baixar)',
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
                  if ((post.status == PostStatus.erroGeracao ||
                          (post.errorMessage ?? '')
                              .toLowerCase()
                              .contains('rotacionar')) &&
                      !post.canConfirmArt &&
                      !post.canApproveStillAsFinal) ...[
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
                                _boundEditorsKey = null;
                                await context
                                    .read<GenerationService>()
                                    .retryGeneration(post);
                              } catch (e) {
                                if (mounted) {
                                  setState(() => _error = e.toString());
                                }
                              } finally {
                                if (mounted) {
                                  setState(() => _busy = false);
                                }
                              }
                            },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Gerar texto de novo'),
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
    // Só mídia — sem card verde / textos “confira / still anexado / arte final”.
    // Media only — no green card / “check / still attached / final art” copy.
    final Widget body = _buildFinalBody();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: AspectRatio(
            aspectRatio: ratio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: isVideo ? Colors.black : const Color(0xFFF5F5F5),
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
        if (isVideo) ...[
          const SizedBox(height: 8),
          SelectableText(
            mediaUrl,
            style: const TextStyle(fontSize: 10, height: 1.3),
          ),
        ],
      ],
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
    this.localBytes,
    this.onBytesLoaded,
  });

  final String stillUrl;
  final PostFormat format;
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

    // Só a prévia do still — sem banner “Still anexado / Confira…”.
    // Still preview only — no “Still attached / Check below…” banner.
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: AspectRatio(
        aspectRatio: ratio,
        child: ColoredBox(
          color: const Color(0xFFF5F5F5),
          child: preview,
        ),
      ),
    );
  }
}
