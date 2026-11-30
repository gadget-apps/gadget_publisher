import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_router.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

CreativeBrief _solid({
  PieceKind pieceKind = PieceKind.staticImage,
  bool useAnjelino = false,
  bool useTalkingAvatar = false,
  AudioPlan audioPlan = AudioPlan.none,
  PieceAudience audience = PieceAudience.b2b,
  String musicMood = '',
  String narrationScript = '',
}) {
  return CreativeBrief(
    pieceKind: pieceKind,
    useAnjelino: useAnjelino,
    useTalkingAvatar: useTalkingAvatar,
    audioPlan: audioPlan,
    audience: audience,
    objective:
        'Explicar com clareza o benefício principal desta peça para o público certo',
    scene:
        'Composição limpa com fundo de marca, logo no canto superior direito, '
        'texto hierárquico na metade inferior e margem segura',
    hookOnArt: 'Clareza que converte',
    musicMood: musicMood,
    narrationScript: narrationScript,
  );
}

void main() {
  const router = ImagineArtRouter();

  test('Feed estático GAT → Create Image (+ Upscale) com confiança alta', () {
    final decision = router.decideAndNormalize(
      brand: PostBrand.gadgetApps,
      format: PostFormat.feed,
      creativeBrief: _solid(),
    );
    expect(
      decision.plan.steps.map((s) => s.capability),
      containsAll([
        ImagineArtCapability.createImage,
        ImagineArtCapability.imageUpscale,
      ]),
    );
    expect(decision.plan.canSpendCredits, isTrue);
    expect(decision.plan.confidence, DecisionConfidence.high);
  });

  test('Reels força Motion mesmo se brief veio estático', () {
    final decision = router.decideAndNormalize(
      brand: PostBrand.diariaSegura,
      format: PostFormat.reels,
      creativeBrief: _solid(
        audience: PieceAudience.diarista,
        audioPlan: AudioPlan.musicOnly,
        musicMood: 'instrumento leve, sem letra, ritmo calmo',
      ),
    );
    expect(decision.brief.pieceKind, PieceKind.motionVideo);
    expect(
      decision.plan.steps.map((s) => s.capability),
      containsAll([
        ImagineArtCapability.createImage,
        ImagineArtCapability.imageToVideo,
        ImagineArtCapability.music,
      ]),
    );
  });

  test('Avatar falante → Avatar Studio', () {
    final plan = router.decide(
      brand: PostBrand.gadgetApps,
      format: PostFormat.reels,
      creativeBrief: _solid(
        pieceKind: PieceKind.motionVideo,
        useTalkingAvatar: true,
        audioPlan: AudioPlan.narrationOnly,
        narrationScript:
            'Análise do problema, proposta da solução, desenvolvimento e implantação.',
      ),
    );
    expect(
      plan.steps.map((s) => s.capability),
      contains(ImagineArtCapability.avatarStudio),
    );
  });

  test('Anjelino + avatar → Style Reference + TTS (sem Avatar Studio)', () {
    final decision = router.decideAndNormalize(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      creativeBrief: _solid(
        useAnjelino: true,
        useTalkingAvatar: true,
        audioPlan: AudioPlan.narrationOnly,
        audience: PieceAudience.mixedCare,
        narrationScript:
            'Família e cuidador se encontram no Angel\'s Care com organização e acolhimento.',
      ),
    );
    final caps = decision.plan.steps.map((s) => s.capability).toList();
    expect(caps, contains(ImagineArtCapability.styleReference));
    expect(caps, contains(ImagineArtCapability.textToSpeech));
    expect(caps, isNot(contains(ImagineArtCapability.avatarStudio)));
  });

  test('cena vaga bloqueia gasto de crédito', () {
    final plan = router.decide(
      brand: PostBrand.gadgetApps,
      format: PostFormat.feed,
      creativeBrief: const CreativeBrief(
        pieceKind: PieceKind.staticImage,
        useAnjelino: false,
        audioPlan: AudioPlan.none,
        audience: PieceAudience.b2b,
        objective: 'Fazer algo legal e moderno para o post',
        scene: 'cena bonita',
        hookOnArt: 'Oi',
      ),
    );
    expect(plan.canSpendCredits, isFalse);
    expect(plan.confidence, DecisionConfidence.low);
    expect(plan.blockersPt, isNotEmpty);
  });
}
