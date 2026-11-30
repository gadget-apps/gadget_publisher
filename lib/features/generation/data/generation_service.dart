import 'package:cloud_functions/cloud_functions.dart';

import '../../queue/data/social_posts_repository.dart';
import '../../queue/domain/art_engine.dart';
import '../../queue/domain/creative_brief.dart';
import '../../queue/domain/posting_schedule_policy.dart';
import '../../queue/domain/social_post.dart';
import '../../queue/domain/text_engine.dart';
import '../domain/image_prompt_builder.dart';
import '../domain/imagineart_catalog.dart';
import '../domain/imagineart_router.dart';

/// Orquestra geração em dois passos confirmáveis:
/// 1) Monta legenda + prompt detalhado (sem gastar crédito de arte)
/// 2) Confirmação → ImagineArt (CF+API) ou Cursor (chat)
/// Orchestrates confirmable two-step generation:
/// 1) Builds caption + detailed prompt (no art credit spent)
/// 2) Confirm → ImagineArt (CF+API) or Cursor (chat)
class GenerationService {
  GenerationService({
    required SocialPostsRepository posts,
    ImagePromptBuilder? promptBuilder,
    FirebaseFunctions? functions,
  })  : _posts = posts,
        _promptBuilder = promptBuilder ?? const ImagePromptBuilder(),
        _functions = functions ??
            FirebaseFunctions.instanceFor(region: 'us-central1');

  final SocialPostsRepository _posts;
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
    TextEngine textEngine = TextEngine.cursor,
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
        await _posts.updateFields(id, {
          'status': PostStatus.revisaoPrompt.id,
          'caption': pack.caption,
          'captionSuggested': pack.caption,
          'imagePrompt': pack.imagePrompt,
          'imagineArtPlan': pack.imagineArtPlan.toMap(),
          'generationProvider': 'text_local_kit',
          'errorMessage':
              'IA de texto indisponível ($e). Proposta montada pelo kit local — '
              'revise legenda/prompt antes de gerar still/arte.',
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

  /// Anexa o still gerado fora do app e abre a revisão.
  /// Attaches the still generated outside the app and opens review.
  Future<void> deliverCursorStill({
    required SocialPost post,
    required String stillUrl,
  }) async {
    if (post.status != PostStatus.aguardandoStillCursor) {
      throw StateError(
        'Anexe still só com status “Aguardando still Cursor”.',
      );
    }
    final url = stillUrl.trim();
    if (url.isEmpty) {
      throw ArgumentError('Informe a URL/arquivo do still.');
    }
    await _posts.updateFields(post.id, {
      'status': PostStatus.revisaoStill.id,
      'stillUrl': url,
      'stillEngine': 'cursor_chat',
      'generationProvider': 'still→cursor_chat',
      'errorMessage': null,
    });
  }

  /// Após still: escolhe motor final (ImagineArt API ou Cursor chat).
  /// After still: choose final engine (ImagineArt API or Cursor chat).
  Future<void> confirmArtGeneration({
    required SocialPost post,
    required String caption,
    required String imagePrompt,
    ArtEngine? artEngine,
  }) async {
    final engine = artEngine ?? post.artEngine;
    final prompt = imagePrompt.trim();
    if (prompt.length < 80) {
      throw ArgumentError(
        'Prompt curto demais. Detalhe cena, paleta, texto na arte e proibições.',
      );
    }
    if (post.status != PostStatus.revisaoStill &&
        post.status != PostStatus.aguardandoArteCursor) {
      throw StateError(
        'Escolha o motor final só depois de revisar o still '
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
      });
      return;
    }

    if (engine != ArtEngine.imagineArt) {
      throw ArgumentError('Motor não suportado: ${engine.label}');
    }
    if (!post.imagineArtPlan.canSpendCredits) {
      final gaps = post.imagineArtPlan.blockersPt.isEmpty
          ? [
              'Confiança ${post.imagineArtPlan.confidence.labelPt} — refine cena/objetivo.',
            ]
          : post.imagineArtPlan.blockersPt;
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
    });

    try {
      // ImagineArt também pode passar de 60s (Style Reference + Upscale).
      // ImagineArt can also exceed 60s (Style Reference + Upscale).
      final callable = _functions.httpsCallable(
        'generatePublisherImagineArt',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 300)),
      );
      await callable.call(<String, dynamic>{'postId': post.id});
    } on FirebaseFunctionsException catch (e) {
      await _posts.updateFields(post.id, {
        'status': PostStatus.erroGeracao.id,
        'errorMessage': 'ImagineArt: ${e.message ?? e.code}',
      });
      rethrow;
    } catch (e) {
      await _posts.updateFields(post.id, {
        'status': PostStatus.erroGeracao.id,
        'errorMessage': 'ImagineArt: $e',
      });
      rethrow;
    }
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

  /// Reprova, avança a IA de texto e gera nova proposta automaticamente.
  /// Rejects, advances the text AI and generates a new proposal automatically.
  Future<void> rejectAndRotateTextEngine({
    required SocialPost post,
    required String reason,
  }) async {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Motivo de reprovação é obrigatório.');
    }
    await _posts.updateFields(post.id, {
      'status': PostStatus.gerando.id,
      'rejectReason': trimmed,
      'mediaUrl': null,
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

  String _captionFor(
    PostBrand brand,
    PostFormat format,
    String briefing,
    CreativeBrief creativeBrief,
  ) {
    final tip = StringBuffer();
    if (creativeBrief.objective.trim().isNotEmpty) {
      tip.writeln();
      tip.writeln(creativeBrief.objective.trim());
    }
    if (briefing.trim().isNotEmpty) {
      tip.writeln();
      tip.write(briefing.trim());
    }
    final tipStr = tip.isEmpty ? '' : '\n$tip';
    switch (brand) {
      case PostBrand.angelsCare:
        return 'Cuidado com presença. Angel\'s Care conecta famílias e profissionais '
            'com segurança e acolhimento. ${_formatTag(format)}'
            '$tipStr\n\n#AngelsCare #CuidadoComCarinho';
      case PostBrand.gadgetApps:
        return 'Do problema à implantação: análise → proposta → desenvolvimento → entrega. '
            'Orquestração de IA com consultoria de processos.'
            ' ${_formatTag(format)}$tipStr\n\n'
            'Márcio Mazzei\nCEO | Gadget Apps Technology\n#GadgetApps #IA';
      case PostBrand.diariaSegura:
        return 'Organize diárias, clientes e recebimentos no bolso. '
            'DiáriaSegura — clareza para quem trabalha com diárias.'
            ' ${_formatTag(format)}$tipStr\n\n#DiariaSegura #Diarista';
    }
  }

  String _formatTag(PostFormat format) {
    switch (format) {
      case PostFormat.feed:
        return '[Feed]';
      case PostFormat.reels:
        return '[Reels]';
      case PostFormat.stories:
        return '[Stories]';
    }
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
