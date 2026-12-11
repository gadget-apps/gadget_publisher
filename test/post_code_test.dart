import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_catalog.dart';
import 'package:gadget_publisher/features/queue/domain/art_engine.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/post_code.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/text_engine.dart';

void main() {
  group('PostBrand.code', () {
    test('três letras por marca', () {
      expect(PostBrand.gadgetApps.code, 'GAT');
      expect(PostBrand.angelsCare.code, 'AGC');
      expect(PostBrand.diariaSegura.code, 'DSG');
    });

    test('fromCode resolve e rejeita lixo', () {
      expect(PostBrand.fromCode('gat'), PostBrand.gadgetApps);
      expect(PostBrand.fromCode('AGC'), PostBrand.angelsCare);
      expect(PostBrand.fromCode('DSG'), PostBrand.diariaSegura);
      expect(PostBrand.fromCode('XYZ'), isNull);
    });
  });

  group('PostCode.format', () {
    test('GAT / AGC / DSG no padrão MARCA-AAAAMMDD-NNN', () {
      final day = DateTime(2026, 12, 10);
      expect(
        PostCode.format(brand: PostBrand.gadgetApps, day: day, sequence: 1),
        'GAT-20261210-001',
      );
      expect(
        PostCode.format(
          brand: PostBrand.angelsCare,
          day: DateTime(2026, 12, 15),
          sequence: 2,
        ),
        'AGC-20261215-002',
      );
      expect(
        PostCode.format(
          brand: PostBrand.angelsCare,
          day: DateTime(2026, 12, 1),
          sequence: 2,
        ),
        'AGC-20261201-002',
      );
      expect(
        PostCode.format(
          brand: PostBrand.diariaSegura,
          day: DateTime(2026, 12, 1),
          sequence: 3,
        ),
        'DSG-20261201-003',
      );
    });

    test('sequência passa de 999 sem truncar', () {
      expect(
        PostCode.format(
          brand: PostBrand.gadgetApps,
          day: DateTime(2026, 1, 2),
          sequence: 1000,
        ),
        'GAT-20260102-1000',
      );
    });

    test('sequence < 1 lança', () {
      expect(
        () => PostCode.format(
          brand: PostBrand.gadgetApps,
          day: DateTime(2026, 12, 10),
          sequence: 0,
        ),
        throwsArgumentError,
      );
    });

    test('controle interno: ocupado/pendente; falha/reprovado libera buraco', () {
      // AGC-001 publicado → próximo no dia 15 é 002.
      // AGC-001 published → next on day 15 is 002.
      expect(PostCode.nextSequence(const [1]), 2);
      expect(
        PostCode.format(
          brand: PostBrand.angelsCare,
          day: DateTime(2026, 12, 15),
          sequence: PostCode.nextSequence(const [1]),
        ),
        'AGC-20261215-002',
      );
      // 002 liberado (falhou/removido) → reusa 002, não pula para 004.
      // 002 freed (failed/removed) → reuse 002, do not jump to 004.
      expect(PostCode.nextSequence(const [1, 3]), 2);
      expect(PostCode.statusCountsTowardSequence(PostStatus.publicado), isTrue);
      expect(PostCode.statusCountsTowardSequence(PostStatus.aprovado), isTrue);
      expect(PostCode.statusCountsTowardSequence(PostStatus.pendente), isTrue);
      expect(PostCode.statusCountsTowardSequence(PostStatus.revisaoStill), isTrue);
      expect(PostCode.statusCountsTowardSequence(PostStatus.rascunho), isFalse);
      expect(
        PostCode.statusCountsTowardSequence(PostStatus.erroGeracao),
        isFalse,
      );
    });
  });

  group('PostCode.parse / isValid', () {
    test('aceita códigos válidos', () {
      expect(PostCode.isValid('GAT-20261210-001'), isTrue);
      final p = PostCode.tryParse('AGC-20261201-002');
      expect(p?.brand, PostBrand.angelsCare);
      expect(p?.yyyymmdd, '20261201');
      expect(p?.sequence, 2);
    });

    test('rejeita IDs legados e lixo', () {
      expect(PostCode.isValid('nVHRhlMw6XNzCRvBkhP5'), isFalse);
      expect(PostCode.isValid('GAT-2026-001'), isFalse);
      expect(PostCode.tryParse('xxx'), isNull);
    });
  });

  group('SocialPost.displayCode / pasta', () {
    SocialPost stub({
      required String id,
      String? postCode,
      PostBrand brand = PostBrand.gadgetApps,
    }) {
      return SocialPost(
        id: id,
        postCode: postCode,
        brand: brand,
        format: PostFormat.feed,
        channels: const [PostChannel.instagram],
        status: PostStatus.pendente,
        origin: PostOrigin.ia,
        caption: 'x',
        captionSuggested: 'x',
        captionEdited: false,
        mediaUrl: null,
        briefing: 'b',
        creativeBrief: const CreativeBrief(
          pieceKind: PieceKind.staticImage,
          useAnjelino: false,
          audioPlan: AudioPlan.none,
          audience: PieceAudience.family,
          objective: 'objetivo de teste suficientemente claro',
          scene: 'cena de teste com fundo e logo definidos',
          hookOnArt: 'Hook',
          supportOnArt: 'Support',
        ),
        imagePrompt: 'p' * 80,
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
        createdAt: DateTime(2026, 12, 10),
      );
    }

    test('displayCode prefere postCode; pasta Envio_IA usa o código', () {
      final p = stub(id: 'GAT-20261210-001', postCode: 'GAT-20261210-001');
      expect(p.displayCode, 'GAT-20261210-001');
      expect(
        p.stillKitFolderWindows,
        endsWith(r'\Envio_IA\GAT-20261210-001'),
      );
      expect(p.handoffObjectsBlockPt, contains('postCode: GAT-20261210-001'));
    });

    test('legado sem postCode mantém id na pasta', () {
      final p = stub(id: 'nVHRhlMw6XNzCRvBkhP5');
      expect(p.displayCode, 'nVHRhlMw6XNzCRvBkhP5');
      expect(
        p.stillKitFolderWindows,
        endsWith(r'\Envio_IA\nVHRhlMw6XNzCRvBkhP5'),
      );
    });
  });
}
