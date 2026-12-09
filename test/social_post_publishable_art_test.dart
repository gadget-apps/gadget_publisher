import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

SocialPost _post({
  required PieceKind kind,
  required PostFormat format,
  required PostStatus status,
  String? mediaUrl,
  String? stillUrl,
  String? generationProvider,
}) {
  return SocialPost(
    id: 'art',
    brand: PostBrand.angelsCare,
    format: format,
    channels: const [PostChannel.instagram],
    status: status,
    origin: PostOrigin.ia,
    caption: 'Legenda de teste com corpo suficiente para não ser thin.',
    captionSuggested: 'Legenda de teste com corpo suficiente para não ser thin.',
    captionEdited: false,
    mediaUrl: mediaUrl,
    stillUrl: stillUrl,
    briefing: 'b',
    creativeBrief: CreativeBrief(
      pieceKind: kind,
      useAnjelino: false,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.caregiver,
      objective: 'objetivo de teste suficientemente claro para o brief',
      scene: 'cena de teste com fundo, logo e hierarquia de texto definidos',
      hookOnArt: 'Gancho',
    ),
    imagePrompt: 'p' * 80,
    imagineArtPlan: const ImagineArtPlan(
      steps: [],
      summaryPt: '',
      creditWarningPt: '',
    ),
    artEngine: ArtEngine.imagineArt,
    textEngine: TextEngine.gemini,
    improvementCount: 0,
    createdByUid: 't',
    createdByEmail: 't@t',
    createdAt: DateTime(2026, 12, 9),
    generationProvider: generationProvider,
  );
}

void main() {
  group('hasPublishableFinalArt', () {
    test('STILL: qualquer mediaUrl não vazia serve', () {
      final post = _post(
        kind: PieceKind.staticImage,
        format: PostFormat.feed,
        status: PostStatus.pendente,
        mediaUrl: 'https://x/still.jpg',
      );
      expect(post.hasPublishableFinalArt, isTrue);
      expect(post.canApprove, isTrue);
    });

    test('STILL: sem mediaUrl não publica', () {
      final post = _post(
        kind: PieceKind.staticImage,
        format: PostFormat.feed,
        status: PostStatus.pendente,
      );
      expect(post.hasPublishableFinalArt, isFalse);
      expect(post.canApprove, isFalse);
    });

    test('MOTION: JPEG não publica; MP4 publica', () {
      final jpeg = _post(
        kind: PieceKind.motionVideo,
        format: PostFormat.reels,
        status: PostStatus.pendente,
        stillUrl: 'https://x/still.jpg',
        mediaUrl: 'https://x/still.jpg',
      );
      expect(jpeg.hasPublishableFinalArt, isFalse);
      expect(jpeg.canApprove, isFalse);

      final mp4 = _post(
        kind: PieceKind.motionVideo,
        format: PostFormat.reels,
        status: PostStatus.pendente,
        stillUrl: 'https://x/still.jpg',
        mediaUrl: 'https://x/v.mp4',
      );
      expect(mp4.hasPublishableFinalArt, isTrue);
      expect(mp4.canApprove, isTrue);
    });

    test('MOTION: media vazia não publica', () {
      final post = _post(
        kind: PieceKind.motionVideo,
        format: PostFormat.reels,
        status: PostStatus.pendente,
        stillUrl: 'https://x/still.jpg',
      );
      expect(post.hasPublishableFinalArt, isFalse);
    });
  });

  group('canRejectAndRemount / canImprove', () {
    test('reprova em revisaoStill, pendente e erroGeracao', () {
      for (final s in [
        PostStatus.revisaoStill,
        PostStatus.pendente,
        PostStatus.erroGeracao,
      ]) {
        expect(
          _post(
            kind: PieceKind.motionVideo,
            format: PostFormat.reels,
            status: s,
            stillUrl: 'https://x/s.jpg',
          ).canRejectAndRemount,
          isTrue,
          reason: '$s',
        );
      }
      expect(
        _post(
          kind: PieceKind.motionVideo,
          format: PostFormat.reels,
          status: PostStatus.publicado,
        ).canRejectAndRemount,
        isFalse,
      );
    });

    test('canImprove respeita teto e status', () {
      final ok = _post(
        kind: PieceKind.motionVideo,
        format: PostFormat.reels,
        status: PostStatus.revisaoStill,
        stillUrl: 'https://x/s.jpg',
      );
      expect(ok.canImprove, isTrue);
      expect(SocialPost.maxImprovements, 3);
    });
  });

  group('needsMotionFromStill ↔ hasPublishableFinalArt', () {
    test('MOTION revisaoStill com still: precisa motion; sem arte final', () {
      final post = _post(
        kind: PieceKind.motionVideo,
        format: PostFormat.reels,
        status: PostStatus.revisaoStill,
        stillUrl: 'https://x/still.jpg',
      );
      expect(post.needsMotionFromStill, isTrue);
      expect(post.hasPublishableFinalArt, isFalse);
      expect(post.canApprove, isFalse);
      expect(post.canAttachMotion, isTrue);
    });

    test('MOTION pendente+MP4: não precisa motion; arte final ok', () {
      final post = _post(
        kind: PieceKind.motionVideo,
        format: PostFormat.reels,
        status: PostStatus.pendente,
        stillUrl: 'https://x/still.jpg',
        mediaUrl: 'https://x/v.mp4',
      );
      expect(post.needsMotionFromStill, isFalse);
      expect(post.hasPublishableFinalArt, isTrue);
      expect(post.canApprove, isTrue);
      expect(post.canAttachMotion, isFalse);
      expect(post.canReplaceAttachedMotion, isTrue);
    });

    test('STILL nunca needsMotionFromStill', () {
      final post = _post(
        kind: PieceKind.staticImage,
        format: PostFormat.feed,
        status: PostStatus.revisaoStill,
        stillUrl: 'https://x/still.jpg',
      );
      expect(post.needsMotionFromStill, isFalse);
      expect(post.canAttachMotion, isFalse);
    });
  });

  group('looksLikeVideoUrl — bordas', () {
    final video = [
      'https://cdn/x.mp4',
      'https://cdn/x.MP4',
      'https://cdn/x.webm',
      'https://cdn/x.mov',
      'https://cdn/x.m4v',
      'https://firebasestorage.googleapis.com/v0/b/b/o/a.mp4?alt=media',
      'https://x/o/file?contentType=video%2Fmp4',
    ];
    final image = [
      'https://cdn/x.jpg',
      'https://cdn/x.jpeg',
      'https://cdn/x.png',
      'https://cdn/x.webp',
      'https://cdn/x.gif',
      'https://cdn/x.jpg?alt=media&token=1',
      '',
      'not-a-url',
    ];

    for (final u in video) {
      test('vídeo: $u', () {
        expect(SocialPost.looksLikeVideoUrl(u), isTrue);
      });
    }
    for (final u in image) {
      test('não-vídeo: ${u.isEmpty ? "(vazio)" : u}', () {
        expect(SocialPost.looksLikeVideoUrl(u), isFalse);
      });
    }
  });
}
