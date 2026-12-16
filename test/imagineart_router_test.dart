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
  VideoDurationPreset videoDuration = VideoDurationPreset.s5,
  MotionStyle motionStyle = MotionStyle.fullScene,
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
    videoDuration: videoDuration,
    motionStyle: motionStyle,
  );
}

void main() {
  const router = ImagineArtRouter();

  test('Feed estático GAT → Create Image (+ Upscale) com confiança alta', () {
    final decision = router.decideAndNormalize(
      brand: PostBrand.gadgetApps,
      format: PostFormat.feed,
      // Mascote já ligado evita auto-fix que baixa a confiança para média.
      // Mascot already on avoids auto-fix that drops confidence to medium.
      creativeBrief: _solid(useAnjelino: true),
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

  test('Animação simples: I2V + SFX sem Create Image; Feed mantém motion', () {
    final decision = router.decideAndNormalize(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      creativeBrief: _solid(
        pieceKind: PieceKind.motionVideo,
        audience: PieceAudience.mixedCare,
        audioPlan: AudioPlan.musicOnly,
        musicMood: 'SFX curto, digital, sem letra, fade rápido',
        videoDuration: VideoDurationPreset.s5,
        motionStyle: MotionStyle.simpleFromStill,
      ),
    );
    expect(decision.brief.pieceKind, PieceKind.motionVideo);
    expect(decision.brief.motionStyle, MotionStyle.simpleFromStill);
    expect(decision.brief.videoDuration.seconds, 5);
    final caps = decision.plan.steps.map((s) => s.capability).toList();
    expect(caps, contains(ImagineArtCapability.imageToVideo));
    expect(caps, contains(ImagineArtCapability.soundEffects));
    expect(caps, isNot(contains(ImagineArtCapability.createImage)));
    expect(caps, isNot(contains(ImagineArtCapability.music)));
    expect(decision.plan.summaryPt, contains('5s'));
    expect(decision.plan.canSpendCredits, isTrue);
  });

  test('CreativeBrief serializa duração e estilo de motion', () {
    final brief = _solid(
      pieceKind: PieceKind.motionVideo,
      audioPlan: AudioPlan.musicOnly,
      musicMood: 'instrumento leve, sem letra, ritmo calmo',
      videoDuration: VideoDurationPreset.s8,
      motionStyle: MotionStyle.simpleFromStill,
    );
    final roundTrip = CreativeBrief.fromMap(brief.toMap());
    expect(roundTrip.videoDuration, VideoDurationPreset.s8);
    expect(roundTrip.videoDuration.seconds, 8);
    expect(roundTrip.motionStyle, MotionStyle.simpleFromStill);
    expect(brief.toMap()['videoDurationSeconds'], 8);
  });

  test('VoiceCast auto: narrador sem mascote; mascote 5s; dual 15s', () {
    expect(
      VoiceCast.suggest(
        brand: PostBrand.gadgetApps,
        officialMascotOn: false,
        audioPlan: AudioPlan.narrationOnly,
        duration: VideoDurationPreset.s15,
      ),
      VoiceCast.narratorOnly,
    );
    expect(
      VoiceCast.suggest(
        brand: PostBrand.gadgetApps,
        officialMascotOn: true,
        audioPlan: AudioPlan.musicAndNarration,
        duration: VideoDurationPreset.s5,
      ),
      VoiceCast.mascotOnly,
    );
    expect(
      VoiceCast.suggest(
        brand: PostBrand.angelsCare,
        officialMascotOn: true,
        audioPlan: AudioPlan.narrationOnly,
        duration: VideoDurationPreset.s15,
      ),
      VoiceCast.narratorWithMascotBeats,
    );
    // DS também permite mascote oficial → 15s + narração = narrador + beats.
    // DS also allows official mascot → 15s + narration = narrator + beats.
    expect(
      VoiceCast.suggest(
        brand: PostBrand.diariaSegura,
        officialMascotOn: true,
        audioPlan: AudioPlan.narrationOnly,
        duration: VideoDurationPreset.s15,
      ),
      VoiceCast.narratorWithMascotBeats,
    );
    expect(
      VoiceCast.suggest(
        brand: PostBrand.diariaSegura,
        officialMascotOn: false,
        audioPlan: AudioPlan.narrationOnly,
        duration: VideoDurationPreset.s15,
      ),
      VoiceCast.narratorOnly,
    );
  });

  test('CreativeBrief serializa voiceCast', () {
    final brief = _solid(
      audioPlan: AudioPlan.narrationOnly,
    ).copyWith(voiceCast: VoiceCast.narratorWithMascotBeats, useAnjelino: true);
    final roundTrip = CreativeBrief.fromMap(brief.toMap());
    expect(roundTrip.voiceCast, VoiceCast.narratorWithMascotBeats);
    expect(brief.toMap()['voiceCast'], 'narrator_with_mascot_beats');
  });

  test('asSimpleStillAnimation flipa peça para motion simples', () {
    final next = _solid().asSimpleStillAnimation(
      duration: VideoDurationPreset.s15,
    );
    expect(next.pieceKind, PieceKind.motionVideo);
    expect(next.motionStyle, MotionStyle.simpleFromStill);
    expect(next.videoDuration, VideoDurationPreset.s15);
    // MP4 externo sempre mudo; o tema entra depois no Publisher.
    // External MP4 is always silent; the theme is added later by the Publisher.
    expect(next.audioPlan, AudioPlan.none);
    expect(next.useTalkingAvatar, isFalse);
  });

  test('asSimpleStillAnimation zera narração (vídeo mudo)', () {
    final next = _solid(
      audioPlan: AudioPlan.narrationOnly,
      narrationScript: 'Uniforme fixo gera confiança no cuidado.',
    ).asSimpleStillAnimation();
    expect(next.audioPlan, AudioPlan.none);
    expect(next.narrationScript, isEmpty);
  });
}
