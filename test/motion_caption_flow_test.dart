import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/angels_care_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/caption_quality.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/post_flow_step.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

const _still =
    'https://firebasestorage.googleapis.com/v0/b/x/o/still_ac_feed.jpg';
const _mp4 =
    'https://firebasestorage.googleapis.com/v0/b/x/o/motion_ac_reels.mp4';
const _uniformeCaption = 'Uniforme fixo gera confiança.\n\n'
    'Na arte desta peça a dica está no still: o mesmo padrão visual '
    'organiza a rotina e transmite segurança para a família.\n\n'
    'Repetir o mesmo gesto todos os dias não é detalhe — é método. '
    'Quem chega em casa reconhece presença profissional e previsibilidade.\n\n'
    'Se fizer sentido para você, salve e compartilhe com quem vive '
    'essa rotina de cuidado no dia a dia.\n\n'
    '#AngelsCare #CuidadoComCarinho #CuidadoIdoso';

SocialPost _post({
  required PostStatus status,
  PostBrand brand = PostBrand.angelsCare,
  PostFormat format = PostFormat.reels,
  PieceKind pieceKind = PieceKind.motionVideo,
  String caption = '',
  String imagePrompt =
      'Animate approved still for 8s. Tip on art: "Uniforme fixo gera confiança".',
  String? stillUrl = _still,
  String? mediaUrl,
  ArtEngine artEngine = ArtEngine.imagineArt,
  String id = 'flow-test',
  String? generationProvider,
}) {
  return SocialPost(
    id: id,
    brand: brand,
    format: format,
    channels: const [PostChannel.instagram],
    status: status,
    origin: PostOrigin.ia,
    caption: caption,
    captionSuggested: caption,
    captionEdited: false,
    mediaUrl: mediaUrl,
    stillUrl: stillUrl,
    briefing: 'Uniforme fixo do cuidador profissional',
    creativeBrief: CreativeBrief(
      pieceKind: pieceKind,
      useAnjelino: false,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.caregiver,
      objective:
          'Reforçar que scrub/polo estável sinaliza método e segurança',
      scene:
          'Interior acolhedor, cuidadora com scrub claro, logo Angel\'s Care',
      hookOnArt: 'Uniforme fixo gera confiança',
      supportOnArt: 'Mesmo scrub/polo — presença profissional.',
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
  group('regressão: legenda do still vs meta/banco', () {
    test('filler genérico continua meta', () {
      expect(
        AngelsCareCaptionBank.isMetaFiller(
          'Uma dica simples pode tornar o cuidado mais leve.',
        ),
        isTrue,
      );
    });

    test('fallback longo de uniforme NÃO é meta nem banco', () {
      expect(_uniformeCaption.length >= 280, isTrue);
      expect(AngelsCareCaptionBank.isMetaFiller(_uniformeCaption), isFalse);
      expect(
        AngelsCareCaptionBank.looksLikeBankCaption(_uniformeCaption),
        isFalse,
      );
      expect(isCaptionPlaceholder(_uniformeCaption), isFalse);
      expect(
        captionAlignsWithStillHook(
          caption: _uniformeCaption,
          hookOnArt: 'Uniforme fixo gera confiança',
          supportOnArt: 'Mesmo scrub/polo — presença profissional.',
        ),
        isTrue,
      );
    });
  });

  group('matriz de status → etapa + flags MOTION', () {
    final cases = <({
      String name,
      PostStatus status,
      String? still,
      String? media,
      String prompt,
      PostFlowStep step,
      bool confirmArt,
      bool attachMotion,
      bool needsMotion,
      bool canApprove,
    })>[
      (
        name: 'revisaoStill completo',
        status: PostStatus.revisaoStill,
        still: _still,
        media: null,
        prompt: 'x' * 80,
        step: PostFlowStep.arte,
        confirmArt: false,
        attachMotion: true,
        needsMotion: true,
        canApprove: false,
      ),
      (
        name: 'erroGeracao com still',
        status: PostStatus.erroGeracao,
        still: _still,
        media: null,
        prompt: 'x' * 80,
        step: PostFlowStep.arte,
        confirmArt: false,
        attachMotion: true,
        needsMotion: true,
        canApprove: false,
      ),
      (
        name: 'gerando',
        status: PostStatus.gerando,
        still: _still,
        media: null,
        prompt: 'x' * 80,
        step: PostFlowStep.arte,
        confirmArt: false,
        attachMotion: true,
        needsMotion: false,
        canApprove: false,
      ),
      (
        name: 'pendente + MP4',
        status: PostStatus.pendente,
        still: _still,
        media: _mp4,
        prompt: 'x' * 80,
        step: PostFlowStep.publicar,
        confirmArt: false,
        attachMotion: false,
        needsMotion: false,
        canApprove: true,
      ),
      (
        name: 'pendente + JPEG (= still)',
        status: PostStatus.pendente,
        still: _still,
        media: _still,
        prompt: 'x' * 80,
        step: PostFlowStep.arte,
        confirmArt: false,
        attachMotion: true,
        needsMotion: true,
        canApprove: false,
      ),
      (
        name: 'pendente + stillUrl sem media (upload I2V)',
        status: PostStatus.pendente,
        still: _still,
        media: null,
        prompt: 'x' * 80,
        step: PostFlowStep.arte,
        confirmArt: false,
        attachMotion: true,
        needsMotion: true,
        canApprove: false,
      ),
      (
        name: 'revisaoStill sem still',
        status: PostStatus.revisaoStill,
        still: null,
        media: null,
        prompt: 'x' * 80,
        step: PostFlowStep.arte,
        confirmArt: false,
        attachMotion: true,
        needsMotion: false,
        canApprove: false,
      ),
      (
        name: 'revisaoStill sem prompt',
        status: PostStatus.revisaoStill,
        still: _still,
        media: null,
        prompt: '',
        step: PostFlowStep.arte,
        confirmArt: false,
        attachMotion: true,
        needsMotion: true,
        canApprove: false,
      ),
      (
        name: 'revisaoPrompt',
        status: PostStatus.revisaoPrompt,
        still: null,
        media: null,
        prompt: 'x' * 80,
        step: PostFlowStep.texto,
        confirmArt: false,
        attachMotion: true,
        needsMotion: false,
        canApprove: false,
      ),
      (
        name: 'aguardandoStillCursor',
        status: PostStatus.aguardandoStillCursor,
        still: null,
        media: null,
        prompt: 'x' * 80,
        step: PostFlowStep.arte,
        confirmArt: false,
        attachMotion: true,
        needsMotion: false,
        canApprove: false,
      ),
    ];

    for (final c in cases) {
      test(c.name, () {
        final post = _post(
          status: c.status,
          stillUrl: c.still,
          mediaUrl: c.media,
          imagePrompt: c.prompt,
        );
        expect(PostFlowStep.fromPost(post), c.step, reason: 'step');
        expect(post.canConfirmArt, c.confirmArt, reason: 'canConfirmArt');
        expect(post.canAttachMotion, c.attachMotion, reason: 'canAttachMotion');
        expect(
          post.needsMotionFromStill,
          c.needsMotion,
          reason: 'needsMotionFromStill',
        );
        expect(post.canApprove, c.canApprove, reason: 'canApprove');
      });
    }
  });

  group('CTA e gate de legenda no passo Arte', () {
    test('com legenda pronta: CTA anexar vídeo externo; ready true', () {
      expect(isCaptionReadyForApprove(_uniformeCaption), isTrue);
      expect(
        isAcceptableCloudFunctionCaption(
          _uniformeCaption,
          brandLabel: "Angel's Care",
        ),
        isTrue,
      );
      expect(
        motionCaptionCtaFromCaption(
          caption: _uniformeCaption,
          isRetry: false,
        ),
        'Anexar vídeo (IA externa)',
      );
    });

    test('com placeholder: CTA anexar; motion ainda permitido', () {
      final ph = captionPendingStillPlaceholder("Angel's Care");
      expect(isCaptionPlaceholder(ph), isTrue);
      expect(canStartMotionWithCaption(ph), isTrue);
      expect(
        isAcceptableCloudFunctionCaption(ph, brandLabel: "Angel's Care"),
        isFalse,
      );
      expect(
        motionCaptionCtaFromCaption(caption: ph, isRetry: false),
        'Anexar vídeo (IA externa)',
      );
    });

    test('erroGeracao: CTA anexar de novo', () {
      expect(
        motionCaptionCtaFromCaption(
          caption: _uniformeCaption,
          isRetry: true,
        ),
        'Anexar vídeo de novo (IA externa)',
      );
    });
  });

  group('STILL estático vs MOTION', () {
    test('Feed estático: anexar still; sem motion; sem aprovar still', () {
      final post = _post(
        status: PostStatus.revisaoStill,
        format: PostFormat.feed,
        pieceKind: PieceKind.staticImage,
        stillUrl: _still,
      );
      expect(post.isMotionPiece, isFalse);
      expect(post.canApproveStillAsFinal, isFalse);
      expect(post.canConfirmArt, isFalse);
      expect(post.needsMotionFromStill, isFalse);
      expect(post.canAttachMotion, isFalse);
      expect(post.canApprove, isTrue);
    });

    test('Reels sempre motion piece mesmo se brief viesse estático no format', () {
      final post = _post(
        status: PostStatus.revisaoStill,
        format: PostFormat.reels,
        pieceKind: PieceKind.staticImage,
      );
      expect(post.isMotionPiece, isTrue);
    });

    test('Feed pendente com still → canApprove', () {
      final post = _post(
        status: PostStatus.pendente,
        format: PostFormat.feed,
        pieceKind: PieceKind.staticImage,
        mediaUrl: _still,
      );
      expect(post.hasPublishableFinalArt, isTrue);
      expect(post.canApprove, isTrue);
    });
  });

  group('URLs / still vs vídeo / reabrir', () {
    test('looksLikeVideoUrl', () {
      expect(SocialPost.looksLikeVideoUrl(_mp4), isTrue);
      expect(SocialPost.looksLikeVideoUrl('https://x/a.webm?alt=media'), isTrue);
      expect(SocialPost.looksLikeVideoUrl(_still), isFalse);
      expect(SocialPost.looksLikeVideoUrl('https://x/art.png'), isFalse);
      expect(SocialPost.looksLikeVideoUrl(''), isFalse);
    });

    test('mediaIsStillOnly só com media==still', () {
      expect(
        _post(status: PostStatus.pendente, stillUrl: _still, mediaUrl: _still)
            .mediaIsStillOnly,
        isTrue,
      );
      expect(
        _post(
          status: PostStatus.pendente,
          stillUrl: _still,
          mediaUrl: 'https://x/o/other.jpg',
        ).mediaIsStillOnly,
        isFalse,
      );
    });

    test('JPEG no media reabre motion; MP4 não', () {
      expect(
        _post(status: PostStatus.pendente, mediaUrl: _still)
            .canReopenMistakenStillAsMotion,
        isTrue,
      );
      expect(
        _post(status: PostStatus.pendente, mediaUrl: _mp4)
            .canReopenMistakenStillAsMotion,
        isFalse,
      );
    });

    test('canReplaceAttachedMotion só pendente+MP4', () {
      expect(
        _post(status: PostStatus.pendente, mediaUrl: _mp4)
            .canReplaceAttachedMotion,
        isTrue,
      );
      expect(
        _post(status: PostStatus.revisaoStill, mediaUrl: _mp4)
            .canReplaceAttachedMotion,
        isFalse,
      );
    });

    test('motionKeyframeUrl prefere stillUrl', () {
      final post = _post(
        status: PostStatus.revisaoStill,
        stillUrl: _still,
        mediaUrl: 'https://x/o/other.jpg',
      );
      expect(post.motionKeyframeUrl, _still);
    });
  });

  group('anexos e kit Envio_IA', () {
    test('canAttachCursorStill / canReplaceAttachedStill', () {
      expect(
        _post(
          status: PostStatus.aguardandoStillCursor,
          format: PostFormat.feed,
          pieceKind: PieceKind.staticImage,
          stillUrl: null,
          imagePrompt: 'x' * 80,
        ).canAttachCursorStill,
        isTrue,
      );
      expect(
        _post(
          status: PostStatus.revisaoStill,
          format: PostFormat.feed,
          pieceKind: PieceKind.staticImage,
          stillUrl: _still,
        ).canReplaceAttachedStill,
        isTrue,
      );
      expect(
        _post(
          status: PostStatus.revisaoPrompt,
          format: PostFormat.feed,
          pieceKind: PieceKind.staticImage,
          stillUrl: null,
        ).canReplaceAttachedStill,
        isFalse,
      );
    });

    test('MP4 pendente pode escolher trilha ou seguir sem trilha', () {
      final silent = _post(
        status: PostStatus.pendente,
        mediaUrl: _mp4,
      );
      expect(silent.canMuxAttachedMotion, isTrue);
      expect(silent.themeAlreadyMuxed, isFalse);
      expect(silent.motionKeptSilent, isFalse);

      final muxed = _post(
        status: PostStatus.pendente,
        mediaUrl: _mp4,
        generationProvider: 'motion→existing_attach+theme_mux',
      );
      expect(muxed.themeAlreadyMuxed, isTrue);

      final kept = _post(
        status: PostStatus.pendente,
        mediaUrl: _mp4,
        generationProvider: 'motion→keep_silent',
      );
      expect(kept.motionKeptSilent, isTrue);
      expect(kept.themeAlreadyMuxed, isFalse);
    });

    test('still não pede tema sonoro', () {
      final still = _post(
        status: PostStatus.revisaoStill,
        format: PostFormat.feed,
        pieceKind: PieceKind.staticImage,
        mediaUrl: _still,
        stillUrl: _still,
      );
      expect(still.isStaticPiece, isTrue);
      expect(still.canMuxAttachedMotion, isFalse);
    });

    test('pasta kit sem \\Video\\', () {
      final post = _post(status: PostStatus.revisaoStill, id: 'abc123');
      expect(
        post.stillKitFolderWindows,
        endsWith(r'\Posts Redes Sociais\abc123'),
      );
      expect(post.stillKitFolderWindows.contains(r'\Video\'), isFalse);
      expect(post.postsBrandFolderWindows, contains(r'\Marcas\'));
    });
  });

  group('copy do fluxo (PostFlowStep.hintPt)', () {
    test('arte e publicar descrevem anexar → programar', () {
      expect(PostFlowStep.texto.hintPt.toLowerCase(), contains('prompt'));
      expect(PostFlowStep.arte.hintPt.toLowerCase(), contains('anexe'));
      expect(PostFlowStep.arte.hintPt.toLowerCase(), contains('still'));
      expect(PostFlowStep.arte.hintPt.toLowerCase(), contains('mp4'));
      expect(PostFlowStep.publicar.hintPt.toLowerCase(), contains('programar'));
    });
  });
}
