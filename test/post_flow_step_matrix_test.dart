import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/post_flow_step.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

SocialPost _minimal(PostStatus status) {
  return SocialPost(
    id: 'step-$status',
    brand: PostBrand.angelsCare,
    format: PostFormat.reels,
    channels: const [PostChannel.instagram],
    status: status,
    origin: PostOrigin.ia,
    caption: '',
    captionSuggested: '',
    captionEdited: false,
    mediaUrl: null,
    briefing: 'x',
    creativeBrief: const CreativeBrief(
      pieceKind: PieceKind.motionVideo,
      useAnjelino: false,
      audioPlan: AudioPlan.none,
      audience: PieceAudience.caregiver,
      objective: 'objetivo de teste suficientemente claro para o brief',
      scene: 'cena de teste com fundo, logo e hierarquia de texto definidos',
      hookOnArt: 'Gancho de teste',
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
    createdAt: DateTime(2026, 12, 9),
  );
}

void main() {
  group('PostFlowStep.fromPost — matriz completa de status', () {
    final expected = <PostStatus, PostFlowStep>{
      PostStatus.rascunho: PostFlowStep.pedido,
      PostStatus.revisaoPrompt: PostFlowStep.texto,
      PostStatus.gerandoStill: PostFlowStep.arte,
      PostStatus.aguardandoStillCursor: PostFlowStep.arte,
      PostStatus.revisaoStill: PostFlowStep.arte,
      PostStatus.gerando: PostFlowStep.arte,
      PostStatus.aguardandoArteCursor: PostFlowStep.arte,
      PostStatus.erroGeracao: PostFlowStep.arte,
      PostStatus.pendente: PostFlowStep.publicar,
      PostStatus.aprovado: PostFlowStep.publicar,
      PostStatus.publicado: PostFlowStep.publicar,
      PostStatus.usoExterno: PostFlowStep.publicar,
      PostStatus.erro: PostFlowStep.publicar,
    };

    test('cobre todos os PostStatus', () {
      expect(expected.keys.toSet(), PostStatus.values.toSet());
    });

    for (final entry in expected.entries) {
      test('${entry.key.id} → ${entry.value.labelPt}', () {
        expect(PostFlowStep.fromPost(_minimal(entry.key)), entry.value);
      });
    }
  });

  group('hints do operador', () {
    test('números e labels estáveis', () {
      expect(PostFlowStep.pedido.number, 1);
      expect(PostFlowStep.texto.number, 2);
      expect(PostFlowStep.arte.number, 3);
      expect(PostFlowStep.publicar.number, 4);
      expect(PostFlowStep.pedido.labelPt, 'Pedido');
      expect(PostFlowStep.texto.labelPt, 'Texto');
      expect(PostFlowStep.arte.labelPt, 'Arte');
      expect(PostFlowStep.publicar.labelPt, 'Publicar');
    });

    test('hints batem com o fluxo mínimo: prompt → anexar → programar/baixar', () {
      expect(PostFlowStep.arte.hintPt.toLowerCase(), contains('still'));
      expect(PostFlowStep.arte.hintPt, contains('MP4'));
      expect(PostFlowStep.publicar.hintPt.toLowerCase(), contains('programar'));
      expect(PostFlowStep.publicar.hintPt.toLowerCase(), contains('baixar'));
      expect(PostFlowStep.texto.hintPt.toLowerCase(), contains('prompt'));
      expect(PostFlowStep.pedido.hintPt.toLowerCase(), contains('marca'));
    });
  });
}
