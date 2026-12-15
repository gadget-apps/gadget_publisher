import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image/image.dart' as img;

import '../../queue/data/social_posts_repository.dart';
import '../../queue/domain/angels_care_tip_strategy.dart';
import '../../queue/domain/art_engine.dart';
import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/post_flow_step.dart';
import '../../queue/domain/posting_schedule_policy.dart';
import '../../queue/domain/social_post.dart';
import '../../queue/domain/spoken_narration.dart';
import '../../queue/domain/text_engine.dart';
import '../domain/angels_care_caption_bank.dart';
import '../domain/caption_lock.dart';
import '../domain/caption_quality.dart';
import '../domain/diaria_segura_caption_bank.dart';
import '../domain/gadget_apps_caption_bank.dart';
import '../domain/generation_service_gates.dart';
import '../domain/image_prompt_builder.dart';
import '../domain/imagineart_catalog.dart';
import '../domain/imagineart_credit.dart';
import '../domain/imagineart_router.dart';
import '../domain/media_upload_rules.dart';
import '../domain/text_only_motion_prompt.dart';
import 'media_upload_service.dart';

/// ImagineArt sem saldo → UI mostra aviso e o fluxo já está no Cursor.
/// ImagineArt no credit → UI shows notice and flow is already on Cursor.
class ArtEngineFallbackException implements Exception {
  ArtEngineFallbackException(this.messagePt, {required this.toEngine});
  final String messagePt;
  final ArtEngine toEngine;

  @override
  String toString() => messagePt;
}

/// Orquestra geração em dois passos confirmáveis:
/// 1) Monta legenda + prompt detalhado (sem gastar crédito de arte)
/// 2) Confirmação → ImagineArt (CF+API) ou Cursor (chat)
/// Orchestrates confirmable two-step generation:
/// 1) Builds caption + detailed prompt (no art credit spent)
/// 2) Confirm → ImagineArt (CF+API) or Cursor (chat)
class GenerationService {
  GenerationService({
    required SocialPostsRepository posts,
    MediaUploadService? media,
    ImagePromptBuilder? promptBuilder,
    FirebaseFunctions? functions,
  })  : _posts = posts,
        _media = media ?? MediaUploadService(),
        _promptBuilder = promptBuilder ?? const ImagePromptBuilder(),
        _functions = functions ??
            FirebaseFunctions.instanceFor(region: 'us-central1');

  final SocialPostsRepository _posts;
  final MediaUploadService _media;
  final ImagePromptBuilder _promptBuilder;
  final FirebaseFunctions _functions;

  /// Monta legenda + prompt via CF (rotação de IAs) e para em revisão.
  /// Builds caption + prompt via CF (AI rotation) and stops for review.
  Future<String> requestAiGeneration({
    required PostBrand brand,
    required PostFormat format,
    required List<PostChannel> channels,
    required String briefing,
    required CreativeBrief creativeBrief,
    ArtEngine artEngine = ArtEngine.imagineArt,
    TextEngine textEngine = TextEngine.gemini,
    bool fromWeeklyGrid = false,
    DateTime? gridScheduleAt,
  }) async {
    // Pré-valida com o motor (normaliza + bloqueia brief inseguro).
    // Pre-validates with the engine (normalizes + blocks unsafe briefs).
    final decision = const ImagineArtRouter().decideAndNormalize(
      brand: brand,
      format: format,
      creativeBrief: creativeBrief,
    );
    if (decision.plan.blockersPt.isNotEmpty) {
      throw ArgumentError(decision.plan.blockersPt.join('\n'));
    }
    final brief = decision.brief;
    final pack = _buildTextPack(
      brand: brand,
      format: format,
      briefing: briefing,
      creativeBrief: brief,
    );

    final id = await _posts.createRequest(
      brand: brand,
      format: format,
      // Canais Meta padrão (FB Página + Instagram) se vier vazio.
      // Default Meta channels (FB Page + Instagram) if empty.
      channels: PostingSchedulePolicy.normalizeChannels(
        channels,
        format: format,
      ),
      briefing: briefing,
      creativeBrief: brief,
      artEngine: artEngine,
      textEngine: textEngine,
      origin: PostOrigin.ia,
      initialStatus: PostStatus.gerando,
      caption: pack.caption,
      captionSuggested: pack.caption,
      imagePrompt: pack.imagePrompt,
      imagineArtPlan: pack.imagineArtPlan,
      fromWeeklyGrid: fromWeeklyGrid,
      gridScheduleAt: gridScheduleAt,
    );

    await _posts.updateFields(id, {
      'imagineArtPlan': pack.imagineArtPlan.toMap(),
      'creativeBrief': pack.brief.toMap(),
      'textEngine': textEngine.id,
      if (pack.motionPrompt.trim().isNotEmpty)
        'motionPrompt': pack.motionPrompt,
    });

    try {
      await _callTextProposal(postId: id, advance: false);
      // Motion: a CF de texto não pode sobrescrever o pedido de MP4 por still.
      // Motion: text CF must not overwrite the MP4 request with a still prompt.
      if (brief.pieceKind == PieceKind.motionVideo &&
          pack.motionPrompt.trim().length >= 80) {
        await _posts.updateFields(id, {
          'imagePrompt': pack.motionPrompt,
          'motionPrompt': pack.motionPrompt,
        });
      }
      // Legenda final depois da arte — placeholder no Passo 1.
      // Final caption after art — placeholder in Step 1.
      await _posts.updateFields(id, {
        'caption': captionPendingStillPlaceholder(brand.label),
        'captionSuggested': captionPendingStillPlaceholder(brand.label),
        'captionEdited': false,
        'lastTextNotesPt': brief.pieceKind == PieceKind.motionVideo
            ? 'Copie o prompt MOTION, gere o MP4 fora, anexe e programe.'
            : 'Copie o prompt do still, gere fora, anexe e programe.',
      });
    } catch (e) {
      // Pack local já veio do ImagePromptBuilder (kit + brief) — abre revisão
      // em vez de travar o operador em erro eterno se a CF de texto cair.
      // Local pack already comes from ImagePromptBuilder (kit + brief) — open
      // review instead of trapping the operator in endless CF text errors.
      if (pack.imagePrompt.trim().length >= 80) {
        // Kit local é caminho válido de revisão — sem banner vermelho de falha.
        // Local kit is a valid review path — no red failure banner.
        await _posts.updateFields(id, {
          'status': PostStatus.revisaoPrompt.id,
          'caption': captionPendingStillPlaceholder(brand.label),
          'captionSuggested': captionPendingStillPlaceholder(brand.label),
          'imagePrompt': pack.imagePrompt,
          'imagineArtPlan': pack.imagineArtPlan.toMap(),
          'generationProvider': 'text_local_kit',
          'textEngine': TextEngine.gemini.id,
          'errorMessage': null,
          'lastTextNotesPt':
              'Prompt do kit local (CF remota falhou: $e). '
              'Copie, gere fora, anexe e programe.',
          'packageFolderHint':
              'G:\\Meu Drive\\GadgetApps\\Marketing\\Posts Redes Sociais\\Envio_IA\\$id',
        });
        await _tryPrepareStillKitForPostId(id);
        return id;
      }
      await _posts.updateFields(id, {
        'status': PostStatus.erroGeracao.id,
        'generationProvider': 'text_cf_failed',
        'errorMessage':
            'Texto da CF falhou e o pack local ficou incompleto. Detalhe: $e',
      });
      rethrow;
    }

    await _posts.updateFields(id, {
      'packageFolderHint':
          'G:\\Meu Drive\\GadgetApps\\Marketing\\Posts Redes Sociais\\Envio_IA\\$id',
    });
    await _tryPrepareStillKitForPostId(id);
    return id;
  }

  /// Grava só o hint Envio_IA\{id} (kit do still baixa em Downloads).
  /// Only saves Envio_IA\{id} hint (still kit downloads to Downloads).
  Future<bool> _tryPrepareStillKitForPostId(String id) async {
    try {
      final post = await _posts.getById(id);
      if (post == null) return false;
      await _posts.updateFields(id, {
        'packageFolderHint': post.stillKitFolderWindows,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _callTextProposal({
    required String postId,
    required bool advance,
    String? feedback,
  }) async {
    // Callable do cliente defaulta em 60s; a CF de texto pode levar mais (Gemini).
    // Client callable defaults to 60s; text CF can take longer (Gemini).
    final callable = _functions.httpsCallable(
      'generatePublisherTextProposal',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 300)),
    );
    try {
      await callable.call(<String, dynamic>{
        'postId': postId,
        'advance': advance,
        if (feedback != null && feedback.trim().isNotEmpty)
          'feedback': feedback.trim(),
      });
    } catch (e) {
      // CF Gemini/Vertex fora → remontagem local (kit + banco), sem travar o operador.
      // CF Gemini/Vertex down → local rebuild (kit + bank), do not block the operator.
      final post = await _posts.getById(postId);
      if (post == null) rethrow;
      await _applyLocalTextRebuild(
        post: post,
        feedback: feedback ?? '',
        cfError: e,
      );
    }
  }

  /// Remonta prompt + legenda no cliente quando a CF de texto falha.
  /// Rebuilds prompt + caption on the client when the text CF fails.
  Future<void> _applyLocalTextRebuild({
    required SocialPost post,
    required String feedback,
    required Object cfError,
  }) async {
    final ask = feedback.trim();
    final briefing = [
      post.briefing.trim(),
      if (ask.isNotEmpty) 'PEDIDO DE MELHORIA / FEEDBACK: $ask',
    ].where((s) => s.isNotEmpty).join('\n');

    // Melhoria local: força a cena do brief a mudar com o pedido do operador.
    // Local improvement: force the brief scene to change with the operator ask.
    final briefForBuild = ask.isEmpty
        ? post.creativeBrief
        : post.creativeBrief.copyWith(
            scene:
                '${post.creativeBrief.scene.trim()}\n'
                'OPERATOR CHANGE (mandatory visual rewrite): $ask',
            objective:
                '${post.creativeBrief.objective.trim()} '
                '(ajuste pedido: $ask)',
          );

    final built = _promptBuilder.buildWithPlan(
      brand: post.brand,
      format: post.format,
      briefing: briefing.isEmpty ? post.briefing : briefing,
      creativeBrief: briefForBuild,
    );

    final seed = DateTime.now().millisecondsSinceEpoch;
    final caption = switch (post.brand) {
      PostBrand.gadgetApps => GadgetAppsCaptionBank.pick(seed: seed),
      PostBrand.diariaSegura => DiariaSeguraCaptionBank.pick(seed: seed),
      PostBrand.angelsCare => AngelsCareCaptionBank.pickAligned(
          brief: built.brief,
          seed: seed,
        ),
    };
    final promptWithLock = CaptionLock.apply(
      imagePrompt: built.prompt,
      caption: caption,
    );

    await _posts.updateFields(post.id, {
      'status': PostStatus.revisaoPrompt.id,
      'caption': caption,
      'captionSuggested': caption,
      'captionEdited': false,
      'imagePrompt': promptWithLock,
      if (built.motionPrompt.trim().isNotEmpty)
        'motionPrompt': built.motionPrompt,
      'imagineArtPlan': built.plan.toMap(),
      'creativeBrief': built.brief.toMap(),
      'textEngine': TextEngine.gemini.id,
      'textEngineLabel': 'local_cursor_fallback',
      'generationProvider': 'text→local_cursor_fallback',
      'errorMessage': null,
      'lastTextNotesPt':
          'Proposta remontada localmente (kit + banco da marca). '
          'CF Gemini indisponível: ${_formatCallableError(cfError)}'
          '${ask.isEmpty ? '' : ' · Pedido: $ask'}',
    });
  }

  /// Aprova o prompt e libera still fora do app (legenda final só depois).
  /// Approves the prompt and releases still outside the app (final caption later).
  Future<void> confirmStillGeneration({
    required SocialPost post,
    required String caption,
    required String imagePrompt,
  }) async {
    if (post.status != PostStatus.revisaoPrompt &&
        post.status != PostStatus.erroGeracao) {
      throw StateError(
        'Libere a arte só após revisar o prompt (status: ${post.status.id}).',
      );
    }
    // Arte sai do brief: remove CAPTION LOCK antigo (legenda final depois).
    // Art comes from the brief: strip old CAPTION LOCK (final caption later).
    final rebuilt = _promptBuilder.buildWithPlan(
      brand: post.brand,
      format: post.format,
      briefing: post.briefing,
      creativeBrief: post.creativeBrief,
    );
    final motion = post.isMotionPiece;
    // Motion: o prompt técnico É o pedido de vídeo direto (sem still).
    // Motion: the technical prompt IS the direct video request (no still).
    String prompt;
    String motionPrompt = '';
    if (motion) {
      motionPrompt = rebuilt.motionPrompt.trim().isNotEmpty
          ? rebuilt.motionPrompt.trim()
          : TextOnlyMotionPrompt.motionDirectEn(
              brand: post.brand,
              hook: post.creativeBrief.hookOnArt,
              support: post.creativeBrief.supportOnArt,
              durationSec: post.creativeBrief.videoDuration.seconds,
              format: post.format,
              sceneEn: post.creativeBrief.scene,
              objectiveEn: post.creativeBrief.objective,
            );
      if (motionPrompt.length < 80) {
        motionPrompt = rebuilt.prompt.trim();
      }
      if (motionPrompt.length < 80) {
        throw ArgumentError(
          'Prompt de motion curto demais. Revise gancho/cena no brief.',
        );
      }
      prompt = motionPrompt;
    } else {
      prompt = CaptionLock.stripToSceneBody(imagePrompt);
      if (prompt.length < 80) {
        prompt = CaptionLock.stripToSceneBody(rebuilt.prompt);
      }
      if (prompt.length < 80) {
        prompt = rebuilt.prompt.trim();
      }
      if (prompt.length < 80) {
        throw ArgumentError(
          'Prompt curto demais. Detalhe cena, paleta, texto na arte e proibições.',
        );
      }
    }
    // Arte antiga sai do Storage ao liberar novo handoff.
    // Old art leaves Storage when releasing a new handoff.
    await _media.deleteOwnedUrl(post.stillUrl);
    await _media.deleteOwnedUrl(post.mediaUrl);
    await _posts.updateFields(post.id, {
      'status': motion
          ? PostStatus.aguardandoArteCursor.id
          : PostStatus.aguardandoStillCursor.id,
      'caption': captionPendingStillPlaceholder(post.brand.label),
      'captionSuggested': captionPendingStillPlaceholder(post.brand.label),
      'captionEdited': false,
      'imagePrompt': prompt,
      if (motionPrompt.isNotEmpty) 'motionPrompt': motionPrompt,
      'imagineArtPlan': rebuilt.plan.toMap(),
      'stillUrl': null,
      'stillEngine': null,
      'mediaUrl': null,
      'artEngine': ArtEngine.cursor.id,
      'generationProvider':
          motion ? 'motion→external_handoff' : 'still→from_brief',
      'errorMessage': null,
      'lastTextNotesPt': motion
          ? 'Motion liberado a partir do brief/prompt (sem still). '
              'Valide o MP4 na IA externa, anexe e publique.'
          : 'Still liberado a partir do brief/prompt. '
              'Valide fora, anexe e publique.',
      'packageFolderHint': post.stillKitFolderWindows,
    });
    if (!motion) {
      await _tryPrepareStillKitForPostId(post.id);
    }
  }

  /// Hint Envio_IA\{postId} — o kit em si baixa em Downloads (ZIP).
  /// Envio_IA\{postId} hint — the kit itself downloads to Downloads (ZIP).
  Future<String> prepareStillKitFolder(SocialPost post) async {
    final folder = post.stillKitFolderWindows;
    await _posts.updateFields(post.id, {'packageFolderHint': folder});
    return folder;
  }

  /// Anexa still já validado fora → pendente (pronto para programar).
  /// Attaches externally validated still → pending (ready to schedule).
  Future<void> deliverCursorStill({
    required SocialPost post,
    required String stillUrl,
  }) async {
    final stillGate = gateDeliverCursorStill(post);
    if (stillGate != null) throw StateError(stillGate);
    final url = stillUrl.trim();
    final urlGate = gateStillUrlNotEmpty(url);
    if (urlGate != null) throw ArgumentError(urlGate);
    final previous = (post.stillUrl ?? '').trim();
    if (previous.isNotEmpty && previous != url) {
      await _media.deleteOwnedUrl(previous);
    }
    await _posts.updateFields(post.id, {
      'stillUrl': url,
      'mediaUrl': url,
      'stillEngine': 'cursor_chat',
      'generationProvider': 'still→attached',
      'artEngine': ArtEngine.cursor.id,
      'errorMessage': null,
    });
    final refreshed = await _posts.getById(post.id);
    if (refreshed == null) return;
    String? cap;
    String? captionFail;
    try {
      cap = await generateCaptionFromApprovedStill(
        post: refreshed,
        stillUrlOverride: url,
      );
    } catch (e) {
      captionFail = '$e';
    }
    // Sem aprovação de still: anexar → pendente. CF falhou → banco.
    // No still approval: attach → pending. CF failed → bank.
    if (cap == null || isCaptionPlaceholder(cap)) {
      cap = _bankCaptionFor(
        brand: refreshed.brand,
        brief: refreshed.creativeBrief,
        imagePrompt: refreshed.imagePrompt,
        briefing: refreshed.briefing,
        excludeText: refreshed.caption,
      );
    }
    await _posts.updateFields(post.id, {
      'status': PostStatus.pendente.id,
      'stillUrl': url,
      'mediaUrl': url,
      'caption': cap,
      'captionSuggested': cap,
      'captionEdited': false,
      'lastTextNotesPt': captionFail == null
          ? 'Still anexado (já validado fora). Programe ou publique — '
              'não há etapa de aprovar still.'
          : 'Still anexado. Legenda via banco/gancho (CF: $captionFail). '
              'Programe ou publique — não há etapa de aprovar still.',
    });
  }

  /// Escolhe arquivo na UI → Storage (ou data-URL) → revisão de still.
  /// Pick file in the UI → Storage (or data-URL) → still review.
  Future<void> attachCursorStillBytes({
    required SocialPost post,
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (bytes.isEmpty) {
      throw ArgumentError('Arquivo do still vazio.');
    }

    // Stories: barrar 1:1/Feed antes do upload (corta no IG Stories).
    // Stories: block 1:1/Feed before upload (crops on IG Stories).
    final decoded = img.decodeImage(bytes);
    if (decoded != null) {
      final aspectGate = gateStoriesStillAspect(
        format: post.format,
        width: decoded.width,
        height: decoded.height,
      );
      if (aspectGate != null) throw ArgumentError(aspectGate);
    } else if (post.format == PostFormat.stories) {
      throw ArgumentError(
        'Stories: still ilegível. Use JPEG/PNG 9:16 (1080×1920).',
      );
    }

    final prepared = _prepareStillForUpload(bytes);
    Future<String> put(Uint8List data, String name, String type) =>
        _media.uploadBytes(bytes: data, fileName: name, contentType: type);

    String url;
    try {
      url = await put(
        prepared.bytes,
        prepared.fileName,
        prepared.contentType,
      );
    } catch (e) {
      final quota = '$e'.toLowerCase().contains('quota-exceeded');
      // Troca + cota: apaga o still antigo e tenta o upload de novo.
      // Replace + quota: delete the old still and retry the upload.
      if (quota && post.canReplaceAttachedStill) {
        await _media.deleteOwnedUrl(post.stillUrl);
        try {
          url = await put(
            prepared.bytes,
            prepared.fileName,
            prepared.contentType,
          );
          await deliverCursorStill(post: post, stillUrl: url);
          return;
        } catch (_) {
          // Segue para fallback data-URL abaixo.
          // Fall through to data-URL fallback below.
        }
      }
      // Storage/cota: data-URL se couber no documento Firestore (~900KB).
      // Storage/quota: data-URL if it fits the Firestore doc (~900KB).
      final fallback = _prepareStillForUpload(
        bytes,
        maxSide: 1080,
        quality: 68,
        maxBytes: 900000,
      );
      if (fallback.bytes.lengthInBytes > 900000) {
        throw StateError(
          quota
              ? 'Firebase Storage sem cota. Compactei a imagem e ainda '
                  'não coube no fallback. Liberte espaço no bucket '
                  'gadgetapps-portal ou aumente o plano Firebase.'
              : 'Upload no Storage falhou e a imagem não coube no fallback. '
                  'Detalhe: $e',
        );
      }
      url =
          'data:${fallback.contentType};base64,${base64Encode(fallback.bytes)}';
      await deliverCursorStill(post: post, stillUrl: url);
      return;
    }
    await deliverCursorStill(post: post, stillUrl: url);
  }

  /// JPEG redimensionado para caber no Storage / fallback data-URL.
  /// Resized JPEG to fit Storage / data-URL fallback.
  ({Uint8List bytes, String fileName, String contentType}) _prepareStillForUpload(
    Uint8List raw, {
    int maxSide = 1600,
    int quality = 82,
    int maxBytes = 1_400_000,
  }) {
    final decoded = img.decodeImage(raw);
    if (decoded == null) {
      return (
        bytes: raw,
        fileName: 'still.bin',
        contentType: 'application/octet-stream',
      );
    }
    var frame = decoded;
    final longest = math.max(frame.width, frame.height);
    if (longest > maxSide) {
      frame = img.copyResize(
        frame,
        width: frame.width >= frame.height ? maxSide : null,
        height: frame.height > frame.width ? maxSide : null,
        interpolation: img.Interpolation.average,
      );
    }
    var qualityNow = quality;
    late Uint8List encoded;
    do {
      encoded = Uint8List.fromList(
        img.encodeJpg(frame, quality: qualityNow),
      );
      if (encoded.lengthInBytes <= maxBytes || qualityNow <= 55) break;
      qualityNow -= 8;
    } while (true);
    if (encoded.lengthInBytes > maxBytes &&
        math.max(frame.width, frame.height) > 960) {
      frame = img.copyResize(
        frame,
        width: frame.width >= frame.height ? 960 : null,
        height: frame.height > frame.width ? 960 : null,
        interpolation: img.Interpolation.average,
      );
      encoded = Uint8List.fromList(img.encodeJpg(frame, quality: 70));
    }
    return (
      bytes: encoded,
      fileName: 'still.jpg',
      contentType: 'image/jpeg',
    );
  }

  /// Estático: aprova still + legenda → pendente (ainda NÃO publica).
  /// Static: approve still + caption → pending (does NOT publish yet).
  Future<void> approveStillAsFinalArt({
    required SocialPost post,
    required String caption,
  }) async {
    if (!post.isStaticPiece) {
      throw StateError(
        'Só peça estática promove o still direto a arte final.',
      );
    }
    if (post.status != PostStatus.revisaoStill &&
        post.status != PostStatus.erroGeracao) {
      throw StateError(
        'Aprove o still só em revisão de still (status: ${post.status.id}).',
      );
    }
    final still = (post.stillUrl ?? '').trim();
    if (still.isEmpty) {
      throw ArgumentError('Still obrigatório para finalizar a peça estática.');
    }
    // Prefere a legenda já revisada na tela; regenera só se ainda for placeholder.
    // Prefer the caption already reviewed on screen; regenerate only if still a placeholder.
    var cap = caption.trim();
    final placeholder = captionPendingStillPlaceholder(post.brand.label);
    final needsCaption = cap.length < 80 ||
        cap == placeholder ||
        looksLikeCaptionInstruction(cap);
    if (needsCaption) {
      cap = await generateCaptionFromApprovedStill(post: post);
    }
    await _posts.updateFields(post.id, {
      'status': PostStatus.pendente.id,
      'caption': cap,
      'captionSuggested':
          post.captionSuggested.trim().isEmpty ? cap : post.captionSuggested,
      'captionEdited': cap.trim() != post.captionSuggested.trim(),
      'mediaUrl': still,
      'stillUrl': still,
      'artEngine': ArtEngine.cursor.id,
      'generationProvider': 'still_as_final_static+caption_approved',
      'lastTextNotesPt':
          'Still e legenda aprovados. Ainda não publicado — use Aprovar… para agendar/publicar.',
      'errorMessage': null,
    });
  }

  /// Legenda = IA lendo o still + pedido/prompt da peça (sem banco de legendas).
  /// Caption = AI reading the still + piece request/prompt (no caption bank).
  Future<String> generateCaptionFromApprovedStill({
    required SocialPost post,
    int? variationSalt,
    String? previousCaption,
    String? stillUrlOverride,
    Uint8List? stillBytesHint,
    String? captionGuidance,
  }) async {
    final stillUrl =
        (stillUrlOverride ?? post.stillUrl ?? post.motionKeyframeUrl).trim();
    if (stillUrl.isEmpty &&
        (stillBytesHint == null || stillBytesHint.isEmpty)) {
      throw StateError('Still/vídeo ausente — não dá para gerar a legenda.');
    }

    Object? cfError;
    // Web: só CF (Admin baixa o still). downloadBytes no Chrome = Failed to fetch.
    // Web: CF only (Admin downloads still). downloadBytes in Chrome = Failed to fetch.
    try {
      final cap = await _captionFromStillViaCloudFunction(
        post: post,
        variationSalt: variationSalt,
        previousCaption: previousCaption,
        captionGuidance: captionGuidance,
      ).timeout(const Duration(seconds: 90));
      // Aceita a CF — validação dura empurrava para Gemini local (sem permissão).
      // Accept the CF — strict validation pushed to local Gemini (no permission).
      await _posts.updateFields(post.id, {
        'lastTextNotesPt':
            'Legenda gerada (CF) a partir do still + prompt da solicitação.',
      });
      return cap;
    } catch (e) {
      cfError = e;
    }

    // Web: Firebase AI no browser → "Permission denied on the service".
    // Não cair no fallback local; mostrar o erro real da CF.
    // Web: browser Firebase AI → "Permission denied on the service".
    // Do not fall into local fallback; surface the real CF error.
    if (kIsWeb) {
      throw StateError(
        'Não gerou a legenda (Cloud Function). ${_formatCallableError(cfError)} '
        'Edite à mão ou tente de novo.',
      );
    }

    Uint8List? rawBytes = stillBytesHint;
    if ((rawBytes == null || rawBytes.isEmpty) && stillUrl.isNotEmpty) {
      rawBytes = await _media.downloadBytes(stillUrl);
    }
    if (rawBytes == null || rawBytes.isEmpty) {
      // Desktop / sem bytes: legenda pelo prompt do still.
      // Desktop / no bytes: caption from still prompt.
      try {
        final cap = await _captionFromPromptContextViaFirebaseAi(
          post: post,
          variationSalt: variationSalt,
          previousCaption: previousCaption,
        );
        await _posts.updateFields(post.id, {
          'lastTextNotesPt':
              'Legenda pelo prompt do still (CF indisponível: $cfError).',
        });
        return cap;
      } catch (e2) {
        throw StateError(
          'Não gerou a legenda pelo still. CF: ${_formatCallableError(cfError)} · local: $e2',
        );
      }
    }

    final prepared = _prepareStillForUpload(
      rawBytes,
      maxSide: 1280,
      quality: 78,
      maxBytes: 1_200_000,
    );
    try {
      final cap = await _captionFromStillViaFirebaseAi(
        post: post,
        stillBytes: prepared.bytes,
        stillMime: prepared.contentType,
        variationSalt: variationSalt,
        previousCaption: previousCaption,
      );
      await _posts.updateFields(post.id, {
        'lastTextNotesPt':
            'Legenda gerada pela IA a partir do still + prompt da solicitação.',
      });
      return cap;
    } catch (e) {
      try {
        final cap = await _captionFromStillViaFirebaseAi(
          post: post,
          stillBytes: prepared.bytes,
          stillMime: prepared.contentType,
          variationSalt: variationSalt ?? DateTime.now().millisecondsSinceEpoch,
          previousCaption: previousCaption,
          strictRetry: true,
        );
        await _posts.updateFields(post.id, {
          'lastTextNotesPt':
              'Legenda gerada na 2ª tentativa (still + prompt). Detalhe 1ª: $e',
        });
        return cap;
      } catch (e2) {
        await _posts.updateFields(post.id, {
          'lastTextNotesPt':
              'Falha ao gerar legenda pelo still/prompt. '
              'CF: ${_formatCallableError(cfError)}. Local: $e2',
        });
        throw StateError(
          'Não gerou a legenda. CF: ${_formatCallableError(cfError)} · local: $e2',
        );
      }
    }
  }

  /// Mensagem legível de callable / CF (evita só “Permission denied…” opaco).
  /// Readable callable / CF message (avoids opaque “Permission denied…” alone).
  String _formatCallableError(Object? error) {
    if (error == null) return '(sem detalhe)';
    if (error is FirebaseFunctionsException) {
      final msg = (error.message ?? '').trim();
      final details = error.details;
      final extra = details == null ? '' : ' · $details';
      return '[${error.code}] ${msg.isEmpty ? error.toString() : msg}$extra';
    }
    return error.toString();
  }

  /// CF Vertex: lê still + imagePrompt e grava legenda (sem banco).
  /// Vertex CF: reads still + imagePrompt and saves caption (no bank).
  Future<String> _captionFromStillViaCloudFunction({
    required SocialPost post,
    int? variationSalt,
    String? previousCaption,
    String? captionGuidance,
  }) async {
    final callable = _functions.httpsCallable(
      'generatePublisherCaptionFromStill',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 100)),
    );
    final payload = <String, dynamic>{'postId': post.id};
    if (variationSalt != null) {
      payload['variationSalt'] = variationSalt;
    }
    final prev = (previousCaption ?? '').trim();
    if (prev.length > 40) {
      payload['previousCaption'] = prev;
    }
    final guide = (captionGuidance ?? '').trim();
    if (guide.length >= 8) {
      payload['captionGuidance'] = guide;
    }
    Future<String> callOnce(Map<String, dynamic> body) async {
      final result = await callable.call(body);
      final data = result.data;
      var cap = '';
      if (data is Map) {
        cap = '${data['caption'] ?? ''}'.trim();
      }
      // Nunca reaproveitar legenda antiga do Firestore (travava o post anterior).
      // Never reuse an old Firestore caption (it stuck on the previous post).
      if (cap.length < 40) {
        throw StateError(
          'CF não devolveu legenda nova (${cap.length} chars).',
        );
      }
      return cap;
    }

    bool usable(String c) =>
        c.length >= 80 &&
        !isCaptionPlaceholder(c) &&
        !looksLikeCaptionInstruction(c);

    bool tooSimilar(String a, String b) {
      final x = a.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
      final y = b.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
      if (x.isEmpty || y.isEmpty) return false;
      if (x == y) return true;
      final n = [120, x.length, y.length].reduce((a, b) => a < b ? a : b);
      return n >= 40 && x.substring(0, n) == y.substring(0, n);
    }

    var cap = await callOnce(payload);
    // Regen: se veio igual/quase igual, força 2ª chamada com salt novo.
    // Regen: if same/near-same, force 2nd call with a new salt.
    if (prev.length > 40 && tooSimilar(cap, prev)) {
      final retryBody = Map<String, dynamic>.from(payload)
        ..['variationSalt'] = DateTime.now().microsecondsSinceEpoch
        ..['previousCaption'] = prev;
      try {
        final retry = await callOnce(retryBody);
        if (usable(retry) && !tooSimilar(retry, prev)) {
          return retry;
        }
      } catch (_) {}
      throw StateError(
        'CF devolveu a mesma legenda de novo. Tente outra vez.',
      );
    }
    // Aceita legenda pronta da CF. Só rejeita lixo óbvio (placeholder/dump).
    // Accept ready CF caption. Only reject obvious junk (placeholder/dump).
    if (!isAcceptableCloudFunctionCaption(
      cap,
      brandLabel: post.brand.label,
    )) {
      // AC quadro/parede: 1 retentativa com salt; se ainda falhar, entrega para editar.
      // AC wall/board: 1 salted retry; if still bad, hand off for manual edit.
      final wall =
          post.brand == PostBrand.angelsCare &&
          AngelsCareCaptionBank.pushesWallBoard(cap);
      final age =
          post.brand == PostBrand.angelsCare &&
          AngelsCareCaptionBank.mentionsAge(cap);
      if (wall || age || usable(cap)) {
        final retryBody = Map<String, dynamic>.from(payload)
          ..['variationSalt'] = DateTime.now().millisecondsSinceEpoch
          ..['previousCaption'] = cap;
        try {
          final retry = await callOnce(retryBody);
          if (isAcceptableCloudFunctionCaption(
            retry,
            brandLabel: post.brand.label,
          )) {
            return retry;
          }
          if (usable(retry) && !tooSimilar(retry, prev.isEmpty ? cap : prev)) {
            return retry;
          }
        } catch (_) {
          // segue para throw
          // fall through to throw
        }
      }
      throw StateError(
        'CF devolveu legenda inválida pelo still '
        '(${cap.length} chars).',
      );
    }
    return cap;
  }

  /// Gera/regenera legenda do still — opcionalmente com orientação do operador.
  /// Generates/regenerates caption from still — optionally with operator guidance.
  Future<String> regenerateCaptionFromStill({
    required SocialPost post,
    Uint8List? stillBytesHint,
    String? captionGuidance,
  }) async {
    final capGate = gateRegenerateCaptionFromStill(post);
    if (capGate != null) throw StateError(capGate);
    final previous = post.caption.trim();
    final guide = (captionGuidance ?? '').trim();
    final salt = DateTime.now().millisecondsSinceEpoch;
    String cap;
    String? captionFail;
    // Orientação do operador trava o assunto (acima de brief velho).
    // Operator guidance locks the subject (above a stale brief).
    final guidedBrief = guide.length >= 8
        ? post.creativeBrief.copyWith(hookOnArt: guide)
        : post.creativeBrief;
    final guidedBriefing = guide.length >= 8
        ? [guide, post.briefing].where((s) => s.trim().isNotEmpty).join('\n')
        : post.briefing;
    try {
      cap = await generateCaptionFromApprovedStill(
        post: post,
        variationSalt: salt,
        previousCaption: previous.length >= 40 ? previous : null,
        stillUrlOverride: post.motionKeyframeUrl.isNotEmpty
            ? post.motionKeyframeUrl
            : null,
        stillBytesHint: stillBytesHint,
        captionGuidance: guide.length >= 8 ? guide : null,
      );
    } catch (e) {
      captionFail = '$e';
      cap = _bankCaptionFor(
        brand: post.brand,
        brief: guidedBrief,
        imagePrompt: post.imagePrompt,
        briefing: guidedBriefing,
        excludeText: previous,
      );
    }
    if (isCaptionPlaceholder(cap) ||
        (previous.length >= 40 &&
            cap.trim().toLowerCase() == previous.toLowerCase())) {
      cap = _bankCaptionFor(
        brand: post.brand,
        brief: guidedBrief,
        imagePrompt: post.imagePrompt,
        briefing: guidedBriefing,
        excludeText: previous,
      );
    }
    // Só grava legenda — nunca altera status (motion pode estar rodando).
    // Only writes caption — never changes status (motion may be running).
    // Não regrava imagePrompt aqui: evita travar tip errado no prompt.
    // Do not rewrite imagePrompt here: avoids locking the wrong tip in the prompt.
    await _posts.updateFields(post.id, {
      'caption': cap,
      'captionSuggested': cap,
      'captionEdited': false,
      'lastTextNotesPt': captionFail == null
          ? (guide.length >= 8
              ? 'Legenda guiada (orientação do operador + still). Valide antes de programar.'
              : 'Legenda gerada do still + prompt. Valide antes de programar.')
          : 'Legenda via banco (CF: $captionFail). Valide antes de programar.',
    });
    return cap;
  }

  /// Legenda do banco alinhada ao brief/gancho deste post (nunca placeholder).
  /// Bank caption aligned to this post's brief/hook (never a placeholder).
  String _bankCaptionFor({
    required PostBrand brand,
    required CreativeBrief brief,
    String? imagePrompt,
    String? briefing,
    String? excludeText,
  }) {
    final seed = DateTime.now().microsecondsSinceEpoch;
    final hook = brief.hookOnArt.trim();
    final support = brief.supportOnArt.trim();
    final seedText = [
      if (hook.isNotEmpty) hook,
      if (support.isNotEmpty) support,
      '${brand.label} — post.',
      '',
      if (brand == PostBrand.angelsCare) '#AngelsCare #CuidadoComCarinho',
    ].join('\n');
    try {
      switch (brand) {
        case PostBrand.angelsCare:
          return AngelsCareCaptionBank.pickAligned(
            brief: brief,
            seed: seed,
            imagePrompt: imagePrompt,
            briefing: briefing,
            excludeText: excludeText,
          );
        case PostBrand.gadgetApps:
          return GadgetAppsCaptionBank.pick(seed: seed);
        case PostBrand.diariaSegura:
          return DiariaSeguraCaptionBank.pick(seed: seed);
      }
    } catch (_) {
      return seedText;
    }
  }

  /// Sem imagem no browser: legenda só com prompt/brief do still.
  /// Without image in the browser: caption from still prompt/brief only.
  Future<String> _captionFromPromptContextViaFirebaseAi({
    required SocialPost post,
    int? variationSalt,
    String? previousCaption,
  }) async {
    final brief = post.creativeBrief;
    final stillRequest = post.imagePrompt.trim();
    if (stillRequest.length < 40 &&
        brief.hookOnArt.trim().isEmpty &&
        post.briefing.trim().isEmpty) {
      throw StateError('Sem prompt/brief do still para montar a legenda.');
    }
    final acLensLabel = AngelsCareTipStrategy.lensLabelPt(
      AngelsCareCaptionBank.lensFromAudience(brief.audience),
    );
    final tone = switch (post.brand) {
      PostBrand.angelsCare =>
        'Tom Angel\'s Care (${acLensLabel}; público ${brief.audience.label}): '
            'dica concreta; 2–3 parágrafos; hashtags #AngelsCare '
            '#CuidadoComCarinho #CuidadoIdoso. Legenda LONGA.',
      PostBrand.gadgetApps =>
        'Tom Gadget Apps B2B sóbrio; legenda LONGA; hashtags da marca.',
      PostBrand.diariaSegura =>
        'Tom DiáriaSegura prático; legenda LONGA; '
            '#DiariaSegura #Diarista #LimpezaDomestica.',
    };
    final clipped = stillRequest.length > 5000
        ? stillRequest.substring(0, 5000)
        : stillRequest;
    final prompt = [
      'You are the Gadget Publisher social copywriter.',
      'TASK: write a COMPLETE ready-to-post PT-BR caption.',
      'No image attached — SOURCE OF TRUTH is the STILL REQUEST PROMPT '
          'and brief that produced the approved still.',
      'Caption MUST match that tip/subject. No caption bank. No other topic.',
      'Brand: ${post.brand.id} (${post.brand.label})',
      'Format: ${post.format.id}',
      'Operator briefing: ${post.briefing}',
      'hookOnArt: ${brief.hookOnArt}',
      'supportOnArt: ${brief.supportOnArt}',
      'objective: ${brief.objective}',
      'STILL REQUEST PROMPT:\n${clipped.isEmpty ? '(empty)' : clipped}',
      tone,
      if (variationSalt != null) 'VARIATION #$variationSalt: same subject, new wording.',
      if ((previousCaption ?? '').trim().length > 40)
        'Avoid copying verbatim:\n${previousCaption!.trim().substring(0, previousCaption.trim().length > 400 ? 400 : previousCaption.trim().length)}',
      'Return ONLY JSON: {"onImageTextPt":"","caption":"...","notesPt":"..."}',
    ].join('\n');

    // Agent Platform (Vertex) — googleAI() no Web costuma dar Permission denied.
    // Agent Platform (Vertex) — googleAI() on Web often returns Permission denied.
    final model = FirebaseAI.agentPlatform().generativeModel(
      model: 'gemini-2.0-flash',
      generationConfig: GenerationConfig(
        temperature: 0.25,
        maxOutputTokens: 4096,
        responseMimeType: 'application/json',
      ),
    );
    final response = await model.generateContent([Content.text(prompt)]);
    final raw = (response.text ?? '').trim();
    if (raw.isEmpty) {
      throw StateError('Firebase AI (prompt) devolveu vazio.');
    }
    Map<String, dynamic> parsed;
    try {
      parsed = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      final start = raw.indexOf('{');
      final end = raw.lastIndexOf('}');
      if (start < 0 || end <= start) {
        throw StateError('Firebase AI (prompt) não devolveu JSON.');
      }
      parsed = Map<String, dynamic>.from(
        jsonDecode(raw.substring(start, end + 1)) as Map,
      );
    }
    final caption = '${parsed['caption'] ?? ''}'.trim();
    if (caption.length < 80 || looksLikeCaptionInstruction(caption)) {
      throw StateError('Firebase AI (prompt) devolveu legenda inválida.');
    }
    if (!_captionAgreesWithStillRequest(
      caption: caption,
      onImageText: '',
      brief: brief,
      stillRequestPrompt: stillRequest,
    )) {
      throw StateError('Legenda (prompt) fora do contexto do still.');
    }
    return caption;
  }

  /// Gemini: still + prompt da solicitação → legenda (sem banco).
  /// Gemini: still + request prompt → caption (no bank).
  Future<String> _captionFromStillViaFirebaseAi({
    required SocialPost post,
    required Uint8List stillBytes,
    required String stillMime,
    int? variationSalt,
    String? previousCaption,
    bool strictRetry = false,
  }) async {
    if (stillBytes.isEmpty) {
      throw StateError('Bytes do still vazios.');
    }
    final brief = post.creativeBrief;
    final stillRequest = post.imagePrompt.trim();
    final acLensLabel = AngelsCareTipStrategy.lensLabelPt(
      AngelsCareCaptionBank.lensFromAudience(brief.audience),
    );
    final tone = switch (post.brand) {
      PostBrand.angelsCare =>
        'Tom Angel\'s Care (${acLensLabel}; público ${brief.audience.label}): '
            'abertura com a dica concreta do still; 2–3 parágrafos; ponte da marca; '
            'fecho + hashtags #AngelsCare #CuidadoComCarinho #CuidadoIdoso. '
            'PROIBIDO meta “uma dica simples…” sem a dica. Legenda LONGA. '
            'APP LOCK (HARD FAIL): se a dica for rotina/quadro/assinaturas/papéis '
            'família+cuidador, a solução é o APP Angel\'s Care (agenda automatizada). '
            'NUNCA recomendar instalar/usar quadro na parede, cartaz, colunas no papel. '
            'Mesmo se o still mostrar quadro físico, a legenda vende o app que substitui o cartaz.',
      PostBrand.gadgetApps =>
        'Tom Gadget Apps B2B sóbrio; legenda LONGA completa; hashtags da marca.',
      PostBrand.diariaSegura =>
        'Tom DiáriaSegura prático; curiosidade concreta; legenda LONGA; '
            '#DiariaSegura #Diarista #LimpezaDomestica.',
    };
    final prompt = [
      'You are the Gadget Publisher social copywriter.',
      'TASK: write a COMPLETE ready-to-post PT-BR caption.',
      'SOURCE OF TRUTH (in order):',
      '1) The attached still/video frame — read ALL on-image PT-BR text.',
      '2) The STILL REQUEST PROMPT that generated this art (below).',
      '3) hook/support/objective of the brief (must agree with 1 and 2).',
      'The caption MUST describe the SAME tip/subject as the still + request prompt.',
      'FORBIDDEN: picking a random tip from memory/training; inventing another topic '
          '(e.g. plantão/registro when the still/request is about uniforme/scrub).',
      'Do NOT use a canned caption bank. Write fresh copy for THIS media.',
      if (strictRetry)
        'STRICT RETRY: previous attempt failed topic lock — quote on-image text first, '
            'then expand ONLY that tip.',
      'GOLDEN RULE: never mix Angel\'s Care, Gadget Apps, DiáriaSegura.',
      if (post.brand == PostBrand.angelsCare)
        'APP LOCK: Angel\'s Care app = automated shared routine board. '
            'FORBIDDEN as the tip: wall chart, cork board, fridge paper, '
            '"instalar quadro na parede", "duas colunas no papel".',
      'Brand: ${post.brand.id} (${post.brand.label})',
      'Format: ${post.format.id}',
      'Operator briefing: ${post.briefing}',
      'hookOnArt: ${brief.hookOnArt}',
      'supportOnArt: ${brief.supportOnArt}',
      'objective: ${brief.objective}',
      'STILL REQUEST PROMPT (EN/PT — obey this subject):\n'
          '${stillRequest.isEmpty ? '(empty)' : stillRequest}',
      tone,
      'FRESH CAPTION #${variationSalt ?? DateTime.now().microsecondsSinceEpoch}: '
          'NEW opening, NEW paragraphs, NEW angle — do not recycle prior caption wording. '
          'Still obey APP LOCK (app not wall board) when tip is rotina/agenda.',
      if (variationSalt != null)
        'VARIATION #$variationSalt: same tip subject; different wording only.',
      if ((previousCaption ?? '').trim().length > 40)
        'Previous caption to avoid copying verbatim '
            '(keep SAME subject):\n${previousCaption!.trim().substring(0, previousCaption.trim().length > 400 ? 400 : previousCaption.trim().length)}',
      'Return ONLY JSON: {"onImageTextPt":"...","caption":"...","notesPt":"..."}',
      'onImageTextPt = exact tip text visible on the image.',
      'Caption = several paragraphs, ready to post.',
    ].join('\n');

    // Agent Platform (Vertex) — googleAI() no Web costuma dar Permission denied.
    // Agent Platform (Vertex) — googleAI() on Web often returns Permission denied.
    final model = FirebaseAI.agentPlatform().generativeModel(
      model: 'gemini-2.0-flash',
      generationConfig: GenerationConfig(
        temperature: strictRetry ? 0.1 : 0.25,
        maxOutputTokens: 4096,
        responseMimeType: 'application/json',
      ),
    );
    final response = await model.generateContent([
      Content.multi([
        TextPart(prompt),
        InlineDataPart(stillMime, stillBytes),
      ]),
    ]);
    final raw = (response.text ?? '').trim();
    if (raw.isEmpty) {
      throw StateError('Firebase AI devolveu legenda vazia.');
    }
    final start = raw.indexOf('{');
    final end = raw.lastIndexOf('}');
    if (start < 0 || end <= start) {
      throw StateError('Firebase AI devolveu JSON inválido.');
    }
    final parsed =
        jsonDecode(raw.substring(start, end + 1)) as Map<String, dynamic>;
    final caption = '${parsed['caption'] ?? ''}'.trim();
    if (caption.length < 120 || looksLikeCaptionInstruction(caption)) {
      throw StateError('Firebase AI devolveu legenda incompleta/inválida.');
    }
    if (post.brand == PostBrand.angelsCare &&
        AngelsCareCaptionBank.isMetaFiller(caption)) {
      throw StateError('Legenda meta/curta demais — regenerar pelo still/prompt.');
    }
    if (post.brand == PostBrand.angelsCare &&
        AngelsCareCaptionBank.pushesWallBoard(caption)) {
      throw StateError(
        'Legenda empurra quadro na parede — use o app Angel\'s Care.',
      );
    }
    if (post.brand == PostBrand.angelsCare &&
        AngelsCareCaptionBank.mentionsAge(caption)) {
      throw StateError(
        'Legenda cita idade — não mencione anos/80+ no post.',
      );
    }
    if (post.brand == PostBrand.angelsCare &&
        AngelsCareCaptionBank.looksLikeBankCaption(caption)) {
      throw StateError(
        'Legenda copiou banco fixo — regenerar pelo still + prompt.',
      );
    }
    if (post.brand == PostBrand.diariaSegura &&
        DiariaSeguraCaptionBank.isMetaFiller(caption)) {
      throw StateError('Legenda meta/curta demais — regenerar pelo still/prompt.');
    }
    // Guarda: se o pedido/still fala de X e a legenda ignora, falha (retry sem banco).
    // Guard: if request/still is about X and caption ignores it, fail (retry, no bank).
    if (!_captionAgreesWithStillRequest(
      caption: caption,
      onImageText: '${parsed['onImageTextPt'] ?? ''}',
      brief: brief,
      stillRequestPrompt: stillRequest,
    )) {
      throw StateError(
        'Legenda fora do assunto do still/prompt — regenerar.',
      );
    }
    return caption;
  }

  /// Confere se a legenda fala do mesmo assunto do still/prompt (sem banco).
  /// Checks caption talks about the same still/prompt subject (no bank).
  bool _captionAgreesWithStillRequest({
    required String caption,
    required String onImageText,
    required CreativeBrief brief,
    required String stillRequestPrompt,
  }) {
    final hay = caption.toLowerCase();
    final source = [
      onImageText,
      brief.hookOnArt,
      brief.supportOnArt,
      stillRequestPrompt,
    ].join(' ').toLowerCase();

    // Conflito de tema: still pede tip A e legenda fala tip B (ex.: uniforme vs plantão).
    // Topic conflict: still asks tip A and caption talks tip B (e.g. uniform vs shift).
    if (_tipTopicsConflict(source: source, caption: hay)) return false;

    final tokens = source
        .split(RegExp(r'[^a-zà-ü0-9]+'))
        .where((t) => t.length >= 5)
        .toSet();
    const noise = {
      'mesmo',
      'sempre',
      'nessa',
      'neste',
      'ainda',
      'sobre',
      'entre',
      'para',
      'como',
      'quando',
      'quem',
      'casa',
      'cuidado',
      'pessoa',
      'image',
      'prompt',
      'scene',
      'style',
      'reference',
      'brand',
      'must',
      'with',
      'from',
      'that',
      'this',
      'have',
      'should',
      'golden',
      'follow',
      'never',
      'mix',
      'angels',
      'gadget',
      'diaria',
      'segura',
    };
    final meaningful = tokens.where((t) => !noise.contains(t)).take(24).toList();
    if (meaningful.isEmpty) return true;
    var hits = 0;
    for (final t in meaningful) {
      if (hay.contains(t)) hits++;
    }
    final need = meaningful.length >= 8 ? 3 : (meaningful.length >= 4 ? 2 : 1);
    return hits >= need;
  }

  /// Temas exclusivos: se a fonte puxa um e a legenda outro, rejeita.
  /// Exclusive topics: if source pulls one and caption another, reject.
  bool _tipTopicsConflict({
    required String source,
    required String caption,
  }) {
    const clusters = <List<String>>[
      ['uniforme', 'scrub', 'jaleco', 'vestimenta', 'identifica'],
      [
        'plantão',
        'passagem',
        'registro',
        'achismo',
        'anote e passe',
        'bloco simples',
        'fim do turno',
      ],
      ['hidrata', 'água', 'goles', 'copo'],
      ['queda', 'chão molhado', 'tapete', 'corrimão'],
      ['banho', 'molhar o cabelo', 'troca', 'avise com carinho'],
      ['remédio', 'horário fixo', 'âncora', 'rotina visível'],
    ];
    int bestIdx(String text) {
      var bi = -1;
      var bs = 0;
      for (var i = 0; i < clusters.length; i++) {
        var s = 0;
        for (final k in clusters[i]) {
          if (text.contains(k)) s++;
        }
        if (s > bs) {
          bs = s;
          bi = i;
        }
      }
      return bs >= 1 ? bi : -1;
    }

    final src = bestIdx(source);
    final cap = bestIdx(caption);
    if (src < 0 || cap < 0) return false;
    if (src == cap) return false;
    // Fonte com sinal do tip A e legenda só no tip B → conflito.
    // Source signals tip A and caption only tip B → conflict.
    var srcHits = 0;
    var capHitsSrc = 0;
    for (final k in clusters[src]) {
      if (source.contains(k)) srcHits++;
      if (caption.contains(k)) capHitsSrc++;
    }
    return srcHits >= 1 && capHitsSrc == 0;
  }

  /// Still→motion na app desligado — peça MOTION nasce no brief e sai na IA externa.
  /// In-app still→motion off — MOTION piece is born in the brief and leaves via external AI.
  Future<void> enableSimpleStillAnimation({
    required SocialPost post,
    VideoDurationPreset duration = VideoDurationPreset.s5,
  }) async {
    assert(() {
      post;
      duration;
      return true;
    }());
    throw StateError(
      'Motion não nasce de still no Publisher. '
      'Crie peça MOTION, copie o pedido e gere o MP4 na IA externa.',
    );
  }

  /// Atualiza duração/estilo de motion e reconstrói o plano ImagineArt.
  /// Updates motion duration/style and rebuilds the ImagineArt plan.
  Future<CreativeBrief> persistMotionOptions({
    required SocialPost post,
    required VideoDurationPreset videoDuration,
    required MotionStyle motionStyle,
  }) async {
    // Premissa: vídeo de plataforma = still estático mudo (sem narração/SFX).
    // Premise: platform video = silent static still (no narration/SFX).
    var brief = post.creativeBrief.copyWith(
      pieceKind: PieceKind.motionVideo,
      videoDuration: videoDuration,
      motionStyle: MotionStyle.simpleFromStill,
      audioPlan: AudioPlan.none,
      musicMood: '',
      narrationScript: '',
      useTalkingAvatar: false,
    );
    void motionStyle;
    final decision = const ImagineArtRouter().decideAndNormalize(
      brand: post.brand,
      format: post.format,
      creativeBrief: brief,
    );
    brief = decision.brief;
    await _posts.updateFields(post.id, {
      'creativeBrief': brief.toMap(),
      'imagineArtPlan': decision.plan.toMap(),
      'videoDurationSeconds': brief.videoDuration.seconds,
      'motionStyle': brief.motionStyle.id,
    });
    return brief;
  }

  /// Motion interno a partir de still desligado — só handoff + anexar MP4.
  /// In-app motion from still off — handoff + attach MP4 only.
  Future<void> confirmArtGeneration({
    required SocialPost post,
    required String caption,
    required String imagePrompt,
    ArtEngine? artEngine,
    VideoDurationPreset? videoDuration,
    MotionStyle? motionStyle,
  }) async {
    assert(() {
      caption;
      imagePrompt;
      artEngine;
      videoDuration;
      motionStyle;
      return true;
    }());
    throw StateError(
      'Publisher não gera motion a partir de still. '
      'Peça MOTION: copie o prompt, gere o MP4 na IA externa e anexe.',
    );
    // ignore: dead_code
    final engine = artEngine ?? post.artEngine;
    final prompt = imagePrompt.trim();
    if (prompt.length < 80) {
      throw ArgumentError(
        'Prompt curto demais. Detalhe cena, paleta, texto na arte e proibições.',
      );
    }
    if (post.isStaticPiece) {
      throw StateError(
        'Peça estática: aprove o still como arte final (sem motor ImagineArt).',
      );
    }
    final repairingBrokenMotion = post.needsMotionFromStill &&
        (post.status == PostStatus.pendente ||
            post.status == PostStatus.aprovado ||
            post.status == PostStatus.revisaoStill ||
            post.status == PostStatus.erroGeracao);
    if (post.status != PostStatus.revisaoStill &&
        post.status != PostStatus.aguardandoArteCursor &&
        post.status != PostStatus.erroGeracao &&
        !repairingBrokenMotion) {
      throw StateError(
        'Escolha a cena final só depois de revisar o still '
        '(status: ${post.status.id}).',
      );
    }
    // Frame = stillUrl ou JPEG em mediaUrl (upload Reels sem still separado).
    // Keyframe = stillUrl or JPEG in mediaUrl (Reels upload without separate still).
    final keyframe = post.motionKeyframeUrl;
    final stillSkipped = post.stillEngine == 'skipped_quota' ||
        post.stillEngine == 'skipped_timeout' ||
        (post.stillEngine ?? '').startsWith('skipped');
    if (keyframe.isEmpty &&
        !stillSkipped &&
        post.status != PostStatus.aguardandoArteCursor) {
      throw StateError('Still obrigatório antes do motor final.');
    }
    // JPEG no lugar do MP4 / stillUrl vazio: promove frame e limpa arte falsa.
    // JPEG instead of MP4 / empty stillUrl: promote keyframe and clear fake art.
    if (repairingBrokenMotion ||
        ((post.stillUrl ?? '').trim().isEmpty && keyframe.isNotEmpty)) {
      await _posts.updateFields(post.id, {
        'stillUrl': keyframe,
        'mediaUrl': null,
        'agendarEm': null,
        'statusPublishQueued': false,
        'approvedAt': null,
        'approvedByUid': null,
        'publishNote':
            'Gerando motion a partir do still (arte anterior não era vídeo).',
        'errorMessage': null,
      });
    }
    if (!engine.available) {
      throw ArgumentError('${engine.label} ainda não está ligado nesta build.');
    }

    // Reusa legenda já gerada no still; só regenera se ainda for placeholder.
    // Reuse caption already generated on the still; regenerate only if still a placeholder.
    var cap = caption.trim();
    final placeholder = captionPendingStillPlaceholder(post.brand.label);
    final needsCaption = keyframe.isNotEmpty &&
        (cap.length < 80 ||
            cap == placeholder ||
            looksLikeCaptionInstruction(cap));
    if (needsCaption) {
      cap = await generateCaptionFromApprovedStill(
        post: post,
        stillUrlOverride: keyframe,
      );
    }
    final edited = false;

    // Persiste duração/estilo e usa o plano reconstruído para validar crédito.
    // Persist duration/style and use the rebuilt plan to validate credit spend.
    // AGC: envelope travado 15s (texto 1→2→ambas), independente do UI.
    // AGC: locked 15s envelope (text 1→2→both), independent of UI.
    final resolvedDuration = post.brand == PostBrand.angelsCare
        ? VideoDurationPreset.s15
        : (videoDuration ?? post.creativeBrief.videoDuration);
    // Upload/Reels com JPEG: anima o frame (simples), não recria cena.
    // Upload/Reels with JPEG: animate the frame (simple), do not rebuild scene.
    final resolvedStyle = motionStyle ??
        (repairingBrokenMotion
            ? MotionStyle.simpleFromStill
            : post.creativeBrief.motionStyle);
    final brief = await persistMotionOptions(
      post: post,
      videoDuration: resolvedDuration,
      motionStyle: resolvedStyle,
    );
    final plan = const ImagineArtRouter()
        .decideAndNormalize(
          brand: post.brand,
          format: post.format,
          creativeBrief: brief,
        )
        .plan;

    // Animação simples = tipografia via IA externa (I2V → Veo fallback).
    // Simple animation = typography via external AI (I2V → Veo fallback).
    if (brief.motionStyle == MotionStyle.simpleFromStill &&
        engine != ArtEngine.cursor) {
      final motionPrompt = TextOnlyMotionPrompt.motionFromStillEn(
        brand: post.brand,
        hook: brief.hookOnArt,
        support: brief.supportOnArt,
        durationSec: brief.videoDuration.seconds,
        baseScenePrompt: prompt,
      );
      await _posts.updateFields(post.id, {
        'status': PostStatus.gerando.id,
        'caption': cap,
        'captionSuggested': cap,
        'captionEdited': edited,
        'imagePrompt': prompt,
        'motionPrompt': motionPrompt,
        'artEngine': ArtEngine.imagineArt.id,
        'generationProvider': 'imagineart_text_motion',
        'mediaUrl': null,
        'errorMessage': null,
        'motionErrorCode': null,
        'videoDurationSeconds': brief.videoDuration.seconds,
        'motionStyle': brief.motionStyle.id,
        'engineFallbackNotePt':
            'Motion tipografia (1→2→ambas) via IA externa; Veo se I2V falhar.',
        'imagineArtPlan': plan.toMap(),
        'creativeBrief': brief
            .copyWith(
              audioPlan: AudioPlan.none,
              musicMood: '',
              narrationScript: '',
              useTalkingAvatar: false,
            )
            .toMap(),
      });
      try {
        final callable = _functions.httpsCallable(
          'generatePublisherImagineArt',
          options: HttpsCallableOptions(timeout: const Duration(seconds: 540)),
        );
        final res = await callable.call(<String, dynamic>{'postId': post.id});
        final data = res.data;
        if (data is Map && data['ok'] == true) {
          return;
        }
      } catch (_) {
        // Cai no Veo abaixo.
        // Falls through to Veo below.
      }
      await generateVeoMotion(postId: post.id);
      return;
    }

    // Cursor: libera pedido para o chat gerar e entregar a arte no post.
    // Cursor: releases the request for chat to generate and deliver art to the post.
    if (engine == ArtEngine.cursor) {
      await _posts.updateFields(post.id, {
        'status': PostStatus.aguardandoArteCursor.id,
        'caption': cap,
        'captionSuggested': cap,
        'captionEdited': edited,
        'imagePrompt': prompt,
        'artEngine': ArtEngine.cursor.id,
        'generationProvider': 'cursor_chat',
        'mediaUrl': null,
        'errorMessage': null,
        'videoDurationSeconds': brief.videoDuration.seconds,
        'motionStyle': brief.motionStyle.id,
      });
      return;
    }

    if (engine != ArtEngine.imagineArt) {
      throw ArgumentError('Motor não suportado: ${engine.label}');
    }
    if (!plan.canSpendCredits) {
      final gaps = plan.blockersPt.isEmpty
          ? [
              'Confiança ${plan.confidence.labelPt} — refine cena/objetivo.',
            ]
          : plan.blockersPt;
      throw ArgumentError(
        'Decisão insegura — não gaste crédito ImagineArt:\n${gaps.join('\n')}',
      );
    }

    // Persiste legenda/prompt e chama a CF (gasta crédito ImagineArt).
    // Persists caption/prompt and calls the CF (spends ImagineArt credit).
    await _posts.updateFields(post.id, {
      'status': PostStatus.gerando.id,
      'caption': cap,
      'captionSuggested': cap,
      'captionEdited': edited,
      'imagePrompt': prompt,
      'artEngine': ArtEngine.imagineArt.id,
      'generationProvider': 'imagineart',
      'mediaUrl': null,
      'errorMessage': null,
      'videoDurationSeconds': brief.videoDuration.seconds,
      'motionStyle': brief.motionStyle.id,
      'imagineArtPlan': plan.toMap(),
    });

    try {
      // ImagineArt também pode passar de 60s (Style Reference + Upscale).
      // ImagineArt can also exceed 60s (Style Reference + Upscale).
      final callable = _functions.httpsCallable(
        'generatePublisherImagineArt',
        // I2V + poll + possível Veo inline pode passar de 5 min.
        // I2V + poll + possible inline Veo can exceed 5 min.
        options: HttpsCallableOptions(timeout: const Duration(seconds: 540)),
      );
      final res = await callable.call(<String, dynamic>{'postId': post.id});
      final data = res.data;
      if (data is Map && data['ok'] == true) {
        return;
      }
      // ImagineArt falhou → CF já tentou Veo ou pediu retry Veo no client.
      // ImagineArt failed → CF already tried Veo or asked the client to retry Veo.
      if (data is Map && data['fallbackTo'] == 'vertex_veo') {
        await generateVeoMotion(postId: post.id);
        return;
      }
      if (data is Map && data['fallbackTo'] == 'cursor') {
        final reason = '${data['reasonPt'] ?? veoFailedCursorFallbackPt}';
        throw ArtEngineFallbackException(
          reason,
          toEngine: ArtEngine.cursor,
        );
      }
    } on ArtEngineFallbackException {
      rethrow;
    } on FirebaseFunctionsException catch (e) {
      if (isImagineArtNoCreditError(e) ||
          isImagineArtNoCreditError(e.message ?? e.code)) {
        // Sem saldo na CF → tenta Vertex Veo automaticamente.
        // No credit from CF → try Vertex Veo automatically.
        await _markVeoAutoPending(
          postId: post.id,
          caption: cap,
          captionEdited: edited,
          imagePrompt: prompt,
          brief: brief,
          notePt: imagineArtNoCreditFallbackPt,
        );
        await generateVeoMotion(postId: post.id);
        return;
      }
      await _posts.updateFields(post.id, {
        'status': PostStatus.erroGeracao.id,
        'errorMessage': 'ImagineArt: ${e.message ?? e.code}',
      });
      rethrow;
    } catch (e) {
      if (e is ArtEngineFallbackException) rethrow;
      if (isImagineArtNoCreditError(e)) {
        await _markVeoAutoPending(
          postId: post.id,
          caption: cap,
          captionEdited: edited,
          imagePrompt: prompt,
          brief: brief,
          notePt: imagineArtNoCreditFallbackPt,
        );
        await generateVeoMotion(postId: post.id);
        return;
      }
      await _posts.updateFields(post.id, {
        'status': PostStatus.erroGeracao.id,
        'errorMessage': 'ImagineArt: $e',
      });
      rethrow;
    }
  }

  /// Marca o post para a cadeia automática Vertex Veo.
  /// Marks the post for the automatic Vertex Veo chain.
  Future<void> _markVeoAutoPending({
    required String postId,
    required String caption,
    required bool captionEdited,
    required String imagePrompt,
    required CreativeBrief brief,
    required String notePt,
  }) async {
    await _posts.updateFields(postId, {
      'status': PostStatus.gerando.id,
      'caption': caption,
      'captionEdited': captionEdited,
      'imagePrompt': imagePrompt,
      'artEngine': 'vertex_veo',
      'generationProvider': 'vertex_veo_pending_client',
      'mediaUrl': null,
      'errorMessage': null,
      'engineFallbackNotePt': notePt,
      'videoDurationSeconds': brief.videoDuration.seconds,
      'motionStyle': brief.motionStyle.id,
    });
  }

  /// Motion só na IA externa — Publisher não gera MP4 (nem Veo T2V).
  /// Motion only via external AI — Publisher does not generate MP4 (nor Veo T2V).
  Future<void> generateSilentMotionInPublisher({
    required SocialPost post,
  }) async {
    throw StateError(
      'Motion só na IA externa. Copie o pedido, gere o MP4 fora e anexe aqui.',
    );
    // ignore: dead_code
    if (!post.canGenerateSilentMotionInPublisher) {
      throw StateError(
        'Libere o pedido de motion (Aprovar texto) antes de gerar no Publisher.',
      );
    }
    final brief = post.creativeBrief.copyWith(
      audioPlan: AudioPlan.none,
      musicMood: '',
      narrationScript: '',
      useTalkingAvatar: false,
      motionStyle: MotionStyle.simpleFromStill,
    );
    final motionPrompt = TextOnlyMotionPrompt.motionDirectEn(
      brand: post.brand,
      hook: brief.hookOnArt,
      support: brief.supportOnArt,
      durationSec: brief.videoDuration.seconds <= 0
          ? 15
          : brief.videoDuration.seconds,
      format: post.format,
      sceneEn: brief.scene,
      objectiveEn: brief.objective,
    );
    final prompt = motionPrompt.trim().length >= 80
        ? motionPrompt.trim()
        : post.imagePrompt.trim();
    await _posts.updateFields(post.id, {
      'status': PostStatus.gerando.id,
      'imagePrompt': prompt,
      'motionPrompt': motionPrompt,
      'creativeBrief': brief.toMap(),
      'artEngine': 'vertex_veo',
      'generationProvider': 'vertex_veo_silent_t2v',
      'mediaUrl': null,
      'errorMessage': null,
      'motionErrorCode': null,
      'videoDurationSeconds': brief.videoDuration.seconds <= 0
          ? 15
          : brief.videoDuration.seconds,
      'motionStyle': MotionStyle.simpleFromStill.id,
      'engineFallbackNotePt':
          'Motion mudo no Publisher (Veo T2V) — sem anexo externo.',
    });
    await generateVeoMotion(postId: post.id);
  }

  /// Veo/ffmpeg interno desligado — motion só via IA externa + anexar MP4.
  /// Internal Veo/ffmpeg off — motion only via external AI + attach MP4.
  Future<void> generateVeoMotion({required String postId}) async {
    throw StateError(
      'Geração interna de motion desligada. '
      'Use o prompt MOTION na IA externa e anexe o MP4.',
    );
    // ignore: dead_code
    await _ensureSpeakableNarrationOrThrow(postId);
    final callable = _functions.httpsCallable(
      'generatePublisherVeoMotion',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 540)),
    );
    final res = await callable.call(<String, dynamic>{'postId': postId});
    final data = res.data;
    if (data is Map && data['ok'] == true) {
      return;
    }
    throw StateError(
      'Motion automático não entregou MP4: ${data is Map ? data['error'] ?? data : data}',
    );
  }

  /// Sanitiza narração, assina fecho; se não der para falar, bloqueia.
  /// Sanitizes narration, adds sign-off; if unspeakable, blocks.
  Future<void> _ensureSpeakableNarrationOrThrow(String postId) async {
    final post = await _posts.getById(postId);
    if (post == null) return;
    final brief = post.creativeBrief;
    final raw = brief.narrationScript;
    final needs = brief.audioPlan.needsNarration ||
        raw.trim().isNotEmpty ||
        SpokenNarration.hasForbidden(raw);
    if (!needs) return;
    if (SpokenNarration.hasForbidden(raw) &&
        SpokenNarration.sanitize(raw).length < 12 &&
        brief.audioPlan.needsNarration) {
      throw StateError(SpokenNarration.blockReasonPt(raw));
    }
    final signed = SpokenNarration.ensureSigned(raw, post.brand);
    if (brief.audioPlan.needsNarration && signed.length < 12) {
      throw StateError(SpokenNarration.blockReasonPt(raw));
    }
    if (signed != raw.trim()) {
      await _posts.updateFields(postId, {
        'creativeBrief': brief.copyWith(narrationScript: signed).toMap(),
      });
    }
  }

  /// Auto-Veo desligado — motion só IA externa + anexar MP4.
  /// Auto-Veo off — motion only via external AI + attach MP4.
  Future<bool> maybeAutoResumeVeoMotion(SocialPost post) async {
    assert(() {
      post;
      return true;
    }());
    return false;
  }

  /// Entrega a arte gerada no Cursor e manda o post para aprovação.
  /// Delivers art generated in Cursor and sends the post to approval.
  Future<void> deliverCursorArt({
    required SocialPost post,
    required String mediaUrl,
    String? caption,
    String? imagePrompt,
  }) async {
    if (post.status != PostStatus.aguardandoArteCursor ||
        post.artEngine != ArtEngine.cursor) {
      throw StateError(
        'Entregue arte Cursor só com status “Aguardando arte Cursor”.',
      );
    }
    final url = mediaUrl.trim();
    if (url.isEmpty) {
      throw ArgumentError('Informe a URL/arquivo da arte.');
    }
    final cap = (caption ?? post.caption).trim();
    final prompt = (imagePrompt ?? post.imagePrompt).trim();
    await _posts.updateFields(post.id, {
      'status': PostStatus.pendente.id,
      'mediaUrl': url,
      'caption': cap.isEmpty ? post.caption : cap,
      'imagePrompt': prompt.isEmpty ? post.imagePrompt : prompt,
      'artEngine': ArtEngine.cursor.id,
      'generationProvider': 'cursor_chat',
      'errorMessage': null,
    });
  }

  /// Compat: mesmo que [deliverCursorArt].
  /// Compat: same as [deliverCursorArt].
  Future<void> attachCursorArt({
    required SocialPost post,
    required String mediaUrl,
    String? caption,
    String? imagePrompt,
  }) =>
      deliverCursorArt(
        post: post,
        mediaUrl: mediaUrl,
        caption: caption,
        imagePrompt: imagePrompt,
      );

  /// Anexa MP4/WebM/MOV já gerado/validado na IA externa → pendente (publicar).
  /// Attaches MP4/WebM/MOV already made/validated on external AI → pending (publish).
  ///
  /// [themeKey] = tema da lista embutida; [themeUrl] = WAV enviado (Storage).
  /// [themeKey] = built-in list theme; [themeUrl] = uploaded WAV (Storage).
  Future<void> attachMotionBytes({
    required SocialPost post,
    required Uint8List bytes,
    required String fileName,
    String? themeKey,
    String? themeUrl,
    String? themeLabelPt,
  }) async {
    final motionGate = gateAttachMotion(post);
    if (motionGate != null) throw StateError(motionGate);
    final bytesGate = gateMotionBytes(
      bytesEmpty: bytes.isEmpty,
      fileName: fileName,
      format: post.format,
    );
    if (bytesGate != null) throw ArgumentError(bytesGate);
    final name = fileName.trim().isEmpty ? 'motion.mp4' : fileName.trim();
    // Vídeo não cabe em data-URL no Firestore — só Storage.
    // Video does not fit a Firestore data-URL — Storage only.
    final silentUrl = await _media.uploadBytes(
      bytes: bytes,
      fileName: name,
      contentType: motionContentTypeForFileName(name),
    );
    // Cola o tema escolhido (lista ou WAV) no MP4 mudo via CF + ffmpeg.
    // Lays the chosen theme (list or WAV) onto the silent MP4 via CF + ffmpeg.
    var url = silentUrl;
    String? themeMuxNote;
    final label = (themeLabelPt ?? '').trim().isNotEmpty
        ? themeLabelPt!.trim()
        : 'Tema oficial';
    final key = (themeKey ?? '').trim().isNotEmpty
        ? themeKey!.trim()
        : 'gadget_apps_posts_theme.wav';
    final customThemeUrl = (themeUrl ?? '').trim();
    try {
      final callable = _functions.httpsCallable(
        'generatePublisherMuxMotionTheme',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 280)),
      );
      final payload = <String, dynamic>{
        'postId': post.id,
        'mediaUrl': silentUrl,
        'themeKey': key,
      };
      if (customThemeUrl.isNotEmpty) {
        payload['themeUrl'] = customThemeUrl;
      }
      final result = await callable.call(payload);
      final data = result.data;
      if (data is Map) {
        final muxed = '${data['mediaUrl'] ?? ''}'.trim();
        if (muxed.isNotEmpty && SocialPost.looksLikeVideoUrl(muxed)) {
          url = muxed;
          themeMuxNote =
              '$label mixado no MP4 (fade in/out, duração do vídeo).';
        }
      }
    } catch (e) {
      themeMuxNote =
          'MP4 anexado mudo — mix do tema falhou: $e. '
          'Anexe de novo ou mixe depois.';
    }
    final previous = (post.mediaUrl ?? '').trim();
    if (previous.isNotEmpty &&
        previous != url &&
        SocialPost.looksLikeVideoUrl(previous)) {
      await _media.deleteOwnedUrl(previous);
    }
    if (url != silentUrl) {
      await _media.deleteOwnedUrl(silentUrl);
    }
    final fields = attachMotionSuccessFields(mediaUrl: url);
    if (themeMuxNote != null) {
      fields['engineFallbackNotePt'] = themeMuxNote;
      fields['generationProvider'] = url == silentUrl
          ? 'motion→external_attach_silent'
          : 'motion→external_attach+theme_mux';
    }
    // Sem still: se a legenda ainda é placeholder, usa gancho do brief.
    // No still: if caption is still a placeholder, use brief hook.
    final cap = (post.caption).trim();
    if (isCaptionPlaceholder(cap) || cap.length < 40) {
      final hook = post.creativeBrief.hookOnArt.trim();
      final support = post.creativeBrief.supportOnArt.trim();
      final seed = [
        if (hook.isNotEmpty) hook,
        if (support.isNotEmpty) support,
        'Angel\'s Care — cuidado com presença.',
        '',
        '#AngelsCare #CuidadoComCarinho',
      ].join('\n');
      final bankSeed = DateTime.now().microsecondsSinceEpoch;
      if (post.brand == PostBrand.angelsCare) {
        try {
          final bank = AngelsCareCaptionBank.pickAligned(
            brief: post.creativeBrief,
            seed: bankSeed,
          );
          fields['caption'] = bank;
          fields['captionSuggested'] = bank;
          fields['captionEdited'] = false;
        } catch (_) {
          fields['caption'] = seed;
          fields['captionSuggested'] = seed;
          fields['captionEdited'] = false;
        }
      } else if (post.brand == PostBrand.gadgetApps) {
        final bank = GadgetAppsCaptionBank.pick(seed: bankSeed);
        fields['caption'] = bank;
        fields['captionSuggested'] = bank;
        fields['captionEdited'] = false;
      } else if (post.brand == PostBrand.diariaSegura) {
        final bank = DiariaSeguraCaptionBank.pick(seed: bankSeed);
        fields['caption'] = bank;
        fields['captionSuggested'] = bank;
        fields['captionEdited'] = false;
      } else {
        fields['caption'] = seed;
        fields['captionSuggested'] = seed;
        fields['captionEdited'] = false;
      }
    }
    await _posts.updateFields(post.id, fields);
  }

  /// Volta o item Cursor (still ou arte) para revisão da proposta.
  /// Returns a Cursor item (still or art) to proposal review.
  Future<void> reopenPromptReview(SocialPost post) async {
    final gate = gateReopenPromptReview(post);
    if (gate != null) throw StateError(gate);
    await _posts.updateFields(post.id, {
      'status': PostStatus.revisaoPrompt.id,
      'errorMessage': null,
      'agendarEm': null,
      'statusPublishQueued': false,
      'approvedAt': null,
      'approvedByUid': null,
    });
  }

  /// Navega para uma etapa já liberada (bullets do wizard).
  /// Navigates to an already unlocked stage (wizard bullets).
  Future<void> goToWizardStep({
    required SocialPost post,
    required PostFlowStep target,
  }) async {
    final wizardGate = gateGoToWizardStep(post: post, target: target);
    if (wizardGate != null) throw StateError(wizardGate);
    final reached = PostFlowStep.fromPost(post);
    if (target == reached) return;

    switch (target) {
      case PostFlowStep.pedido:
        // Pedido é a tela /solicitar — o UI faz o push.
        // Request is the /solicitar screen — UI performs the push.
        return;
      case PostFlowStep.texto:
        await reopenPromptReview(post);
        return;
      case PostFlowStep.arte:
        final hasStill = post.motionKeyframeUrl.isNotEmpty;
        await _posts.updateFields(post.id, {
          'status': wizardArteStatusFor(post).id,
          'errorMessage': null,
          'agendarEm': null,
          'statusPublishQueued': false,
          'approvedAt': null,
          'approvedByUid': null,
          // Motion: limpa media falsa para revalidar/gerar vídeo.
          // Motion: clear fake media to revalidate/generate video.
          if (post.isMotionPiece && hasStill) 'mediaUrl': null,
        });
        return;
      case PostFlowStep.publicar:
        return;
    }
  }

  /// Still foi aprovado/agendado no lugar do vídeo — volta para gerar motion.
  /// Still was approved/scheduled instead of the video — return to generate motion.
  Future<void> reopenMistakenStillForMotion(SocialPost post) async {
    final gate = gateReopenMistakenStillForMotion(post);
    if (gate != null) throw StateError(gate);
    final still = (post.stillUrl ?? post.mediaUrl ?? '').trim();
    final brief = post.creativeBrief
        .copyWith(pieceKind: PieceKind.motionVideo)
        .normalizedFor(post.brand);
    final decision = const ImagineArtRouter().decideAndNormalize(
      brand: post.brand,
      format: post.format,
      creativeBrief: brief,
    );
    await _posts.updateFields(post.id, {
      'status': PostStatus.revisaoStill.id,
      'mediaUrl': null,
      'stillUrl': still,
      'artEngine': null,
      'generationProvider': 'still→cursor_chat',
      'agendarEm': null,
      'statusPublishQueued': false,
      'approvedAt': null,
      'approvedByUid': null,
      'publishNote':
          'Reaberto: still não conta como vídeo. Escolha o motor da cena final.',
      'errorMessage': null,
      'creativeBrief': decision.brief.toMap(),
      'imagineArtPlan': decision.plan.toMap(),
    });
  }

  Future<void> setArtEngine(String postId, ArtEngine engine) {
    return _posts.updateFields(postId, {'artEngine': engine.id});
  }

  Future<String> requestUploadWithSuggestedCaption({
    required PostBrand brand,
    required PostFormat format,
    required List<PostChannel> channels,
    required String briefing,
    required CreativeBrief creativeBrief,
    required String mediaUrl,
    bool fromWeeklyGrid = false,
    DateTime? gridScheduleAt,
  }) async {
    final brief = creativeBrief.normalizedFor(brand);
    final pack = _buildTextPack(
      brand: brand,
      format: format,
      briefing: briefing,
      creativeBrief: brief,
      allowIncomplete: true,
    );
    final url = mediaUrl.trim();
    // Reels/motion com imagem: vira still/keyframe — I2V gera o MP4 depois.
    // Reels/motion with image: becomes still/keyframe — I2V makes the MP4 later.
    final motionNeedsI2V = (brief.pieceKind == PieceKind.motionVideo ||
            format == PostFormat.reels) &&
        url.isNotEmpty &&
        !SocialPost.looksLikeVideoUrl(url);
    // Upload com arte: legenda do banco (nunca placeholder).
    // Upload with art: bank caption (never placeholder).
    final caption = _bankCaptionFor(brand: brand, brief: brief);
    // Motion + still: revisaoStill (não pendente) — libera CTA e I2V.
    // Motion + still: revisaoStill (not pending) — unlocks CTA and I2V.
    return _posts.createRequest(
      brand: brand,
      format: format,
      channels: channels,
      briefing: briefing,
      creativeBrief: motionNeedsI2V
          ? brief.copyWith(motionStyle: MotionStyle.simpleFromStill)
          : brief,
      artEngine: ArtEngine.imagineArt,
      origin: PostOrigin.upload,
      initialStatus:
          motionNeedsI2V ? PostStatus.revisaoStill : PostStatus.pendente,
      mediaUrl: motionNeedsI2V ? null : url,
      stillUrl: motionNeedsI2V ? url : null,
      caption: caption,
      captionSuggested: caption,
      imagePrompt: pack.imagePrompt,
      imagineArtPlan: pack.imagineArtPlan,
      fromWeeklyGrid: fromWeeklyGrid,
      gridScheduleAt: gridScheduleAt,
    );
  }

  /// Melhoria: avança a IA de texto e remonta proposta (sem gastar arte).
  /// Improvement: advances the text AI and rebuilds the proposal (no art spend).
  Future<void> requestImprovement({
    required SocialPost post,
    required String instructions,
  }) async {
    if (!post.canImprove) {
      throw StateError(
        'Teto de ${SocialPost.maxImprovements} melhorias atingido neste item.',
      );
    }
    final trimmed = instructions.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Descreva o que deve ser melhorado.');
    }

    // Arte descartada na melhoria também sai do Storage.
    // Art discarded on improvement also leaves Storage.
    await _media.deleteOwnedUrl(post.mediaUrl);
    await _posts.updateFields(post.id, {
      'status': PostStatus.gerando.id,
      'lastImprovementAsk': trimmed,
      'origin': PostOrigin.iaMelhoria.id,
      'improvementCount': post.improvementCount + 1,
      'mediaUrl': null,
      'errorMessage': null,
    });

    try {
      // Troca de IA a cada melhoria (automático).
      // Switches AI on every improvement (automatic).
      await _callTextProposal(
        postId: post.id,
        advance: true,
        feedback: trimmed,
      );
    } catch (e) {
      await _posts.updateFields(post.id, {
        'status': PostStatus.erroGeracao.id,
        'improvementCount': post.improvementCount,
        'errorMessage': 'Falha na melhoria (texto): $e',
      });
      rethrow;
    }
  }

  /// Reprova, apaga mídia do Storage, avança IA de texto e remonta proposta.
  /// Rejects, deletes Storage media, advances text AI and rebuilds proposal.
  Future<void> rejectAndRotateTextEngine({
    required SocialPost post,
    required String reason,
  }) async {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Motivo de reprovação é obrigatório.');
    }
    // Remove still/arte reprovados do bucket (evita custo de órfãos).
    // Remove rejected still/art from the bucket (avoids orphan storage cost).
    await _media.deleteOwnedUrls([post.stillUrl, post.mediaUrl]);
    await _posts.updateFields(post.id, {
      'status': PostStatus.gerando.id,
      'rejectReason': trimmed,
      'mediaUrl': null,
      'stillUrl': null,
      'stillEngine': null,
      'errorMessage': null,
    });
    try {
      await _callTextProposal(
        postId: post.id,
        advance: true,
        feedback: 'Reprovado: $trimmed',
      );
    } catch (e) {
      await _posts.updateFields(post.id, {
        'status': PostStatus.erroGeracao.id,
        'errorMessage': 'Falha ao rotacionar IA após reprovar: $e',
      });
      rethrow;
    }
  }

  Future<void> retryGeneration(SocialPost post) async {
    // Sempre remonta via CF de texto (Gemini atual) — não só limpa o erro velho.
    // Always rebuild via text CF (current Gemini) — do not only clear the old error.
    await _posts.updateFields(post.id, {
      'status': PostStatus.gerando.id,
      'errorMessage': null,
    });
    try {
      await _callTextProposal(
        postId: post.id,
        advance: false,
        feedback: post.rejectReason,
      );
    } catch (e) {
      await _posts.updateFields(post.id, {
        'status': PostStatus.erroGeracao.id,
        'errorMessage': 'Falha no retry de texto: $e',
      });
      rethrow;
    }
  }

  _GenPack _buildTextPack({
    required PostBrand brand,
    required PostFormat format,
    required String briefing,
    required CreativeBrief creativeBrief,
    bool allowIncomplete = false,
  }) {
    final caption = _captionFor(brand, format, briefing, creativeBrief);
    if (allowIncomplete && !creativeBrief.isCompleteFor(brand)) {
    return _GenPack(
      caption: caption,
      imagePrompt:
          'Upload com brief incompleto. Marca ${brand.label}, formato ${format.label}. '
          'Briefing: ${briefing.isEmpty ? "—" : briefing}',
      motionPrompt: '',
      imagineArtPlan: const ImagineArtPlan(
        steps: [],
        summaryPt: 'Upload manual — sem pipeline ImagineArt.',
        creditWarningPt: 'Sem gasto ImagineArt neste item.',
      ),
      brief: creativeBrief.normalizedFor(brand),
    );
    }
    final built = _promptBuilder.buildWithPlan(
      brand: brand,
      format: format,
      briefing: briefing,
      creativeBrief: creativeBrief,
    );
    return _GenPack(
      caption: caption,
      imagePrompt: built.prompt,
      motionPrompt: built.motionPrompt,
      imagineArtPlan: built.plan,
      brief: built.brief,
    );
  }

  /// Placeholder de legenda no Passo 1 (final só após still aprovado).
  /// Caption placeholder in Step 1 (final only after approved still).
  String _captionFor(
    PostBrand brand,
    PostFormat format,
    String briefing,
    CreativeBrief creativeBrief,
  ) {
    return captionPendingStillPlaceholder(brand.label);
  }

  /// Dispara o tick do worker de publicação (dryRun ou Graph).
  /// Triggers the publish-worker tick (dryRun or Graph).
  Future<Map<String, dynamic>> runPublishTick() async {
    final callable = _functions.httpsCallable(
      'runPublisherPublishTick',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 120)),
    );
    final res = await callable.call(<String, dynamic>{});
    final data = res.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return {'raw': data};
  }

  /// Reenfileira post com erro de publicação e tenta de novo.
  /// Requeues a publish-error post and retries.
  Future<Map<String, dynamic>> retryPublish(String postId) async {
    final callable = _functions.httpsCallable(
      'retryPublisherPublish',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 120)),
    );
    final res = await callable.call(<String, dynamic>{'postId': postId});
    final data = res.data;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return {'raw': data};
  }
}

class _GenPack {
  _GenPack({
    required this.caption,
    required this.imagePrompt,
    required this.imagineArtPlan,
    required this.brief,
    this.motionPrompt = '',
  });

  final String caption;
  final String imagePrompt;
  final String motionPrompt;
  final ImagineArtPlan imagineArtPlan;
  final CreativeBrief brief;
}
