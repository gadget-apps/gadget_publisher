import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/angels_care_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/caption_quality.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/post_flow_step.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

SocialPost _post({
  required PostStatus status,
  PostFormat format = PostFormat.reels,
  PieceKind pieceKind = PieceKind.motionVideo,
  String caption = '',
  String imagePrompt =
      'Animate approved still for 8s. Tip on art: "Uniforme fixo gera confiança".',
  String? stillUrl =
      'https://firebasestorage.googleapis.com/v0/b/x/o/still.jpg',
  String? mediaUrl,
  ArtEngine artEngine = ArtEngine.imagineArt,
}) {
  return SocialPost(
    id: 'flow-test',
    brand: PostBrand.angelsCare,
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
  );
}

void main() {
  group('caption_quality (UI gating)', () {
    test('detecta placeholder oficial e revise o prompt', () {
      expect(
        isCaptionPlaceholder(
          'A legenda final será gerada automaticamente '
          'depois que o still for aprovado (Angel\'s Care).',
        ),
        isTrue,
      );
      expect(isCaptionPlaceholder('Revise o prompt do still.'), isTrue);
      expect(isCaptionPlaceholder(''), isTrue);
      expect(isCaptionPlaceholder('   '), isTrue);
    });

    test('legenda de uniforme do still NÃO é placeholder', () {
      const cap = 'Uniforme fixo gera confiança.\n\n'
          'Mesmo scrub/polo — presença profissional.\n\n'
          'Se fizer sentido para você, salve e compartilhe com quem vive '
          'essa rotina de cuidado no dia a dia.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso';
      expect(isCaptionPlaceholder(cap), isFalse);
      expect(isCaptionTooThin(cap), isFalse);
      expect(isCaptionReadyForApprove(cap), isTrue);
    });

    test('motion NÃO fica bloqueado por placeholder eterno', () {
      expect(
        canStartMotionWithCaption(
          'A legenda final será gerada automaticamente depois que o still '
          'for aprovado (Angel\'s Care).',
        ),
        isTrue,
      );
    });

    test('isCaptionTooThin respeita mínimo', () {
      expect(isCaptionTooThin('curta'), isTrue);
      expect(isCaptionTooThin('x' * 40), isFalse);
    });
  });

  group('isMetaFiller vs legenda do still/brief (regressão do erro vermelho)', () {
    test('filler genérico continua meta', () {
      expect(
        AngelsCareCaptionBank.isMetaFiller(
          'Uma dica simples pode tornar o cuidado mais leve.',
        ),
        isTrue,
      );
    });

    test('legenda longa de uniforme do brief NÃO é meta nem banco', () {
      const cap = 'Uniforme fixo gera confiança.\n\n'
          'Na arte desta peça a dica está no still: o mesmo padrão visual '
          'organiza a rotina e transmite segurança para a família.\n\n'
          'Repetir o mesmo gesto todos os dias não é detalhe — é método. '
          'Quem chega em casa reconhece presença profissional e previsibilidade.\n\n'
          'Se fizer sentido para você, salve e compartilhe com quem vive '
          'essa rotina de cuidado no dia a dia.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso';
      expect(cap.length >= 280, isTrue);
      expect(AngelsCareCaptionBank.looksLikeBankCaption(cap), isFalse);
      expect(AngelsCareCaptionBank.isMetaFiller(cap), isFalse);
    });

    test('legenda curta de hook NÃO deve ser tratada como banco', () {
      const cap = 'Uniforme fixo gera confiança.\n\n'
          'Mesmo scrub/polo — presença profissional.\n\n'
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso';
      expect(AngelsCareCaptionBank.looksLikeBankCaption(cap), isFalse);
    });
  });

  group('fluxo MOTION: still → legenda → vídeo → publicar', () {
    test('revisaoStill + still + prompt → canConfirmArt / canAttachMotion', () {
      final post = _post(status: PostStatus.revisaoStill);
      expect(post.isMotionPiece, isTrue);
      expect(post.canConfirmArt, isTrue);
      expect(post.canAttachMotion, isTrue);
      expect(post.canReplaceAttachedStill, isTrue);
      expect(post.canApprove, isFalse);
      expect(post.needsMotionFromStill, isTrue);
      expect(post.motionKeyframeUrl, contains('still.jpg'));
      expect(PostFlowStep.fromPost(post), PostFlowStep.arte);
      expect(PostFlowStep.arte.hintPt.toLowerCase(), contains('legenda'));
    });

    test('sem still: bloqueia arte/motion', () {
      final post = _post(status: PostStatus.revisaoStill, stillUrl: null);
      expect(post.canConfirmArt, isFalse);
      expect(post.needsMotionFromStill, isFalse);
      expect(post.canAttachMotion, isFalse);
      expect(post.canReplaceAttachedStill, isFalse);
      expect(post.motionKeyframeUrl, isEmpty);
    });

    test('sem imagePrompt: canConfirmArt falso (prompt obrigatório)', () {
      final post = _post(
        status: PostStatus.revisaoStill,
        imagePrompt: '',
      );
      expect(post.canConfirmArt, isFalse);
    });

    test('erroGeracao: ainda gera motion / anexa / rejeita', () {
      final post = _post(status: PostStatus.erroGeracao);
      expect(post.canConfirmArt, isTrue);
      expect(post.canAttachMotion, isTrue);
      expect(post.canRejectAndRemount, isTrue);
      expect(post.needsMotionFromStill, isTrue);
      expect(PostFlowStep.fromPost(post), PostFlowStep.arte);
    });

    test('gerando / aguardandoArteCursor: pode anexar motion opcional', () {
      expect(
        _post(status: PostStatus.gerando).canAttachMotion,
        isTrue,
      );
      expect(
        _post(
          status: PostStatus.aguardandoArteCursor,
          artEngine: ArtEngine.cursor,
        ).canAttachMotion,
        isTrue,
      );
      expect(
        PostFlowStep.fromPost(_post(status: PostStatus.gerando)),
        PostFlowStep.arte,
      );
    });

    test('pendente + MP4 → só publicar (passo 4)', () {
      final post = _post(
        status: PostStatus.pendente,
        mediaUrl:
            'https://firebasestorage.googleapis.com/v0/b/x/o/motion.mp4',
      );
      expect(post.hasPublishableFinalArt, isTrue);
      expect(post.canApprove, isTrue);
      expect(post.canReplaceAttachedMotion, isTrue);
      expect(post.needsMotionFromStill, isFalse);
      expect(post.canConfirmArt, isFalse);
      expect(post.canAttachMotion, isFalse);
      expect(PostFlowStep.fromPost(post), PostFlowStep.publicar);
      expect(PostFlowStep.publicar.hintPt.toLowerCase(), contains('aprovar'));
    });

    test('pendente com JPEG (= still) → precisa motion (reabrir)', () {
      const jpg =
          'https://firebasestorage.googleapis.com/v0/b/x/o/still_ac_feed.jpg';
      final post = _post(
        status: PostStatus.pendente,
        stillUrl: jpg,
        mediaUrl: jpg,
      );
      expect(post.mediaIsStillOnly, isTrue);
      expect(post.needsMotionFromStill, isTrue);
      expect(post.canApprove, isFalse);
      expect(post.canReopenMistakenStillAsMotion, isTrue);
    });

    test('pendente com JPEG ≠ stillUrl → ainda precisa motion', () {
      final post = _post(
        status: PostStatus.pendente,
        mediaUrl: 'https://x/o/final_still.jpg',
      );
      expect(post.mediaIsStillOnly, isFalse);
      expect(SocialPost.looksLikeVideoUrl(post.mediaUrl!), isFalse);
      expect(post.needsMotionFromStill, isTrue);
      expect(post.canReopenMistakenStillAsMotion, isTrue);
    });

    test('aguardandoStillCursor → anexar still, etapa Arte', () {
      final post = _post(
        status: PostStatus.aguardandoStillCursor,
        stillUrl: null,
      );
      expect(post.canAttachCursorStill, isTrue);
      expect(PostFlowStep.fromPost(post), PostFlowStep.arte);
    });

    test('revisaoPrompt → etapa Texto / canConfirmStill', () {
      final post = _post(
        status: PostStatus.revisaoPrompt,
        stillUrl: null,
      );
      expect(post.canConfirmStill, isTrue);
      expect(PostFlowStep.fromPost(post), PostFlowStep.texto);
    });
  });

  group('fluxo STILL estático', () {
    test('Feed: aprova still+legenda; sem motion obrigatório', () {
      final post = _post(
        status: PostStatus.revisaoStill,
        format: PostFormat.feed,
        pieceKind: PieceKind.staticImage,
      );
      expect(post.isMotionPiece, isFalse);
      expect(post.isStaticPiece, isTrue);
      expect(post.canApproveStillAsFinal, isTrue);
      expect(post.canAnimateStillSimple, isTrue);
      expect(post.canConfirmArt, isFalse);
      expect(post.needsMotionFromStill, isFalse);
      expect(post.canAttachMotion, isFalse);
    });

    test('Feed pendente com still no mediaUrl → canApprove', () {
      final post = _post(
        status: PostStatus.pendente,
        format: PostFormat.feed,
        pieceKind: PieceKind.staticImage,
        mediaUrl:
            'https://firebasestorage.googleapis.com/v0/b/x/o/still_ac_feed.jpg',
      );
      expect(post.hasPublishableFinalArt, isTrue);
      expect(post.canApprove, isTrue);
    });
  });

  group('looksLikeVideoUrl / mediaIsStillOnly', () {
    test('mp4/webm são vídeo; jpg/png não', () {
      expect(SocialPost.looksLikeVideoUrl('https://x/a.mp4'), isTrue);
      expect(
        SocialPost.looksLikeVideoUrl('https://x/a.webm?alt=media'),
        isTrue,
      );
      expect(
        SocialPost.looksLikeVideoUrl('https://x/still_ac_feed.jpg'),
        isFalse,
      );
      expect(SocialPost.looksLikeVideoUrl('https://x/art.png'), isFalse);
    });

    test('mediaIsStillOnly só quando mediaUrl == stillUrl', () {
      const jpg = 'https://x/o/same_still.jpg';
      expect(
        _post(status: PostStatus.pendente, stillUrl: jpg, mediaUrl: jpg)
            .mediaIsStillOnly,
        isTrue,
      );
      expect(
        _post(
          status: PostStatus.pendente,
          stillUrl: 'https://x/o/a.jpg',
          mediaUrl: 'https://x/o/b.jpg',
        ).mediaIsStillOnly,
        isFalse,
      );
    });
  });

  group('pastas Envio_IA / kit still', () {
    test('stillKit fica em Envio_IA\\{postId} sem \\Video\\', () {
      final post = _post(status: PostStatus.revisaoStill);
      expect(post.stillKitFolderWindows, endsWith(r'\Envio_IA\flow-test'));
      expect(post.stillKitFolderWindows.contains(r'\Video\'), isFalse);
      expect(post.postsPackageFolderWindows, contains(r'\Envio_IA'));
    });
  });

  group('PostFlowStep.hintPt (copy do fluxo)', () {
    test('arte e publicar batem com still→legenda→vídeo→aprovar', () {
      expect(PostFlowStep.arte.hintPt, contains('Still'));
      expect(PostFlowStep.arte.hintPt, contains('vídeo'));
      expect(PostFlowStep.publicar.hintPt, contains('aprovar'));
    });
  });
}
