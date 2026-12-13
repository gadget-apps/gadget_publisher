import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/angels_care_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/caption_quality.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/post_flow_step.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

/// Contrato: prompt → anexar arte validada → programar (domínio puro).
/// Contract: prompt → attach validated art → schedule (pure domain).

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
  group('fluxo mínimo MOTION: prompt → anexar MP4 → programar', () {
    test('1) revisaoPrompt: prompt pronto + anexar MP4; sem aprovações', () {
      final p = _snap(
        status: PostStatus.revisaoPrompt,
        stillUrl: null,
        caption: captionPendingStillPlaceholder("Angel's Care"),
      );
      expect(PostFlowStep.fromPost(p), PostFlowStep.texto);
      expect(p.canConfirmStill, isFalse);
      expect(p.canApproveStillAsFinal, isFalse);
      expect(p.canRejectAndRemount, isFalse);
      expect(p.canAttachCursorStill, isFalse);
      expect(p.canAttachMotion, isTrue);
      expect(p.canApprove, isFalse);
    });

    test('2) pendente + MP4: programar', () {
      final p = _snap(
        status: PostStatus.pendente,
        stillUrl: null,
        mediaUrl: _mp4,
        caption: _cfFallbackCaptionAc(),
      );
      expect(PostFlowStep.fromPost(p), PostFlowStep.publicar);
      expect(p.hasPublishableFinalArt, isTrue);
      expect(p.canApprove, isTrue);
      expect(p.canAttachMotion, isFalse);
      expect(p.canReplaceAttachedMotion, isTrue);
    });

    test('3) pendente com JPEG no lugar do MP4: ainda anexa motion', () {
      final p = _snap(
        status: PostStatus.pendente,
        stillUrl: _still,
        mediaUrl: _still,
        caption: _cfFallbackCaptionAc(),
      );
      expect(p.hasPublishableFinalArt, isFalse);
      expect(p.canApprove, isFalse);
      expect(p.canAttachMotion, isTrue);
    });
  });

  group('fluxo mínimo STILL: prompt → anexar imagem → programar', () {
    test('revisaoPrompt feed: anexar still; sem aprovar texto', () {
      final p = _snap(
        status: PostStatus.revisaoPrompt,
        format: PostFormat.feed,
        pieceKind: PieceKind.staticImage,
        stillUrl: null,
      );
      expect(p.isStaticPiece, isTrue);
      expect(p.canConfirmStill, isFalse);
      expect(p.canAttachCursorStill, isTrue);
      expect(p.canAttachMotion, isFalse);
      expect(p.canApproveStillAsFinal, isFalse);
    });

    test('pendente feed com media=still: programar', () {
      final p = _snap(
        status: PostStatus.pendente,
        format: PostFormat.feed,
        pieceKind: PieceKind.staticImage,
        stillUrl: _still,
        mediaUrl: _still,
        caption: _cfFallbackCaptionAc(),
        generationProvider: 'still→attached',
      );
      expect(p.hasPublishableFinalArt, isTrue);
      expect(p.canApprove, isTrue);
      expect(p.canApproveStillAsFinal, isFalse);
    });

    test('legado revisaoStill + stillUrl: ainda programável', () {
      final p = _snap(
        status: PostStatus.revisaoStill,
        format: PostFormat.feed,
        pieceKind: PieceKind.staticImage,
        stillUrl: _still,
        caption: _cfFallbackCaptionAc(),
      );
      expect(p.canApprove, isTrue);
      expect(p.canApproveStillAsFinal, isFalse);
      expect(p.canReplaceAttachedStill, isTrue);
    });
  });

  group('qualidade de legenda (ainda usada após anexar)', () {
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
      expect(AngelsCareCaptionBank.looksLikeBankCaption(wrong), isTrue);
    });
  });

  group('hints das etapas', () {
    test('pipeline prompt → anexar → programar', () {
      expect(PostFlowStep.values.length, 4);
      expect(PostFlowStep.texto.hintPt.toLowerCase(), contains('prompt'));
      expect(PostFlowStep.arte.hintPt.toLowerCase(), contains('anexe'));
      expect(PostFlowStep.publicar.hintPt.toLowerCase(), contains('programar'));
    });
  });
}
