import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/image_prompt_builder.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  const builder = ImagePromptBuilder();

  test('prompt AC em inglês inclui paleta, Anjelino e gancho PT', () {
    final prompt = builder.build(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      briefing: 'lançamento',
      creativeBrief: const CreativeBrief(
        pieceKind: PieceKind.staticImage,
        useAnjelino: true,
        audioPlan: AudioPlan.none,
        audience: PieceAudience.mixedCare,
        objective:
            'Apresentar o encontro dos dois lados no lançamento do Angel\'s Care',
        scene:
            'Sala creme com luz de janela suave; Anjelino centro-baixo em corpo inteiro; '
            'logo Angel\'s Care no canto superior direito; faixa de texto na base',
        hookOnArt: 'Dois lados. Um lugar.',
        supportOnArt: 'Família e cuidador no mesmo app',
      ),
    );
    expect(prompt, contains('GOLDEN RULE'));
    expect(prompt, contains('CROSS-POST CONSISTENCY LOCK'));
    expect(prompt, contains('LANGUAGE RULE'));
    expect(prompt, contains('every art engine'));
    expect(prompt, contains('BRAND IDENTITY'));
    expect(prompt, contains("NEGATIVES (Angel's Care only)"));
    expect(prompt, contains('#E67E22'));
    expect(prompt, contains('Anjelino'));
    expect(prompt, contains('Dois lados. Um lugar.'));
    expect(prompt, contains('IMAGINEART PIPELINE'));
    expect(prompt, contains('LINO WARDROBE LOCK'));
    expect(prompt, contains('orange hoodie'));
    expect(prompt, contains('approximately 1.50'));
    expect(prompt, contains('CAREGIVER UNIFORM LOOK LOCK'));
    expect(prompt, contains('80+'));
    expect(prompt, isNot(contains('If Gadget Apps')));
    expect(prompt, isNot(contains('FORBIDDEN: Anjelino')));
  });

  test('prompt GAT em inglês proíbe Anjelino', () {
    final prompt = builder.build(
      brand: PostBrand.gadgetApps,
      format: PostFormat.reels,
      briefing: '',
      creativeBrief: const CreativeBrief(
        pieceKind: PieceKind.motionVideo,
        useAnjelino: false,
        audioPlan: AudioPlan.musicOnly,
        audience: PieceAudience.b2b,
        objective:
            'Mostrar o método análise → proposta → desenvolvimento → entrega',
        scene:
            'Workspace limpo com notebook, tipografia bold moderna e wordmark/foguete oficiais',
        hookOnArt: 'Método, não improviso',
        musicMood: 'eletrônico leve, sem letra, ritmo constante',
      ),
    );
    expect(prompt, contains('DIGITAL LOGO LOCK'));
    expect(prompt, contains('TASK:'));
    expect(prompt, contains('VISIBLE TEXT ONLY'));
    // Hex não pode ir no prompt de tip — a IA free pinta na tela.
    // Hex must not enter tip prompt — free AI paints it on screen.
    expect(prompt, isNot(contains('#E67E22')));
    expect(prompt, isNot(contains('#AA6523')));
    expect(prompt, contains('missing digital logo overlay'));
  });

  test('recusa brief incompleto / vago', () {
    expect(
      () => builder.build(
        brand: PostBrand.diariaSegura,
        format: PostFormat.feed,
        briefing: '',
        creativeBrief: const CreativeBrief(
          pieceKind: PieceKind.staticImage,
          useAnjelino: false,
          audioPlan: AudioPlan.none,
          audience: PieceAudience.diarista,
          objective: 'curto',
          scene: 'cena curta',
          hookOnArt: '',
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('animação simples: prompt pede I2V leve + SFX e duração', () {
    final prompt = builder.build(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      briefing: '',
      creativeBrief: const CreativeBrief(
        pieceKind: PieceKind.motionVideo,
        useAnjelino: false,
        audioPlan: AudioPlan.musicOnly,
        audience: PieceAudience.general,
        objective:
            'Animar o still de contratos digitais com micro-movimento dos objetos',
        scene:
            'Still aprovado 1:1 com smartphone, documento flutuante, puzzle e tipografia '
            'já travados; animar só objetos com float e shimmer',
        hookOnArt: 'Segurança jurídica',
        musicMood: 'SFX curto, digital, sem letra, fade rápido',
        videoDuration: VideoDurationPreset.s5,
        motionStyle: MotionStyle.simpleFromStill,
      ),
    );
    expect(prompt, contains('SIMPLE STILL ANIMATION (5s)'));
    expect(prompt, contains('short SFX only'));
    expect(prompt, contains('Image to Video'));
    expect(prompt, contains('Sound Effects'));
    expect(prompt, contains('FIRST frame'));
    expect(prompt, contains('LAST frame'));
    expect(prompt, contains('MOTION TEXT HOLD'));
    expect(prompt.toLowerCase(), isNot(contains('text fade')));
  });

  test('motion não-simples: sem text fade; tipografia até o último frame', () {
    final prompt = builder.build(
      brand: PostBrand.angelsCare,
      format: PostFormat.reels,
      briefing: '',
      creativeBrief: const CreativeBrief(
        pieceKind: PieceKind.motionVideo,
        useAnjelino: false,
        audioPlan: AudioPlan.narrationOnly,
        audience: PieceAudience.caregiver,
        objective:
            'Mostrar confiança do uniforme profissional no cuidado domiciliar',
        scene:
            'Cuidadora de scrub azul com idosa no sofá; tipografia PT-BR no topo',
        hookOnArt: 'Uniforme fixo gera confiança',
        narrationScript:
            'O uniforme profissional transmite segurança para a família.',
        videoDuration: VideoDurationPreset.s8,
        motionStyle: MotionStyle.fullScene,
      ),
    );
    expect(prompt, contains('SIMPLE LECTURE-FORMAT MOTION/VIDEO'));
    expect(prompt, contains('SIMPLE LECTURE-FORMAT VIDEO'));
    expect(prompt, contains('blurred'));
    expect(prompt, contains('off-camera'));
    expect(prompt, contains('FIRST frame'));
    expect(prompt, contains('LAST frame'));
    expect(prompt, contains('MOTION TEXT HOLD'));
    expect(
      prompt,
      anyOf(
        contains('Acesse nosso site.'),
        contains('O link está na bio.'),
        contains('Links na nossa bio.'),
        contains('Entre em contato.'),
        contains("Angel's Care."),
      ),
    );
    expect(prompt.toLowerCase(), isNot(contains('text fade')));
  });

  test('AC: lock de tipografia da dica obrigatória (não só cena)', () {
    final prompt = builder.build(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      briefing: '',
      creativeBrief: const CreativeBrief(
        pieceKind: PieceKind.staticImage,
        useAnjelino: true,
        audioPlan: AudioPlan.none,
        audience: PieceAudience.family,
        objective: 'Dica para a família avisar o próximo gesto em casa',
        scene: 'Sala residencial com Lino e família fotoreal',
        hookOnArt: 'Avise com carinho o que vem a seguir.',
        supportOnArt: 'Em casa, uma frase calma muda o dia.',
      ),
    );
    expect(prompt, contains("ANGEL'S CARE TIP TYPOGRAPHY LOCK"));
    expect(prompt, contains('TIP SCENE CONTEXT LOCK'));
    expect(prompt, contains('HARD FAIL'));
    expect(prompt, contains('Avise com carinho o que vem a seguir.'));
    expect(prompt, contains('not writing on objects'));
    expect(prompt, contains('lifestyle scene only'));
    expect(prompt, contains('ACTING this tip'));
  });
}
