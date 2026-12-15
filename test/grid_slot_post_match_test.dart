import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/grid_slot_post_match.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

SocialPost _post({
  required String id,
  required DateTime at,
  PostFormat format = PostFormat.reels,
}) {
  return SocialPost(
    id: id,
    brand: PostBrand.angelsCare,
    format: format,
    channels: const [PostChannel.instagram],
    status: PostStatus.pendente,
    origin: PostOrigin.ia,
    caption: 'c' * 50,
    captionSuggested: 'c' * 50,
    captionEdited: false,
    mediaUrl: null,
    briefing: 'b',
    creativeBrief: const CreativeBrief(
      pieceKind: PieceKind.motionVideo,
      useAnjelino: false,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.caregiver,
      objective: 'objetivo de teste suficientemente claro para o brief',
      scene: 'cena de teste com fundo, logo e hierarquia de texto definidos',
      hookOnArt: 'Gancho',
    ),
    imagePrompt: 'prompt',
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
    gridScheduleAt: at,
  );
}

void main() {
  test('prioriza horário exato do slot', () {
    final a = _post(id: 'a', at: DateTime(2026, 12, 23, 11, 30));
    final b = _post(id: 'b', at: DateTime(2026, 12, 23, 19, 0));
    final picked = pickPostForGridSlot(
      candidates: [a, b],
      hour: 19,
      minute: 0,
    );
    expect(picked?.id, 'b');
  });

  test('único candidato serve mesmo com horário diferente', () {
    final a = _post(id: 'only', at: DateTime(2026, 12, 23, 15, 0));
    final picked = pickPostForGridSlot(
      candidates: [a],
      hour: 19,
      minute: 0,
    );
    expect(picked?.id, 'only');
  });

  test('vários sem horário exato → mais perto do slot', () {
    final a = _post(id: 'far', at: DateTime(2026, 12, 23, 8, 0));
    final b = _post(id: 'near', at: DateTime(2026, 12, 23, 18, 30));
    final picked = pickPostForGridSlot(
      candidates: [a, b],
      hour: 19,
      minute: 0,
    );
    expect(picked?.id, 'near');
  });
}
