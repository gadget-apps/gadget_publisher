import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/angels_care_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/caption_quality.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/post_flow_step.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

/// Contrato de produto still → legenda → motion → publicar (domínio puro).
/// Product contract still → caption → motion → publish (pure domain).

const _still =
    'https://firebasestorage.googleapis.com/v0/b/x/o/still_ac_feed.jpg';
const _mp4 =
    'https://firebasestorage.googleapis.com/v0/b/x/o/motion_ac_reels.mp4';

const _hook = 'Uniforme fixo gera confiança';
const _support = 'Mesmo scrub/polo — presença profissional.';
const _prompt =
    'Animate approved still for 8s. Tip on art: "Uniforme fixo gera confiança". '
    'Keep Angel\'s Care logo locked. Soft window daylight.';

/// Espelha o fallback da CF (publisher-text.js fallbackCaptionFromBrief).
/// Mirrors CF fallback (publisher-text.js fallbackCaptionFromBrief).
String _cfFallbackCaptionAc() {
  return '$_hook\n\n'
      '$_support\n\n'
      'Sinalizar método e segurança para a família\n\n'
      'Se fizer sentido para você, salve e compartilhe com quem vive '
      'essa rotina de cuidado no dia a dia.\n\n'
      '#AngelsCare #CuidadoComCarinho #CuidadoIdoso';
}

SocialPost _snap({
  required PostStatus status,
  PostBrand brand = PostBrand.angelsCare,
  PostFormat format = PostFormat.reels,
  PieceKind pieceKind = PieceKind.motionVideo,
  String? caption,
  String imagePrompt = _prompt,
  String? stillUrl,
  String? mediaUrl,
  String? generationProvider,
  ArtEngine artEngine = ArtEngine.imagineArt,
}) {
  final cap = caption ?? captionPendingStillPlaceholder(brand.label);
  return SocialPost(
    id: 'contract-flow',
    brand: brand,
    format: format,
    channels: const [PostChannel.instagram, PostChannel.facebookPage],
    status: status,
    origin: PostOrigin.ia,
    caption: cap,
    captionSuggested: cap,
    captionEdited: false,
    mediaUrl: mediaUrl,
    stillUrl: stillUrl,
    briefing: 'Uniforme fixo do cuidador profissional',
    creativeBrief: CreativeBrief(
      pieceKind: pieceKind,
      useAnjelino: false,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.caregiver,
      objective: 'Sinalizar método e segurança para a família',
      scene:
          'Interior acolhedor, cuidadora com scrub claro, logo Angel\'s Care',
      hookOnArt: _hook,
      supportOnArt: _support,
      videoDuration: VideoDurationPreset.s8,
      motionStyle: MotionStyle.simpleFromStill,
    ),
    imagePrompt: imagePrompt,
    imagineArtPlan: const ImagineArtPlan(
      steps: [],
      summaryPt: '',
      creditWarningPt: '',
    ),
    artEngine: artEngine,
    textEngine: TextEngine.gemini,
    improvementCount: 0,
    createdByUid: 't',
    createdByEmail: 't@t',
    createdAt: DateTime(2026, 12, 9),
    generationProvider: generationProvider,
  );
}

void main() {
  group('jornada MOTION: still → legenda → vídeo → aprovar', () {
    test('1) revisaoPrompt: só texto; sem still/motion', () {
      final p = _snap(
        status: PostStatus.revisaoPrompt,
        stillUrl: null,
        caption: captionPendingStillPlaceholder("Angel's Care"),
      );
      expect(PostFlowStep.fromPost(p), PostFlowStep.texto);
      expect(p.canConfirmStill, isTrue);
      expect(p.canAttachCursorStill, isFalse);
      expect(p.canAttachMotion, isFalse);
      expect(p.canConfirmArt, isFalse);
      expect(p.canApprove, isFalse);
      expect(p.needsMotionFromStill, isFalse);
      expect(isCaptionPlaceholder(p.caption), isTrue);
      expect(canStartMotionWithCaption(p.caption), isTrue);
    });

    test('2) aguardandoStillCursor: anexa still; sem motion ainda', () {
      final p = _snap(
        status: PostStatus.aguardandoStillCursor,
        stillUrl: null,
      );
      expect(PostFlowStep.fromPost(p), PostFlowStep.arte);
      expect(PostFlowStep.arte.hintPt, contains('Still'));
      expect(p.canAttachCursorStill, isTrue);
      expect(p.canAttachMotion, isFalse);
      expect(p.canConfirmArt, isFalse);
      expect(p.canApprove, isFalse);
    });

    test('3) still anexado → revisaoStill + placeholder: CTA rascunho', () {
      final p = _snap(
        status: PostStatus.revisaoStill,
        stillUrl: _still,
        caption: captionPendingStillPlaceholder("Angel's Care"),
      );
      expect(PostFlowStep.fromPost(p), PostFlowStep.arte);
      expect(p.canReplaceAttachedStill, isTrue);
      expect(p.canConfirmArt, isTrue);
      expect(p.canAttachMotion, isTrue);
      expect(p.needsMotionFromStill, isTrue);
      expect(p.canApprove, isFalse);
      expect(p.hasPublishableFinalArt, isFalse);
      expect(isCaptionReadyForApprove(p.caption), isFalse);
      expect(
        motionCaptionCtaFromCaption(caption: p.caption, isRetry: false),
        '3) Gerar vídeo (legenda ainda rascunho)',
      );
      // Produto: motion não trava esperando CF.
      // Product: motion does not stall waiting on CF.
      expect(canStartMotionWithCaption(p.caption), isTrue);
    });

    test('4) CF fallback aceito: legenda alinha + CTA aprovar', () {
      final cfCap = _cfFallbackCaptionAc();
      expect(
        isAcceptableCloudFunctionCaption(
          cfCap,
          brandLabel: "Angel's Care",
        ),
        isTrue,
        reason: 'cliente Dart aceita fallback CF mesmo <280',
      );
      // isMetaFiller corta em <280 — NÃO usar no caminho CF (regressão).
      // isMetaFiller cuts at <280 — do NOT use on CF path (regression).
      if (cfCap.length < 280) {
        expect(AngelsCareCaptionBank.isMetaFiller(cfCap), isTrue);
      }
      expect(AngelsCareCaptionBank.looksLikeBankCaption(cfCap), isFalse);
      expect(
        captionAlignsWithStillHook(
          caption: cfCap,
          hookOnArt: _hook,
          supportOnArt: _support,
        ),
        isTrue,
      );

      final p = _snap(
        status: PostStatus.revisaoStill,
        stillUrl: _still,
        caption: cfCap,
      );
      expect(isCaptionReadyForApprove(p.caption), isTrue);
      expect(
        motionCaptionCtaFromCaption(caption: p.caption, isRetry: false),
        '3) Aprovar legenda e gerar vídeo',
      );
      expect(p.canConfirmArt, isTrue);
      expect(p.canAttachMotion, isTrue);
      expect(p.canApprove, isFalse);
    });

    test('5) erroGeracao: CTA retry; ainda pode anexar motion', () {
      final p = _snap(
        status: PostStatus.erroGeracao,
        stillUrl: _still,
        caption: _cfFallbackCaptionAc(),
      );
      expect(PostFlowStep.fromPost(p), PostFlowStep.arte);
      expect(p.canAttachMotion, isTrue);
      expect(p.canConfirmArt, isTrue);
      expect(p.canRejectAndRemount, isTrue);
      expect(
        motionCaptionCtaFromCaption(caption: p.caption, isRetry: true),
        '3) Aprovar e gerar vídeo de novo',
      );
    });

    test('6) gerando: motion em curso — anexa MP4 manual ok; sem canConfirmArt', () {
      final p = _snap(
        status: PostStatus.gerando,
        stillUrl: _still,
        caption: _cfFallbackCaptionAc(),
      );
      expect(PostFlowStep.fromPost(p), PostFlowStep.arte);
      expect(p.canAttachMotion, isTrue);
      expect(p.canConfirmArt, isFalse);
      expect(p.needsMotionFromStill, isFalse);
      expect(p.canApprove, isFalse);
    });

    test('7) pendente com JPEG (=still): NÃO publica; CTA motion + anexar', () {
      final p = _snap(
        status: PostStatus.pendente,
        stillUrl: _still,
        mediaUrl: _still,
        caption: _cfFallbackCaptionAc(),
      );
      expect(PostFlowStep.fromPost(p), PostFlowStep.arte);
      expect(p.mediaIsStillOnly, isTrue);
      expect(p.hasPublishableFinalArt, isFalse);
      expect(p.canApprove, isFalse);
      expect(p.needsMotionFromStill, isTrue);
      expect(p.canConfirmArt, isTrue);
      expect(p.canReopenMistakenStillAsMotion, isTrue);
      expect(p.canAttachMotion, isTrue);
      expect(p.canReplaceAttachedMotion, isFalse);
    });

    test('8) pendente + MP4: só aprovar a postagem', () {
      final p = _snap(
        status: PostStatus.pendente,
        stillUrl: _still,
        mediaUrl: _mp4,
        caption: _cfFallbackCaptionAc(),
      );
      expect(PostFlowStep.fromPost(p), PostFlowStep.publicar);
      expect(PostFlowStep.publicar.hintPt.toLowerCase(), contains('aprovar'));
      expect(SocialPost.looksLikeVideoUrl(p.mediaUrl!), isTrue);
      expect(p.hasPublishableFinalArt, isTrue);
      expect(p.canApprove, isTrue);
      expect(p.needsMotionFromStill, isFalse);
      expect(p.canAttachMotion, isFalse);
      expect(p.canReplaceAttachedMotion, isTrue);
      expect(p.canReopenMistakenStillAsMotion, isFalse);
      expect(p.motionKeyframeUrl, _still);
    });

    test('9) sequência de snapshots — flags só avançam no sentido certo', () {
      final steps = <SocialPost>[
        _snap(status: PostStatus.revisaoPrompt, stillUrl: null),
        _snap(status: PostStatus.aguardandoStillCursor, stillUrl: null),
        _snap(
          status: PostStatus.revisaoStill,
          stillUrl: _still,
          caption: captionPendingStillPlaceholder("Angel's Care"),
        ),
        _snap(
          status: PostStatus.revisaoStill,
          stillUrl: _still,
          caption: _cfFallbackCaptionAc(),
        ),
        _snap(
          status: PostStatus.gerando,
          stillUrl: _still,
          caption: _cfFallbackCaptionAc(),
        ),
        _snap(
          status: PostStatus.pendente,
          stillUrl: _still,
          mediaUrl: _mp4,
          caption: _cfFallbackCaptionAc(),
        ),
      ];

      expect(steps.map(PostFlowStep.fromPost).toList(), [
        PostFlowStep.texto,
        PostFlowStep.arte,
        PostFlowStep.arte,
        PostFlowStep.arte,
        PostFlowStep.arte,
        PostFlowStep.publicar,
      ]);

      expect(steps.map((p) => p.canApprove).toList(), [
        false,
        false,
        false,
        false,
        false,
        true,
      ]);

      expect(steps.map((p) => p.canAttachMotion).toList(), [
        false,
        false,
        true,
        true,
        true,
        false,
      ]);

      // Aprovar só com arte final; never earlier.
      // Approve only with final art; never earlier.
      for (var i = 0; i < steps.length - 1; i++) {
        expect(steps[i].canApprove, isFalse, reason: 'step $i');
      }
    });
  });

  group('jornada STILL estático: still → legenda → aprovar (sem vídeo)', () {
    test('revisaoStill feed: aprova still; sem motion', () {
      final p = _snap(
        status: PostStatus.revisaoStill,
        format: PostFormat.feed,
        pieceKind: PieceKind.staticImage,
        stillUrl: _still,
        caption: _cfFallbackCaptionAc(),
      );
      expect(p.isMotionPiece, isFalse);
      expect(p.isStaticPiece, isTrue);
      expect(p.canApproveStillAsFinal, isTrue);
      expect(p.canConfirmArt, isFalse);
      expect(p.canAttachMotion, isFalse);
      expect(p.needsMotionFromStill, isFalse);
      expect(isCaptionReadyForApprove(p.caption), isTrue);
    });

    test('pendente feed com media=still: canApprove', () {
      final p = _snap(
        status: PostStatus.pendente,
        format: PostFormat.feed,
        pieceKind: PieceKind.staticImage,
        stillUrl: _still,
        mediaUrl: _still,
        caption: _cfFallbackCaptionAc(),
        generationProvider: 'still_as_final_static+caption_approved',
      );
      expect(p.hasPublishableFinalArt, isTrue);
      expect(p.canApprove, isTrue);
      expect(p.mediaIsStillOnly, isTrue);
    });
  });

  group('rejeições amarradas (CF / banco / assunto errado)', () {
    test('instrução e meta filler não passam no contrato CF', () {
      expect(
        isAcceptableCloudFunctionCaption(
          'Escreva a legenda completa do still.',
          brandLabel: "Angel's Care",
        ),
        isFalse,
      );
      expect(
        AngelsCareCaptionBank.isMetaFiller(
          'Uma dica simples pode tornar o cuidado mais leve.',
        ),
        isTrue,
      );
    });

    test('legenda de plantão NÃO alinha com hook de uniforme', () {
      // Trecho literal do banco AC-P02 (2º parágrafo) — assunto errado p/ uniforme.
      // Literal chunk from AC-P02 bank (2nd paragraph) — wrong subject for uniforme.
      const wrong = 'Plantão sem registro vira achismo no próximo. Informação clara '
          'é continuidade do cuidado, não burocracia vazia. Anote o turno '
          'e passe para a família com método. #AngelsCare #CuidadoIdoso';
      expect(
        captionAlignsWithStillHook(
          caption: wrong,
          hookOnArt: _hook,
          supportOnArt: _support,
        ),
        isFalse,
      );
      // Banco antigo — proibido como fonte da legenda do still.
      // Old bank — forbidden as source of still caption.
      expect(AngelsCareCaptionBank.looksLikeBankCaption(wrong), isTrue);
    });

    test('sem still: não confirma arte nem anexa motion', () {
      final p = _snap(
        status: PostStatus.revisaoStill,
        stillUrl: null,
        caption: _cfFallbackCaptionAc(),
      );
      expect(p.canConfirmArt, isFalse);
      expect(p.canAttachMotion, isFalse);
      expect(p.needsMotionFromStill, isFalse);
    });

    test('sem prompt: MOTION não confirma arte (mas anexa motion se still)', () {
      final p = _snap(
        status: PostStatus.revisaoStill,
        stillUrl: _still,
        imagePrompt: '',
        caption: _cfFallbackCaptionAc(),
      );
      expect(p.canConfirmArt, isFalse);
      expect(p.canAttachMotion, isTrue);
      expect(p.needsMotionFromStill, isTrue);
    });
  });

  group('hints e números das 4 etapas', () {
    test('pipeline textual still→legenda→vídeo→aprovar', () {
      expect(PostFlowStep.values.length, 4);
      expect(
        [
          for (final s in PostFlowStep.values) '${s.number}:${s.labelPt}',
        ],
        ['1:Pedido', '2:Texto', '3:Arte', '4:Publicar'],
      );
      final arte = PostFlowStep.arte.hintPt.toLowerCase();
      expect(arte, contains('still'));
      expect(arte, contains('legenda'));
      expect(arte, contains('vídeo'));
      expect(PostFlowStep.publicar.hintPt.toLowerCase(), contains('aprovar'));
    });
  });
}
