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
import '../../generation/data/drive_kit_service.dart';
import '../../generation/data/generation_service.dart';
import '../../generation/data/media_upload_service.dart';
import '../../generation/domain/caption_quality.dart';
import '../../generation/domain/creative_director.dart';
import '../../generation/domain/still_kit_zip.dart';
import '../data/social_posts_repository.dart';
import '../domain/art_engine.dart';
import '../domain/calendar_focus.dart';
import '../domain/post_flow_step.dart';
import '../domain/social_post.dart';
import 'widgets/approve_dialog.dart';
import 'widgets/flow_outcome_dialog.dart';
import 'widgets/motion_theme_picker_dialog.dart';
import 'widgets/post_step_bar.dart';
import 'widgets/repost_platforms_dialog.dart';
import 'widgets/reprocess_channels_dialog.dart';
import 'widgets/web_video_player.dart';

/// Detalhe: revisar prompt → gerar arte → aprovar/reprovar / melhoria.
/// Detail: review prompt → generate art → approve/reject / improvement.
class PostDetailPage extends StatefulWidget {
  const PostDetailPage({
    super.key,
    required this.postId,
    this.uploadJustSucceeded = false,
    this.returnDay,
  });

  final String postId;

  /// Veio do fluxo “Upload pronto” com sucesso.
  /// Came from the successful “ready upload” flow.
  final bool uploadJustSucceeded;

  /// Dia `yyyy-MM-dd` da semana do panorama ao abrir o post (voltar nela).
  /// Panorama week day `yyyy-MM-dd` when the post was opened (return there).
  final String? returnDay;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  late final TextEditingController _caption;
  late final TextEditingController _captionGuide;
  late final TextEditingController _imagePrompt;
  late final TextEditingController _improve;
  late final TextEditingController _reject;
  String? _boundEditorsKey;
  String? _error;
  bool _busy = false;

  /// Pedido ao vivo na IA: resumido (8 linhas) ou completo.
  /// Live AI request: summarized (8 lines) or full.
  bool _promptExpanded = false;
  ArtEngine? _engineOverride;
  /// Bytes do still recém-anexado (preview imediato sem CORS).
  /// Bytes of the just-attached still (instant preview without CORS).
  Uint8List? _localStillBytes;
  String? _autoCaptionTriedForPostId;
  bool _captionBusy = false;

  @override
  void initState() {
    super.initState();
    _caption = TextEditingController();
    _captionGuide = TextEditingController();
    _imagePrompt = TextEditingController();
    _improve = TextEditingController();
    _reject = TextEditingController();
  }

  /// STILL: prompt → still externo → anexa → publica (ou still existente).
  /// STILL: prompt → external still → attach → publish (or existing still).
  /// MOTION: prompt → MP4 externo → anexa → publica (ou motion existente).
  /// MOTION: prompt → external MP4 → attach → publish (or existing motion).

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

  @override
  void dispose() {
    _caption.dispose();
    _captionGuide.dispose();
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

  /// Volta à semana do panorama (empilhada) ou reabre `/?day=` se não houver stack.
  /// Returns to the panorama week (stacked) or reopens `/?day=` when there is no stack.
  void _goBackToPanoramaWeek() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    // Fluxo desta sessão (criou o post para uma semana): volta para ela.
    // Flow of this session (created the post for a week): back to that week.
    final flowDay = CalendarFocus.takeFlowDay();
    if (flowDay != null) {
      context.go('/?day=$flowDay');
      return;
    }
    // Sem stack e sem fluxo (F5 no post): volta para a semana de hoje.
    // No stack and no flow (F5 on the post): back to today's week.
    context.go('/');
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
    if (!isNow && action == FlowOutcomeAction.goAgenda) {
      final dayKey =
          '${scheduledAt.year.toString().padLeft(4, '0')}-'
          '${scheduledAt.month.toString().padLeft(2, '0')}-'
          '${scheduledAt.day.toString().padLeft(2, '0')}';
      // Post finalizado: permanece na semana desse horário (só aqui).
      // Post finished: stays on that time's week (only here).
      CalendarFocus.request();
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

  /// Baixa a arte aprovada com feedback (sem mudar o status do post).
  /// Downloads the approved art with feedback (does not change post status).
  Future<void> _downloadApprovedArtWithFeedback(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _downloadFinalArt(post);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Download iniciado.')),
      );
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
        context.go('/');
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

  /// Grava o kit direto na pasta do post no Drive da marca. Se o Drive falhar,
  /// baixa o ZIP no navegador como reserva e avisa.
  /// Saves the kit straight into the post folder on the brand's Drive. If Drive
  /// fails, downloads the ZIP in the browser as a fallback and says so.
  Future<void> _saveKitToDrive(SocialPost post) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await DriveKitService().saveKit(post);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Kit salvo no Drive: ${SocialPost.postFolderWindowsFor(post.brand, post.displayCode)} '
            '(${result.uploaded.length} arquivos).',
          ),
        ),
      );
    } catch (e) {
      try {
        final zipBytes = await buildArtKitZipBytes(post: post);
        downloadBytesInBrowser(
          bytes: zipBytes,
          fileName: stillKitZipFileName(post),
          mimeType: 'application/zip',
        );
        if (mounted) {
          setState(
            () => _error = 'Não gravou no Drive; baixei o ZIP em Downloads '
                'como reserva.\n$e',
          );
        }
      } catch (e2) {
        if (mounted) {
          setState(() => _error = 'Não deu para salvar o kit.\n$e\n$e2');
        }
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

  /// Grava a escolha de publicar este MP4 sem trilha.
  /// Records the choice to publish this MP4 without a theme.
  Future<void> _keepMotionSilent(SocialPost post) async {
    final ok = await _applyMotionAudioDecision(
      post,
      const MotionAudioDecision.silent(),
    );
    if (!ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sem trilha. O vídeo segue como está.'),
      ),
    );
  }

  /// Mix a trilha no MP4 que já está no post, sem subir outro arquivo.
  /// Muxes the theme onto the MP4 already on the post, without uploading another file.
  Future<void> _muxThemeOntoAttachedVideo(SocialPost post) async {
    final themeChoice = await showMotionThemePickerDialog(
      context,
      brand: post.brand,
      forAttachedVideo: true,
    );
    if (!mounted || themeChoice == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Mixando ${themeChoice.labelPt} no vídeo…'),
        ),
      );
    }
    try {
      String? themeUrl;
      if (themeChoice.isCustom) {
        themeUrl = await context.read<MediaUploadService>().uploadBytes(
              bytes: themeChoice.customBytes!,
              fileName: themeChoice.customFileName ?? 'tema.wav',
              contentType: 'audio/wav',
            );
      }
      await context.read<GenerationService>().muxThemeOntoAttachedMotion(
            post: post,
            themeKey: themeChoice.themeKey,
            themeUrl: themeUrl,
            themeLabelPt: themeChoice.labelPt,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Trilha mixada com ${themeChoice.labelPt}. '
            'O vídeo deste post agora tem o fundo musical.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Falha ao mixar a trilha: $e');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Anexa MP4/WebM/MOV já gerado fora — tema (lista/WAV) antes do mux.
  /// Attaches externally generated MP4/WebM/MOV — theme (list/WAV) before mux.
  Future<void> _attachMotionFromApp(SocialPost post) async {
    final themeChoice =
        await showMotionThemePickerDialog(context, brand: post.brand);
    if (!mounted || themeChoice == null) return;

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
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Anexando vídeo (${file.name}) + tema (${themeChoice.labelPt})…',
          ),
        ),
      );
    }
    try {
      String? themeUrl;
      if (themeChoice.isCustom) {
        themeUrl = await context.read<MediaUploadService>().uploadBytes(
              bytes: themeChoice.customBytes!,
              fileName: themeChoice.customFileName ?? 'tema.wav',
              contentType: 'audio/wav',
            );
      }
      await context.read<GenerationService>().attachMotionBytes(
            post: post,
            bytes: raw,
            fileName: file.name,
            themeKey: themeChoice.themeKey,
            themeUrl: themeUrl,
            themeLabelPt: themeChoice.labelPt,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Vídeo anexado com ${themeChoice.labelPt} — pronto para publicar.',
          ),
        ),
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

  /// Aplica a trilha escolhida, ou grava a escolha de seguir sem trilha.
  /// Applies the chosen theme, or records the choice to continue without one.
  Future<bool> _applyMotionAudioDecision(
    SocialPost post,
    MotionAudioDecision decision,
  ) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (decision.keepSilent) {
        await context.read<GenerationService>().keepAttachedMotionSilent(post);
        return true;
      }
      final themeChoice = decision.theme!;
      String? themeUrl;
      if (themeChoice.isCustom) {
        themeUrl = await context.read<MediaUploadService>().uploadBytes(
              bytes: themeChoice.customBytes!,
              fileName: themeChoice.customFileName ?? 'tema.wav',
              contentType: 'audio/wav',
            );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Mixando ${themeChoice.labelPt} no vídeo…')),
        );
      }
      await context.read<GenerationService>().muxThemeOntoAttachedMotion(
            post: post,
            themeKey: themeChoice.themeKey,
            themeUrl: themeUrl,
            themeLabelPt: themeChoice.labelPt,
          );
      return true;
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Falha ao preparar a trilha: $e');
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Antes de postar: trilha da lista/WAV, ou continuar sem trilha.
  /// Before posting: list/WAV theme, or continue without a theme.
  Future<SocialPost?> _ensureMotionAudioBeforePost(SocialPost post) async {
    // Still não pergunta tema: só motion com MP4.
    // Still does not ask for a theme: only motion with an MP4.
    if (post.isStaticPiece || !post.isMotionPiece) return post;
    if (!post.canMuxAttachedMotion) return post;
    if (post.themeAlreadyMuxed) return post;
    if (!SocialPost.looksLikeVideoUrl((post.mediaUrl ?? '').trim())) {
      return post;
    }
    final decision = await showMotionAudioBeforePostDialog(
      context,
      brand: post.brand,
    );
    if (!mounted || decision == null) return null;
    final ok = await _applyMotionAudioDecision(post, decision);
    if (!ok || !mounted) return null;
    return context.read<SocialPostsRepository>().getById(post.id);
  }

  Future<void> _approve(SocialPost post) async {
    if (!post.canApprove) return;
    if (isCaptionPlaceholder(_caption.text)) {
      setState(() {
        _error =
            'Valide a legenda antes de programar — gere ou escreva uma legenda real.';
      });
      return;
    }
    // Motion sem trilha mixada: a escolha aparece sempre antes de postar.
    // Motion without a muxed theme: the choice always appears before posting.
    final ready = await _ensureMotionAudioBeforePost(post);
    if (ready == null || !mounted) return;
    post = ready;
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
      // Não gera vídeo no app — operador anexa o MP4 já validado fora.
      // Does not generate video in-app — operator attaches the already-validated MP4.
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

  /// Gera legenda com orientação do operador (substitui “Gerar outra”).
  /// Generates caption with operator guidance (replaces “Generate another”).
  Future<void> _generateGuidedCaption(SocialPost post) async {
    final guide = _captionGuide.text.trim();
    if (guide.length < 8) {
      setState(() {
        _error =
            'Preencha a Legenda guiada (ex.: avise a ação antes de realizar).';
      });
      return;
    }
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
            captionGuidance: guide,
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

  /// Reprocessa só os canais escolhidos (os demais não são reenviados).
  /// Reprocesses only the chosen channels (the others are not resent).
  Future<void> _reprocessChannels(SocialPost post) async {
    final chosen = await showReprocessChannelsDialog(
      context,
      infos: post.channelPublishInfos,
    );
    if (chosen == null || chosen.isEmpty || !mounted) return;
    await _retryPublish(post.id, channels: chosen);
  }

  Future<void> _retryPublish(String postId, {List<String>? channels}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final summary = await context
          .read<GenerationService>()
          .retryPublish(postId, channels: channels);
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

  Widget _brandHeader(
    PostBrand brand, {
    required bool motion,
    String? contentKind,
  }) {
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
          const SizedBox(height: 10),
          // Tipo da peça conforme a origem do post (Feed/Stories = still; Reels/brief motion = motion).
          // Piece type per the post origin (Feed/Stories = still; Reels/motion brief = motion).
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final label in [
                motion ? 'MOTION · vídeo MP4' : 'STILL · imagem',
                // Angel's Care: deixa claro se é dica ou função do app.
                // Angel's Care: makes clear whether it is a tip or an app feature.
                if (contentKind != null) contentKind,
              ])
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                      color: AppColors.text,
                    ),
                  ),
                ),
            ],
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
              onPressed: _goBackToPanoramaWeek,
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
              // Prévia always-on: still e/ou MP4 conforme existir (sem sumir no Publicar).
              // Always-on preview: still and/or MP4 when present (no hide on Publish).
              final previewStillUrl = (post.stillUrl ?? '').trim().isNotEmpty
                  ? (post.stillUrl ?? '').trim()
                  : (post.motionKeyframeUrl.trim().isNotEmpty
                      ? post.motionKeyframeUrl.trim()
                      : '');
              final previewMediaUrl = (post.mediaUrl ?? '').trim();
              final previewHasVideo = previewMediaUrl.isNotEmpty &&
                  SocialPost.looksLikeVideoUrl(previewMediaUrl);
              final previewHasStill = previewStillUrl.isNotEmpty ||
                  (post.isStaticPiece &&
                      previewMediaUrl.isNotEmpty &&
                      !SocialPost.looksLikeVideoUrl(previewMediaUrl));
              final previewStillSrc = previewStillUrl.isNotEmpty
                  ? previewStillUrl
                  : previewMediaUrl;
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
                      _brandHeader(
                        post.brand,
                        motion: post.isMotionPiece,
                        contentKind: CreativeDirector.contextLabelPt(
                          post.brand,
                          post.creativeBrief.hookOnArt,
                        ),
                      ),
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
                                '3 · Escolher tema + subir MP4 mudo',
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
                  // Aprovado / na fila / publicado: baixar a arte final (MP4 ou still).
                  // Approved / queued / published: download the final art (MP4 or still).
                  if ((post.status == PostStatus.aprovado ||
                          post.status == PostStatus.pendente ||
                          post.status == PostStatus.publicado) &&
                      (post.mediaUrl ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.success, width: 2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.download,
                                color: AppColors.success,
                                size: 28,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  post.isMotionPiece
                                      ? 'Vídeo aprovado'
                                      : 'Still aprovado',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Baixe o arquivo final direto daqui — '
                            'não precisa guardar nas suas pastas.',
                            style: TextStyle(height: 1.4, fontSize: 14),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _downloadApprovedArtWithFeedback(post),
                            icon: const Icon(Icons.download),
                            label: Text(
                              post.isMotionPiece
                                  ? 'Baixar vídeo (MP4)'
                                  : 'Baixar still',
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
                          // Situação por canal: o que saiu e o que falhou.
                          // Per-channel status: what went out and what failed.
                          const SizedBox(height: 10),
                          for (final info in post.channelPublishInfos)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                switch (info.state) {
                                  ChannelPublishState.published =>
                                    '✔ ${info.channel.label}: publicado',
                                  ChannelPublishState.failed =>
                                    '✖ ${info.channel.label}: falhou',
                                  ChannelPublishState.uncertain =>
                                    '? ${info.channel.label}: envio sem confirmação',
                                  ChannelPublishState.unknown =>
                                    '• ${info.channel.label}: sem registro',
                                },
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: info.state ==
                                          ChannelPublishState.published
                                      ? AppColors.primary
                                      : info.state ==
                                              ChannelPublishState.failed
                                          ? AppColors.exception
                                          : AppColors.text,
                                ),
                              ),
                            ),
                          // Botão dentro da caixa de falha; reprocessa só os canais escolhidos.
                          // Button inside the failure box; reprocesses only the chosen channels.
                          if ((post.mediaUrl ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 14),
                            // Todos os canais já no ar: o worker fecha o post sozinho (sem ação humana).
                            // All channels already live: the worker closes the post alone (no human action).
                            if (post.channelPublishInfos.isNotEmpty &&
                                post.channelPublishInfos.every((i) =>
                                    i.state == ChannelPublishState.published))
                              const Text(
                                'Todos os canais já estão no ar. O sistema '
                                'conclui este post sozinho em até ~5 min.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  height: 1.35,
                                ),
                              )
                            else
                              FilledButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _reprocessChannels(post),
                                icon: const Icon(Icons.refresh),
                                label: const Text(
                                  'Reprocessar canais com falha',
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  // Still: sempre que houver URL (Publicar incluso — não some).
                  // Still: whenever a URL exists (Publish included — does not vanish).
                  if (previewHasStill) ...[
                    const SizedBox(height: 12),
                    _StillPreviewCard(
                      stillUrl: previewStillSrc,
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
                          const SizedBox(height: 8),
                          Text(
                            'Brief: ${post.creativeBrief.summaryPt}',
                            style: const TextStyle(height: 1.35),
                          ),
                          if (post.creativeBrief.hookOnArt.trim().isNotEmpty)
                            Text(
                              'Gancho: ${post.creativeBrief.hookOnArt}',
                              style: const TextStyle(height: 1.35),
                            ),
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
                          if ((post.repostedFromId ?? '').isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Repostagem de ${post.repostedFromId}',
                              ),
                            ),
                          if (post.canRepost) ...[
                            const Divider(height: 24),
                            const Text(
                              'Repostar por plataforma',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Reutilize este conteúdo em uma ou mais plataformas.',
                              style: TextStyle(fontSize: 13, height: 1.35),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              key: const ValueKey('post-detail-repost'),
                              onPressed: _busy
                                  ? null
                                  : () => showRepostPlatformsDialog(
                                        context,
                                        post,
                                      ),
                              icon: const Icon(Icons.replay),
                              label: const Text('Escolher plataformas'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (post.status == PostStatus.aprovado) ...[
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
                  // Motion: prévia do MP4 quando a mídia final é vídeo.
                  // Motion: MP4 preview when final media is video.
                  if (previewHasVideo) ...[
                    const SizedBox(height: 12),
                    _FinalMediaPreviewCard(
                      mediaUrl: previewMediaUrl,
                      format: post.format,
                      isStub: post.isStubMedia,
                      isVideo: true,
                      sameAsStill: false,
                      isMotionPiece: post.isMotionPiece,
                      localBytes: null,
                    ),
                    const SizedBox(height: 12),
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
                              'Legenda (opcional ajustar)',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Color(0xFFF57F17),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _captionBusy
                                  ? 'Gerando legenda…'
                                  : 'Ajuste se quiser. Depois anexe a arte '
                                      'já validada e programe.',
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
                                    ? 'Ainda sem legenda — use Legenda guiada abaixo.'
                                    : null,
                              ),
                              enabled: !_captionBusy &&
                                  (captionEditable ||
                                      post.canApproveStillAsFinal),
                            ),
                            if (!_captionBusy &&
                                (captionEditable ||
                                    post.canApproveStillAsFinal)) ...[
                              const SizedBox(height: 10),
                              TextField(
                                controller: _captionGuide,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText: 'Legenda guiada',
                                  hintText:
                                      'Ex.: avise a ação antes de realizar — tip do still',
                                  helperText:
                                      'Direciona o assunto da legenda (obrigatório para gerar).',
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                              ),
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
                                          _generateGuidedCaption(post),
                                      icon: const Icon(
                                        Icons.auto_fix_high,
                                        size: 18,
                                      ),
                                      label: const Text('Gerar legenda guiada'),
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
                              'Validar legenda',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Color(0xFFF57F17),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isCaptionPlaceholder(_caption.text)
                                  ? 'Ainda sem legenda real. Use Legenda guiada '
                                      'ou escreva antes de programar.'
                                  : 'Confira o texto. Se o assunto estiver errado, '
                                      'oriente em Legenda guiada e gere de novo.',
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
                              decoration: const InputDecoration(
                                labelText: 'Legenda do post',
                                filled: true,
                                fillColor: Colors.white,
                              ),
                              enabled: !_captionBusy,
                            ),
                            if (!_captionBusy) ...[
                              const SizedBox(height: 10),
                              TextField(
                                controller: _captionGuide,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText: 'Legenda guiada',
                                  hintText:
                                      'Ex.: avise a ação antes de realizar — tip do still',
                                  helperText:
                                      'Direciona o assunto da legenda (obrigatório para gerar).',
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                              ),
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
                                          _generateGuidedCaption(post),
                                      icon: const Icon(
                                        Icons.auto_fix_high,
                                        size: 18,
                                      ),
                                      label: const Text('Gerar legenda guiada'),
                                    ),
                                  if (post.captionSuggested.isNotEmpty &&
                                      !isCaptionPlaceholder(
                                        post.captionSuggested,
                                      ))
                                    OutlinedButton(
                                      onPressed: () => setState(
                                        () => _caption.text =
                                            post.captionSuggested,
                                      ),
                                      child: const Text(
                                        'Restaurar sugestão',
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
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
                                  ? 'Motion: 3 passos'
                                  : 'Still: 3 passos',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              post.isMotionPiece
                                  ? '1) Copie o pedido e gere o vídeo MUDO na IA.\n'
                                      '2) (Opcional) Baixe o kit se precisar dos arquivos.\n'
                                      '3) Anexe o MP4 mudo — o Publisher coloca a música '
                                      'de fundo (tema) com fade.'
                                  : '1) Copie o pedido e gere a imagem na IA.\n'
                                      '2) (Opcional) Baixe o kit com logo/refs.\n'
                                      '3) Anexe o still já validado para programar.',
                              style: const TextStyle(fontSize: 13, height: 1.4),
                            ),
                            const SizedBox(height: 12),
                            // Sem rolagem interna: a roda do mouse sempre rola a página.
                            // No inner scroll: the mouse wheel always scrolls the page.
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.pageBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SelectableText(
                                    post.cursorArtHandoffPt,
                                    maxLines: _promptExpanded ? null : 8,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
                                      fontFamily: 'Consolas',
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => setState(
                                      () => _promptExpanded = !_promptExpanded,
                                    ),
                                    child: Text(
                                      _promptExpanded
                                          ? 'Recolher pedido'
                                          : 'Ver pedido completo',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _copyCursorStillHandoff(post),
                              icon: const Icon(Icons.copy_all),
                              label: Text(
                                post.isMotionPiece
                                    ? '1 · Copiar pedido (colar na IA)'
                                    : '1 · Copiar pedido (colar na IA)',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              post.isMotionPiece
                                  ? 'Só copia o texto. Não sobe vídeo nem música.'
                                  : 'Só copia o texto. Não sobe imagem.',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.3,
                                color: Colors.grey.shade700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _saveKitToDrive(post),
                              icon: const Icon(Icons.cloud_upload_outlined),
                              label: const Text('2 · Salvar kit no Drive'),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              post.isMotionPiece
                                  ? 'Grava na pasta do post (Drive da marca): pedido, legenda.txt, logo e o tema. '
                                      'A legenda serve para colar depois em grupos do Facebook.'
                                  : 'Grava na pasta do post (Drive da marca): pedido, legenda.txt e logo/refs '
                                      '(legenda para reuso em grupos do Facebook).',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.3,
                                color: Colors.grey.shade700,
                              ),
                            ),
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
                                    ? '3 · Escolher tema + subir MP4 mudo'
                                    : '3 · Subir still já validado',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              post.isMotionPiece
                                  ? 'Escolha o vídeo mudo já validado. '
                                      'Aqui o Publisher aplica o tema (fundo musical) '
                                      'com fade e deixa pronto para programar.'
                                  : 'Escolha a imagem já validada para programar.',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.3,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Card azul só enquanto aguarda MP4 (legado).
                  // Blue card only while waiting for MP4 (legacy).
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
                                      '3 · Escolher tema + subir MP4 mudo',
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
                  if ((post.status == PostStatus.aguardandoArteCursor ||
                          post.status == PostStatus.gerando) &&
                      post.isMotionPiece &&
                      !post.hasPublishableFinalArt) ...[
                    Card(
                      color: const Color(0xFFE3F2FD),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Aguardando MP4 validado fora',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Copie o prompt MOTION, gere o vídeo na IA externa '
                              'e anexe aqui para programar.',
                              style: TextStyle(fontSize: 13, height: 1.35),
                            ),
                            if (post.canAttachMotion) ...[
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: _busy
                                    ? null
                                    : () => _attachMotionFromApp(post),
                                icon: const Icon(Icons.upload_file),
                                label: const Text(
                                  '3 · Escolher tema + subir MP4 mudo',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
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
                    // Prévia still/MP4 já está acima — aqui só o CTA de publicar.
                    // Still/MP4 preview already above — publish CTA only here.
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
                            Text(
                              previewHasVideo
                                  ? 'Still e motion acima. Publique agora, '
                                      'agende ou baixe para outros canais.'
                                  : 'Ainda falta o MP4 acima. Anexe o vídeo '
                                      'antes de programar.',
                              style: const TextStyle(fontSize: 13, height: 1.4),
                            ),
                            if (post.canMuxAttachedMotion) ...[
                              const SizedBox(height: 10),
                              Text(
                                post.themeAlreadyMuxed
                                    ? 'A trilha já está neste vídeo. '
                                        'Programar, publicar ou baixar usa esse arquivo.'
                                    : post.motionKeptSilent
                                        ? 'Este post segue sem trilha. '
                                            'Antes de postar, ainda dá para escolher uma trilha.'
                                        : 'Antes de postar, escolha uma trilha '
                                            'ou continue sem trilha.',
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  FilledButton.tonalIcon(
                                    onPressed: _busy
                                        ? null
                                        : () =>
                                            _muxThemeOntoAttachedVideo(post),
                                    icon: const Icon(
                                      Icons.library_music_outlined,
                                    ),
                                    label: Text(
                                      post.themeAlreadyMuxed
                                          ? 'Trocar trilha'
                                          : 'Escolher trilha',
                                    ),
                                  ),
                                  if (!post.themeAlreadyMuxed)
                                    OutlinedButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _keepMotionSilent(post),
                                      child: const Text(
                                        'Continuar sem trilha',
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton.icon(
                      onPressed: _busy || isCaptionPlaceholder(_caption.text)
                          ? null
                          : () => _approve(post),
                      icon: const Icon(Icons.publish_outlined),
                      label: Text(
                        isCaptionPlaceholder(_caption.text)
                            ? 'Valide a legenda para programar'
                            : 'Programar / publicar / baixar',
                      ),
                    ),
                    const SizedBox(height: 8),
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
      return WebVideoPlayer(
        key: ValueKey(mediaUrl),
        url: mediaUrl,
      );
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
