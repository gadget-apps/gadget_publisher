import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/generation/domain/text_only_motion_prompt.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

void main() {
  test('motionDirectEn: sem hex na tipografia + logo digital', () {
    final p = TextOnlyMotionPrompt.motionDirectEn(
      brand: PostBrand.gadgetApps,
      hook: 'Começa no problema.',
      support: 'Só então a solução e o build.',
      durationSec: 15,
      format: PostFormat.reels,
      sceneEn: 'War-room com paleta #E67E22 / #2C3E50 na nota de cena.',
      objectiveEn: 'Afirmar método',
    );
    expect(p, contains('Começa no problema.'));
    expect(p, contains('Só então a solução e o build.'));
    expect(p, contains('DIGITAL LOGO LOCK'));
    expect(p, contains('Gadget Apps wordmark'));
    // Hex da cena é stripado; tip não injeta hex.
    // Scene hex is stripped; tip does not inject hex.
    expect(p, isNot(contains('#E67E22')));
    expect(p, isNot(contains('#2C3E50')));
    expect(p, isNot(contains('#AA6523')));
  });

  test('cursorMotionHandoffPt: rodapé Ação sem hex (#…)', () {
    final post = SocialPost(
      id: 'GAT-20261224-008',
      brand: PostBrand.gadgetApps,
      format: PostFormat.reels,
      channels: const [PostChannel.instagram],
      status: PostStatus.revisaoStill,
      origin: PostOrigin.ia,
      caption: 'Legenda de teste motion tipografia animada.',
      captionSuggested: 'Legenda de teste motion tipografia animada.',
      captionEdited: false,
      mediaUrl: null,
      stillUrl: null,
      briefing: 'Quatro etapas',
      creativeBrief: CreativeBrief(
        pieceKind: PieceKind.motionVideo,
        motionStyle: MotionStyle.simpleFromStill,
        useAnjelino: true,
        audioPlan: AudioPlan.none,
        voiceCast: VoiceCast.narratorOnly,
        audience: PieceAudience.b2b,
        objective: 'Afirmar método e entrega',
        scene:
            'Dense B2B delivery scene with four stations and GAT mascot.',
        hookOnArt: 'Quatro etapas.',
        supportOnArt: 'Análise, proposta, build e implantação.',
        videoDuration: VideoDurationPreset.s15,
      ),
      imagePrompt: 'prompt' * 20,
      imagineArtPlan: const ImagineArtPlan(
        steps: [],
        summaryPt: '',
        creditWarningPt: '',
      ),
      artEngine: ArtEngine.cursor,
      textEngine: TextEngine.gemini,
      improvementCount: 0,
      createdByUid: 't',
      createdByEmail: 't@t',
      createdAt: DateTime(2026, 12, 15),
    );
    final h = post.cursorMotionHandoffPt;
    expect(h, contains('Quatro etapas.'));
    expect(h, contains('Análise, proposta, build e implantação.'));
    expect(h, contains('logo digital wordmark'));
    expect(h, isNot(contains('#E67E22')));
    expect(h, isNot(contains('#AA6523')));
    expect(h, isNot(contains(RegExp(r'#[0-9A-Fa-f]{3,8}'))));
  });
}
