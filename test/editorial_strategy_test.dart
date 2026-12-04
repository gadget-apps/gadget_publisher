import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/editorial_strategy.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

SocialPost _post({
  required PostBrand brand,
  required PostFormat format,
  required DateTime at,
}) {
  return SocialPost(
    id: '${brand.id}-${format.id}-$at',
    brand: brand,
    format: format,
    channels: const [PostChannel.instagram],
    status: PostStatus.publicado,
    origin: PostOrigin.ia,
    caption: 'x',
    captionSuggested: 'x',
    captionEdited: false,
    mediaUrl: 'https://example.com/x.png',
    briefing: '',
    creativeBrief: const CreativeBrief(
      pieceKind: PieceKind.staticImage,
      useAnjelino: false,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.general,
      objective: 'teste editorial',
      scene: 'cena de teste para estratégia editorial semanais',
      hookOnArt: 'Teste',
    ),
    imagePrompt: '',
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
    createdAt: at,
    generationProvider: null,
  );
}

void main() {
  test('escolhe Reels quando Feed já cumpriu a meta da semana', () {
    final now = DateTime(2026, 11, 25, 12);
    final posts = [
      _post(
        brand: PostBrand.gadgetApps,
        format: PostFormat.feed,
        at: now.subtract(const Duration(days: 1)),
      ),
      _post(
        brand: PostBrand.gadgetApps,
        format: PostFormat.feed,
        at: now.subtract(const Duration(days: 2)),
      ),
    ];
    final decision = EditorialStrategy.decide(
      brand: PostBrand.gadgetApps,
      recentPosts: posts,
      now: now,
    );
    expect(decision.format, PostFormat.reels);
  });

  test('lista formatos em atraso', () {
    final now = DateTime(2026, 11, 25, 12);
    final behind = EditorialStrategy.formatsBehind(
      brand: PostBrand.gadgetApps,
      recentPosts: const [],
      now: now,
    );
    expect(behind, containsAll([PostFormat.feed, PostFormat.reels]));
    expect(behind, isNot(contains(PostFormat.stories)));
  });
}
