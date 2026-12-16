import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

SocialPost _post({
  required PostStatus status,
  String imagePrompt = '',
  String? mediaUrl,
  String? generationProvider,
}) {
  return SocialPost(
    id: 'x',
    brand: PostBrand.gadgetApps,
    format: PostFormat.feed,
    channels: const [PostChannel.instagram],
    status: status,
    origin: PostOrigin.ia,
    caption: '',
    captionSuggested: '',
    captionEdited: false,
    mediaUrl: mediaUrl,
    briefing: '',
    creativeBrief: const CreativeBrief(
      pieceKind: PieceKind.staticImage,
      useAnjelino: false,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.b2b,
      objective: 'objetivo de teste suficientemente claro',
      scene: 'cena de teste com fundo, logo e hierarquia de texto definidos',
      hookOnArt: 'Gancho',
    ),
    imagePrompt: imagePrompt,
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
    createdAt: DateTime(2026, 11, 26),
    generationProvider: generationProvider,
  );
}

void main() {
  test('stub/local pode excluir mesmo pendente', () {
    expect(
      _post(
        status: PostStatus.pendente,
        mediaUrl: 'https://placehold.co/1080x1080/png',
        generationProvider: 'local_stub→gemini+imagineart',
      ).canDeletePermanently,
      isTrue,
    );
    expect(
      _post(status: PostStatus.revisaoPrompt).canDeletePermanently,
      isTrue,
    );
  });

  test('arte ImagineArt real bloqueia exclusão', () {
    expect(
      _post(
        status: PostStatus.pendente,
        mediaUrl: 'https://firebasestorage.googleapis.com/v0/b/x/o/art.png',
        generationProvider: 'imagineart',
      ).canDeletePermanently,
      isFalse,
    );
  });

  test('arte anexada de IA externa (MP4/still) não trava exclusão', () {
    for (final provider in [
      'motion→external_attach+theme_mux',
      'motion→external_attach_silent',
      'still→attached',
      null,
    ]) {
      expect(
        _post(
          status: PostStatus.aprovado,
          mediaUrl: 'https://firebasestorage.googleapis.com/v0/b/x/o/art.mp4',
          generationProvider: provider,
        ).canDeletePermanently,
        isTrue,
        reason: 'provider=$provider',
      );
    }
  });

  test('publicado (sucesso) nunca pode excluir do histórico', () {
    expect(
      _post(
        status: PostStatus.publicado,
        mediaUrl: null,
        generationProvider: 'cursor_chat',
      ).canDeletePermanently,
      isFalse,
    );
  });

  test('erro de publicação não bloqueia exclusão por “já publicado”', () {
    expect(
      _post(
        status: PostStatus.erro,
        mediaUrl: null,
        generationProvider: 'cursor_chat',
      ).canDeletePermanently,
      isTrue,
    );
  });
}
