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
    expect(prompt, contains('LANGUAGE RULE'));
    expect(prompt, contains('BRAND IDENTITY'));
    expect(prompt, contains('#E67E22'));
    expect(prompt, contains('Anjelino'));
    expect(prompt, contains('Dois lados. Um lugar.'));
    expect(prompt, contains('IMAGINEART PIPELINE'));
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
    expect(prompt, contains('FORBIDDEN: Anjelino'));
    expect(prompt, contains('#2C3E50'));
    expect(prompt, contains('Image to Video'));
    expect(prompt, contains('TASK:'));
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
}
