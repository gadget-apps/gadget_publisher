import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:image/image.dart' as img;

import '../../queue/data/social_posts_repository.dart';
import '../../queue/domain/art_engine.dart';
import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/posting_schedule_policy.dart';
import '../../queue/domain/social_post.dart';
import '../../queue/domain/text_engine.dart';
import '../domain/gadget_apps_caption_bank.dart';
import '../domain/image_prompt_builder.dart';
import '../domain/imagineart_catalog.dart';
import '../domain/imagineart_credit.dart';
import '../domain/imagineart_router.dart';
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
      channels: PostingSchedulePolicy.normalizeChannels(channels),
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
    });

    try {
      await _callTextProposal(postId: id, advance: false);
    } catch (e) {
      // Pack local já veio do ImagePromptBuilder (kit + brief) — abre revisão
      // em vez de travar o operador em erro eterno se a CF de texto cair.
      // Local pack already comes from ImagePromptBuilder (kit + brief) — open
      // review instead of trapping the operator in endless CF text errors.
      if (pack.imagePrompt.trim().length >= 80 &&
          pack.caption.trim().length >= 20) {
        // Kit local é caminho válido de revisão — sem banner vermelho de falha.
        // Local kit is a valid review path — no red failure banner.
        await _posts.updateFields(id, {
          'status': PostStatus.revisaoPrompt.id,
          'caption': pack.caption,
          'captionSuggested': pack.caption,
          'imagePrompt': pack.imagePrompt,
          'imagineArtPlan': pack.imagineArtPlan.toMap(),
          'generationProvider': 'text_local_kit',
          'textEngine': TextEngine.gemini.id,
          'errorMessage': null,
          'lastTextNotesPt':
              'Proposta do kit local (CF remota falhou: $e). Revise legenda/prompt.',
        });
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

    return id;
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
    await callable.call(<String, dynamic>{
      'postId': postId,
      'advance': advance,
      if (feedback != null && feedback.trim().isNotEmpty)
        'feedback': feedback.trim(),
    });
  }

  /// Aprova o texto/prompt e libera still fora do app (Cursor chat; sem CF).
  /// Approves text/prompt and releases still outside the app (Cursor chat; no CF).
  Future<void> confirmStillGeneration({
    required SocialPost post,
    required String caption,
    required String imagePrompt,
  }) async {
    final prompt = imagePrompt.trim();
    if (prompt.length < 80) {
      throw ArgumentError(
        'Prompt curto demais. Detalhe cena, paleta, texto na arte e proibições.',
      );
    }
    if (post.status != PostStatus.revisaoPrompt &&
        post.status != PostStatus.erroGeracao) {
      throw StateError(
        'Libere o still só após revisar o prompt (status: ${post.status.id}).',
      );
    }
    final edited = caption.trim() != post.captionSuggested.trim();
    // Still antigo sai do Storage ao liberar novo handoff.
    // Old still leaves Storage when releasing a new handoff.
    await _media.deleteOwnedUrl(post.stillUrl);
    await _posts.updateFields(post.id, {
      'status': PostStatus.aguardandoStillCursor.id,
      'caption': caption,
      'captionEdited': edited,
      'imagePrompt': prompt,
      'stillUrl': null,
      'stillEngine': null,
      'generationProvider': 'still→cursor_chat',
      'errorMessage': null,
      // Pacote móvel em Envio_IA\{postId} (prepare-post-package.ps1).
      // Movable package at Envio_IA\{postId} (prepare-post-package.ps1).
      'packageFolderHint':
          r'G:\Meu Drive\GadgetApps\Marketing\Posts Redes Sociais\Envio_IA',
    });
  }

  /// Anexa o still gerado fora do app e abre a revisão (ou troca o arquivo).
  /// Attaches the still generated outside the app and opens review (or replaces the file).
  Future<void> deliverCursorStill({
    required SocialPost post,
    required String stillUrl,
    Uint8List? stillBytes,
    String stillMime = 'image/jpeg',
  }) async {
    final mayAttach = post.status == PostStatus.aguardandoStillCursor;
    final mayReplace = post.canReplaceAttachedStill;
    if (!mayAttach && !mayReplace) {
      throw StateError(
        'Anexe ou troque still só em “Aguardando still Cursor” '
        'ou na revisão do still.',
      );
    }
    final url = stillUrl.trim();
    if (url.isEmpty) {
      throw ArgumentError('Informe a URL/arquivo do still.');
    }
    final previous = (post.stillUrl ?? '').trim();
    if (previous.isNotEmpty && previous != url) {
      await _media.deleteOwnedUrl(previous);
    }
    await _posts.updateFields(post.id, {
      'status': PostStatus.revisaoStill.id,
      'stillUrl': url,
      'stillEngine': 'cursor_chat',
      'generationProvider': 'still→cursor_chat',
      'errorMessage': null,
    });
    // Legenda alinhada à cena do still (CF multimodal ou Firebase AI no cliente).
    // Caption aligned to the still scene (multimodal CF or client Firebase AI).
    await refreshCaptionFromStill(
      post: post,
      stillBytes: stillBytes,
      stillMime: stillMime,
    );
  }

  /// Atualiza a legenda lendo o still anexado + brief (não mexe no prompt de arte).
  /// Updates the caption by reading the attached still + brief (art prompt untouched).
  Future<void> refreshCaptionFromStill({
    required SocialPost post,
    Uint8List? stillBytes,
    String stillMime = 'image/jpeg',
  }) async {
    final callable = _functions.httpsCallable(
      'generatePublisherCaptionFromStill',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 180)),
    );
    try {
      await callable.call(<String, dynamic>{'postId': post.id});
      return;
    } catch (_) {
      // CF pode estar sem deploy (billing) — tenta Firebase AI no cliente.
      // CF may be undeployed (billing) — try Firebase AI on the client.
    }

    try {
      final bytes = stillBytes ?? await _resolveStillBytes(post.stillUrl);
      final caption = await _captionFromStillViaFirebaseAi(
        post: post,
        stillBytes: bytes,
        stillMime: stillMime,
      );
      await _posts.updateFields(post.id, {
        'caption': caption,
        'captionSuggested': caption,
        'captionEdited': false,
        'textEngine': TextEngine.gemini.id,
        'generationProvider': 'caption→still→firebase_ai',
        'lastTextNotesPt':
            'Legenda atualizada a partir do still (Firebase AI no cliente).',
        'errorMessage': null,
      });
    } catch (e) {
      // Soft-fail: still permanece; legenda anterior fica com nota.
      // Soft-fail: still stays; previous caption remains with a note.
      await _posts.updateFields(post.id, {
        'lastTextNotesPt':
            'Still anexado. Legenda pelo still falhou (mantida a anterior): $e',
      });
    }
  }

  Future<Uint8List> _resolveStillBytes(String? stillUrl) async {
    final url = (stillUrl ?? '').trim();
    if (url.isEmpty) {
      throw StateError('stillUrl ausente para legenda.');
    }
    return _media.downloadBytes(url);
  }

  /// Gemini multimodal no app: lê bytes do still + brief → legenda PT-BR.
  /// On-device Gemini multimodal: reads still bytes + brief → PT-BR caption.
  Future<String> _captionFromStillViaFirebaseAi({
    required SocialPost post,
    required Uint8List stillBytes,
    required String stillMime,
  }) async {
    if (stillBytes.isEmpty) {
      throw StateError('Bytes do still vazios.');
    }
    final brief = post.creativeBrief;
    final prompt = [
      'You are the Gadget Publisher social copywriter.',
      'TASK: write a READY-TO-POST PT-BR caption that matches the ATTACHED STILL',
      'image and the brand brief. Look at the image first.',
      'GOLDEN RULE: never mix Angel\'s Care, Gadget Apps, DiáriaSegura.',
      'Brand: ${post.brand.id} (${post.brand.label})',
      'Format: ${post.format.id}',
      'Briefing: ${post.briefing}',
      'hookOnArt: ${brief.hookOnArt}',
      'supportOnArt: ${brief.supportOnArt}',
      'narrationScript: ${brief.narrationScript}',
      'objective: ${brief.objective}',
      if (post.brand == PostBrand.angelsCare)
        'EDITORIAL: caregiving tip — practical, warm how-to (routine, safety, affection). '
            'Useful tip first; brand second. Hashtags #AngelsCare #CuidadoComCarinho',
      if (post.brand == PostBrand.diariaSegura)
        'EDITORIAL: cleaning curiosity first; brand second. '
            'Hashtags #DiariaSegura #Diarista',
      if (post.brand == PostBrand.gadgetApps)
        'EDITORIAL: B2B affirmation matching GAT-01…08 structure; '
            'CTA https://gadgetapps-portal.web.app/ ; '
            '#GadgetApps #InteligenciaArtificial #TransformacaoDigital',
      'Return ONLY JSON: {"caption":"...","notesPt":"..."}',
      'FORBIDDEN: vague filler like "uma dica simples pode tornar o cuidado"; '
          'generation instructions; dumping objective as caption.',
    ].join('\n');

    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-2.0-flash',
      generationConfig: GenerationConfig(
        temperature: 0.6,
        maxOutputTokens: 2048,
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
    Map<String, dynamic> parsed;
    try {
      final start = raw.indexOf('{');
      final end = raw.lastIndexOf('}');
      parsed = jsonDecode(raw.substring(start, end + 1)) as Map<String, dynamic>;
    } catch (_) {
      throw StateError('Firebase AI devolveu JSON inválido.');
    }
    final caption = '${parsed['caption'] ?? ''}'.trim();
    if (caption.length < 20 || _looksLikeCaptionInstruction(caption)) {
      throw StateError('Firebase AI devolveu legenda inválida.');
    }
    return caption;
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
          await deliverCursorStill(
            post: post,
            stillUrl: url,
            stillBytes: prepared.bytes,
            stillMime: prepared.contentType,
          );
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
      await deliverCursorStill(
        post: post,
        stillUrl: url,
        stillBytes: fallback.bytes,
        stillMime: fallback.contentType,
      );
      return;
    }
    await deliverCursorStill(
      post: post,
      stillUrl: url,
      stillBytes: prepared.bytes,
      stillMime: prepared.contentType,
    );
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

  /// Estático: still aprovado vira a arte final (sem ImagineArt).
  /// Static: approved still becomes final art (no ImagineArt).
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
    final edited = caption.trim() != post.captionSuggested.trim();
    await _posts.updateFields(post.id, {
      'status': PostStatus.pendente.id,
      'caption': caption,
      'captionEdited': edited,
      'mediaUrl': still,
      'stillUrl': still,
      'artEngine': ArtEngine.cursor.id,
      'generationProvider': 'still_as_final_static',
      'errorMessage': null,
    });
  }

  /// Estático → motion simples: flip brief + plano I2V/SFX (still permanece).
  /// Static → simple motion: flip brief + I2V/SFX plan (still stays).
  Future<void> enableSimpleStillAnimation({
    required SocialPost post,
    VideoDurationPreset duration = VideoDurationPreset.s5,
  }) async {
    if (!post.canAnimateStillSimple) {
      throw StateError(
        'Animação simples só a partir de still em peça estática revisável.',
      );
    }
    final brief = post.creativeBrief
        .asSimpleStillAnimation(duration: duration)
        .normalizedFor(post.brand);
    final decision = const ImagineArtRouter().decideAndNormalize(
      brand: post.brand,
      format: post.format,
      creativeBrief: brief,
    );
    if (decision.plan.blockersPt.isNotEmpty) {
      throw ArgumentError(decision.plan.blockersPt.join('\n'));
    }
    final pack = _promptBuilder.buildWithPlan(
      brand: post.brand,
      format: post.format,
      briefing: post.briefing,
      creativeBrief: decision.brief,
    );
    await _posts.updateFields(post.id, {
      'creativeBrief': pack.brief.toMap(),
      'imagineArtPlan': pack.plan.toMap(),
      'imagePrompt': pack.prompt,
      'errorMessage': null,
    });
  }

  /// Atualiza duração/estilo de motion e reconstrói o plano ImagineArt.
  /// Updates motion duration/style and rebuilds the ImagineArt plan.
  Future<CreativeBrief> persistMotionOptions({
    required SocialPost post,
    required VideoDurationPreset videoDuration,
    required MotionStyle motionStyle,
  }) async {
    var brief = post.creativeBrief.copyWith(
      pieceKind: PieceKind.motionVideo,
      videoDuration: videoDuration,
      motionStyle: motionStyle,
      audioPlan: motionStyle == MotionStyle.simpleFromStill
          ? AudioPlan.musicOnly
          : post.creativeBrief.audioPlan,
      musicMood: motionStyle == MotionStyle.simpleFromStill &&
              post.creativeBrief.musicMood.trim().isEmpty
          ? 'SFX curto, digital, sem letra, fade rápido'
          : post.creativeBrief.musicMood,
      useTalkingAvatar: motionStyle == MotionStyle.simpleFromStill
          ? false
          : post.creativeBrief.useTalkingAvatar,
    );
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

  /// Motion: após still, escolhe motor da cena final (ImagineArt API ou Cursor).
  /// Motion: after still, choose final-scene engine (ImagineArt API or Cursor).
  Future<void> confirmArtGeneration({
    required SocialPost post,
    required String caption,
    required String imagePrompt,
    ArtEngine? artEngine,
    VideoDurationPreset? videoDuration,
    MotionStyle? motionStyle,
  }) async {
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
    if (post.status != PostStatus.revisaoStill &&
        post.status != PostStatus.aguardandoArteCursor &&
        post.status != PostStatus.erroGeracao) {
      throw StateError(
        'Escolha a cena final só depois de revisar o still '
        '(status: ${post.status.id}).',
      );
    }
    // Still pode ter sido pulado (ex.: cota Gemini imagem) — ImagineArt usa kit refs.
    // Still may have been skipped (e.g. Gemini image quota) — ImagineArt uses kit refs.
    final stillSkipped = post.stillEngine == 'skipped_quota' ||
        post.stillEngine == 'skipped_timeout' ||
        (post.stillEngine ?? '').startsWith('skipped');
    if ((post.stillUrl ?? '').trim().isEmpty &&
        !stillSkipped &&
        post.status != PostStatus.aguardandoArteCursor) {
      throw StateError('Still obrigatório antes do motor final.');
    }
    if (!engine.available) {
      throw ArgumentError('${engine.label} ainda não está ligado nesta build.');
    }

    final edited = caption.trim() != post.captionSuggested.trim();

    // Persiste duração/estilo e usa o plano reconstruído para validar crédito.
    // Persist duration/style and use the rebuilt plan to validate credit spend.
    final resolvedDuration =
        videoDuration ?? post.creativeBrief.videoDuration;
    final resolvedStyle = motionStyle ?? post.creativeBrief.motionStyle;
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

    // Cursor: libera pedido para o chat gerar e entregar a arte no post.
    // Cursor: releases the request for chat to generate and deliver art to the post.
    if (engine == ArtEngine.cursor) {
      await _posts.updateFields(post.id, {
        'status': PostStatus.aguardandoArteCursor.id,
        'caption': caption,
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
      'caption': caption,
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
        options: HttpsCallableOptions(timeout: const Duration(seconds: 300)),
      );
      final res = await callable.call(<String, dynamic>{'postId': post.id});
      final data = res.data;
      if (data is Map && data['fallbackTo'] == 'cursor') {
        final reason = '${data['reasonPt'] ?? imagineArtNoCreditFallbackPt}';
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
        await _fallbackImagineArtNoCreditToCursor(
          postId: post.id,
          caption: caption,
          captionEdited: edited,
          imagePrompt: prompt,
          brief: brief,
        );
        throw ArtEngineFallbackException(
          imagineArtNoCreditFallbackPt,
          toEngine: ArtEngine.cursor,
        );
      }
      await _posts.updateFields(post.id, {
        'status': PostStatus.erroGeracao.id,
        'errorMessage': 'ImagineArt: ${e.message ?? e.code}',
      });
      rethrow;
    } catch (e) {
      if (e is ArtEngineFallbackException) rethrow;
      if (isImagineArtNoCreditError(e)) {
        await _fallbackImagineArtNoCreditToCursor(
          postId: post.id,
          caption: caption,
          captionEdited: edited,
          imagePrompt: prompt,
          brief: brief,
        );
        throw ArtEngineFallbackException(
          imagineArtNoCreditFallbackPt,
          toEngine: ArtEngine.cursor,
        );
      }
      await _posts.updateFields(post.id, {
        'status': PostStatus.erroGeracao.id,
        'errorMessage': 'ImagineArt: $e',
      });
      rethrow;
    }
  }

  /// ImagineArt sem saldo → Cursor (próximo motor disponível).
  /// ImagineArt no credit → Cursor (next available engine).
  Future<void> _fallbackImagineArtNoCreditToCursor({
    required String postId,
    required String caption,
    required bool captionEdited,
    required String imagePrompt,
    required CreativeBrief brief,
  }) async {
    await _posts.updateFields(postId, {
      'status': PostStatus.aguardandoArteCursor.id,
      'caption': caption,
      'captionEdited': captionEdited,
      'imagePrompt': imagePrompt,
      'artEngine': ArtEngine.cursor.id,
      'generationProvider': 'cursor_chat_fallback_no_credits',
      'mediaUrl': null,
      'errorMessage': null,
      'engineFallbackNotePt': imagineArtNoCreditFallbackPt,
      'videoDurationSeconds': brief.videoDuration.seconds,
      'motionStyle': brief.motionStyle.id,
    });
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

  /// Volta o item Cursor (still ou arte) para revisão da proposta.
  /// Returns a Cursor item (still or art) to proposal review.
  Future<void> reopenPromptReview(SocialPost post) async {
    if (post.status != PostStatus.aguardandoArteCursor &&
        post.status != PostStatus.aguardandoStillCursor) {
      throw StateError(
        'Só itens aguardando still/arte Cursor voltam à revisão.',
      );
    }
    await _posts.updateFields(post.id, {
      'status': PostStatus.revisaoPrompt.id,
      'errorMessage': null,
    });
  }

  /// Still foi aprovado/agendado no lugar do vídeo — volta para gerar motion.
  /// Still was approved/scheduled instead of the video — return to generate motion.
  Future<void> reopenMistakenStillForMotion(SocialPost post) async {
    if (!post.canReopenMistakenStillAsMotion) {
      throw StateError(
        'Só reabre quando o still foi usado no lugar do vídeo '
        '(pendente/aprovado, ainda não publicado).',
      );
    }
    final still = (post.stillUrl ?? post.mediaUrl ?? '').trim();
    if (still.isEmpty) {
      throw StateError('Still ausente — não dá para reabrir motion.');
    }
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
    return _posts.createRequest(
      brand: brand,
      format: format,
      channels: channels,
      briefing: briefing,
      creativeBrief: brief,
      artEngine: ArtEngine.imagineArt,
      origin: PostOrigin.upload,
      initialStatus: PostStatus.pendente,
      mediaUrl: mediaUrl,
      caption: pack.caption,
      captionSuggested: pack.caption,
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
        'status': PostStatus.rascunho.id,
        'errorMessage': 'Falha ao rotacionar IA após reprovar: $e',
      });
      rethrow;
    }
  }

  Future<void> retryGeneration(SocialPost post) async {
    // Se já havia prompt, reabre revisão; senão remonta o pacote de texto.
    // If a prompt already exists, reopen review; otherwise rebuild the text pack.
    if (post.imagePrompt.trim().isNotEmpty && post.mediaUrl == null) {
      await _posts.updateFields(post.id, {
        'status': PostStatus.revisaoPrompt.id,
        'errorMessage': null,
      });
      return;
    }
    await _posts.updateFields(post.id, {
      'status': PostStatus.gerando.id,
      'errorMessage': null,
    });
    Future<void>(() async {
      try {
        await Future<void>.delayed(const Duration(milliseconds: 800));
        final pack = _buildTextPack(
          brand: post.brand,
          format: post.format,
          briefing: post.briefing,
          creativeBrief: post.creativeBrief,
        );
        await _posts.updateFields(post.id, {
          'status': PostStatus.revisaoPrompt.id,
          'caption': pack.caption,
          'captionSuggested': pack.caption,
          'imagePrompt': pack.imagePrompt,
          'imagineArtPlan': pack.imagineArtPlan.toMap(),
          'mediaUrl': null,
        });
      } catch (e) {
        await _posts.updateFields(post.id, {
          'status': PostStatus.erroGeracao.id,
          'errorMessage': 'Falha no retry: $e',
        });
      }
    });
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
      imagineArtPlan: built.plan,
      brief: built.brief,
    );
  }

  /// Legenda pronta para publicar (PT-BR) — nunca objective/cena/instrução de brief.
  /// Ready-to-post caption (PT-BR) — never objective/scene/brief instructions.
  String _captionFor(
    PostBrand brand,
    PostFormat format,
    String briefing,
    CreativeBrief creativeBrief,
  ) {
    final body = _captionBody(brand, briefing, creativeBrief);

    switch (brand) {
      case PostBrand.angelsCare:
        return '$body\n\n'
            'Angel\'s Care — cuidado com presença.\n\n'
            '#AngelsCare #CuidadoComCarinho';
      case PostBrand.gadgetApps:
        // GAT: corpo já vem do banco oficial (GAT-01…08) ou copy no mesmo padrão.
        // GAT: body already from official bank (GAT-01…08) or same-pattern copy.
        return body;
      case PostBrand.diariaSegura:
        return '$body\n\n'
            'DiáriaSegura — clareza no bolso de quem trabalha com diárias.\n\n'
            '#DiariaSegura #Diarista';
    }
  }

  /// Corpo da legenda: GAT = banco GAT-01…08; AC/DS = narração/gancho.
  /// Caption body: GAT = bank GAT-01…08; AC/DS = narration/hook.
  String _captionBody(
    PostBrand brand,
    String briefing,
    CreativeBrief creativeBrief,
  ) {
    // Gadget Apps: sempre o padrão oficial (banco), nunca slogan empilhado.
    // Gadget Apps: always the official standard (bank), never stacked slogans.
    if (brand == PostBrand.gadgetApps) {
      return GadgetAppsCaptionBank.pick();
    }

    final narration = creativeBrief.narrationScript.trim();
    if (narration.isNotEmpty &&
        narration.length >= 40 &&
        !_looksLikeCaptionInstruction(narration)) {
      return narration;
    }

    final note = briefing.trim();
    if (note.isNotEmpty &&
        note.length <= 280 &&
        !_looksLikeCaptionInstruction(note)) {
      return note;
    }

    final hook = creativeBrief.hookOnArt.trim();
    final support = creativeBrief.supportOnArt.trim();
    final tip = StringBuffer();
    if (hook.isNotEmpty) tip.writeln(hook);
    if (support.isNotEmpty) {
      if (tip.isNotEmpty) tip.writeln();
      tip.writeln(support);
    }
    final t = tip.toString().trim();
    if (t.isNotEmpty) return t;

    return _defaultCaptionLead(brand);
  }

  String _defaultCaptionLead(PostBrand brand) {
    switch (brand) {
      case PostBrand.angelsCare:
        return 'Uma dica simples pode tornar o cuidado mais leve e afetuoso.';
      case PostBrand.gadgetApps:
        return GadgetAppsCaptionBank.pick();
      case PostBrand.diariaSegura:
        return 'Organize diárias, clientes e recebimentos com clareza.';
    }
  }

  /// Detecta texto que é instrução de geração, não legenda publicável.
  /// Detects text that is a generation instruction, not a publishable caption.
  bool _looksLikeCaptionInstruction(String raw) {
    final t = raw.toLowerCase();
    const markers = <String>[
      'escreva a legenda',
      'gere a legenda',
      'gerar legenda',
      'montar legenda',
      'caption:',
      'return only json',
      'imageprompt',
      'publicar uma dica',
      'afirmar a gadget',
      'objetivo:',
      'briefing:',
      'creative brief',
      'execução',
      'non-negotiable',
      'golden rule',
    ];
    for (final m in markers) {
      if (t.contains(m)) return true;
    }
    return false;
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
  });

  final String caption;
  final String imagePrompt;
  final ImagineArtPlan imagineArtPlan;
  final CreativeBrief brief;
}
