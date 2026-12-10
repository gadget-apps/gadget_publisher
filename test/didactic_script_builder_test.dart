import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/didactic_script_builder.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('DidacticScriptBuilder', () {
    test('seções 1–7 + marca/formato', () {
      final brief = CreativeBrief(
        pieceKind: PieceKind.motionVideo,
        useAnjelino: true,
        audioPlan: AudioPlan.narrationOnly,
        audience: PieceAudience.caregiver,
        objective: 'Sinalizar método e segurança no plantão',
        scene: 'Interior acolhedor, cuidadora com scrub claro, logo AC',
        hookOnArt: 'Uniforme fixo gera confiança',
        supportOnArt: 'Mesmo scrub/polo',
        narrationScript: 'No plantão, o mesmo uniforme transmite método.',
        voiceCast: VoiceCast.narratorWithMascotBeats,
      );
      final text = const DidacticScriptBuilder().build(
        brand: PostBrand.angelsCare,
        format: PostFormat.reels,
        brief: brief,
        stillEngine: 'cursor_chat',
      );
      expect(text, contains('ROTEIRO DIDÁTICO'));
      expect(text, contains("Angel's Care"));
      expect(text, contains('Reels'));
      expect(text, contains('1) Objetivo'));
      expect(text, contains('2) Personagens'));
      expect(text, contains('3) Ambiente'));
      expect(text, contains('4) Diretrizes'));
      expect(text, contains('5) Texto na arte'));
      expect(text, contains('6) Áudio'));
      expect(text, contains('formato palestra simples'));
      expect(text, contains('só o NARRADOR fala'));
      expect(text, contains('Uniforme fixo gera confiança'));
      expect(text, contains('Still gerado por'));
      expect(text, contains('cursor_chat'));
    });

    test('audiência família muda cast', () {
      final family = CreativeBrief(
        pieceKind: PieceKind.staticImage,
        useAnjelino: false,
        audioPlan: AudioPlan.none,
        audience: PieceAudience.family,
        objective: 'Orientar a família no cuidado em casa',
        scene: 'Sala residencial com luz de janela e quadro de rotina',
        hookOnArt: 'Rotina visível acalma a casa',
      );
      final text = const DidacticScriptBuilder().build(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
        brief: family,
      );
      expect(text.toLowerCase(), anyOf(contains('família'), contains('familia')));
    });
  });
}
