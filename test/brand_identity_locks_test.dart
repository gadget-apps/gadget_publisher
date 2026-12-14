import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/brand_golden_rule.dart';
import 'package:gadget_publisher/features/generation/domain/brand_visual_profile.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/scene_direction.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('BrandGoldenRule', () {
    test('preamble é curto e brand-only; locks longos ficam no BRAND IDENTITY', () {
      final preamble = BrandGoldenRule.promptPreambleEn(PostBrand.angelsCare);
      expect(preamble, contains('GOLDEN RULE'));
      expect(preamble, contains('EXECUTION-ONLY'));
      expect(preamble, contains('CASTING LOCK'));
      expect(preamble, contains("ONLY FOR: Angel's Care"));
      expect(preamble, isNot(contains('LINO WARDROBE LOCK')));
      expect(preamble, isNot(contains('GAT MASCOT LOCK')));
      expect(preamble, isNot(contains('70+')));
    });

    test('preamble GAT/DS não carrega locks exclusivos do Lino', () {
      final gat = BrandGoldenRule.promptPreambleEn(PostBrand.gadgetApps);
      final ds = BrandGoldenRule.promptPreambleEn(PostBrand.diariaSegura);
      expect(gat, contains('ONLY FOR: Gadget Apps'));
      expect(ds, contains('ONLY FOR: DiáriaSegura'));
      expect(gat, isNot(contains('LINO WARDROBE LOCK')));
      expect(ds, isNot(contains('CAREGIVER UNIFORM LOOK LOCK')));
      expect(gat, isNot(contains('GAT MASCOT LOCK')));
      expect(ds, isNot(contains('GAT MASCOT LOCK')));
    });

    test('negatives AC não misturam GAT/DS; GAT não mistura AC', () {
      final ac = BrandGoldenRule.negativesEn(
        brand: PostBrand.angelsCare,
        mascotOn: true,
      );
      final gat = BrandGoldenRule.negativesEn(
        brand: PostBrand.gadgetApps,
        mascotOn: true,
      );
      expect(ac, contains('Lino ON'));
      expect(ac, isNot(contains('GAT mascot')));
      expect(ac, isNot(contains('Diária navy')));
      expect(gat, contains('GAT mascot v3'));
      expect(gat, isNot(contains('Caregiver:')));
      expect(gat, isNot(contains('Diária navy')));
    });
  });

  group('BrandVisualProfile', () {
    test('AC profile trava série, uniforme e 80+', () {
      final block = BrandVisualProfile.forBrand(PostBrand.angelsCare).toPromptBlock(
        brief: CreativeBrief.defaultsFor(
          brand: PostBrand.angelsCare,
          format: PostFormat.feed,
        ).copyWith(useAnjelino: true),
      );
      expect(block, contains('CROSS-POST CONSISTENCY LOCK'));
      expect(block, contains('LINO WARDROBE LOCK'));
      expect(block, contains('80+'));
      expect(block, contains('CAREGIVER UNIFORM LOOK LOCK'));
      expect(block, contains('light denim'));
    });

    test('GAT profile trava proporção e wardrobe B2B', () {
      final block = BrandVisualProfile.forBrand(PostBrand.gadgetApps).toPromptBlock(
        brief: CreativeBrief.defaultsFor(
          brand: PostBrand.gadgetApps,
          format: PostFormat.feed,
        ).copyWith(useAnjelino: true),
      );
      expect(block, contains('CROSS-POST CONSISTENCY LOCK'));
      expect(block, contains('GAT PRO WARDROBE LOCK'));
      expect(block, contains('45–55%'));
      expect(block, contains('black visor'));
      expect(block, contains('simple white rounded'));
      expect(block, contains('approved v3 matrices'));
      expect(block, contains('MUST be white'));
    });

    test('DS profile trava wardrobe da diarista e série', () {
      final block = BrandVisualProfile.forBrand(PostBrand.diariaSegura).toPromptBlock(
        brief: CreativeBrief.defaultsFor(
          brand: PostBrand.diariaSegura,
          format: PostFormat.feed,
        ),
      );
      expect(block, contains('DIARISTA WARDROBE LOCK'));
      expect(block, contains('CROSS-POST CONSISTENCY LOCK'));
      expect(block, contains('Diária navy'));
    });
  });

  group('SceneDirection', () {
    test('cena aponta identidade sem recolar essays de lock', () {
      final brief = CreativeBrief.defaultsFor(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
      ).copyWith(useAnjelino: true);
      final direction = SceneDirection.defaultsFor(
        brand: PostBrand.angelsCare,
        brief: brief,
      );
      final block = direction.toPromptBlockEn();
      expect(block, contains('SCENE DIRECTION'));
      expect(block, contains('BRAND IDENTITY'));
      expect(block, contains('80+'));
      expect(block, isNot(contains('CROSS-POST CONSISTENCY LOCK')));
      expect(block, isNot(contains('LINO WARDROBE LOCK')));
      expect(block, isNot(contains('CAREGIVER UNIFORM LOOK LOCK')));
      expect(block, isNot(contains('70+')));
    });

    test('cast AC por audiência: cuidador|família|ponte (sem misturar à toa)', () {
      final base = CreativeBrief.defaultsFor(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
      );
      final caregiver = SceneDirection.defaultsFor(
        brand: PostBrand.angelsCare,
        brief: base.copyWith(audience: PieceAudience.caregiver),
      );
      expect(
        caregiver.personas.map((p) => p.roleId),
        ['caregiver', 'elderly'],
      );

      final family = SceneDirection.defaultsFor(
        brand: PostBrand.angelsCare,
        brief: base.copyWith(audience: PieceAudience.family),
      );
      // Dica família: cuidador + assistido + familiar observador (toque = só cuidador).
      // Family tip: caregiver + elderly + observing family (care-touch = caregiver only).
      expect(
        family.personas.map((p) => p.roleId),
        ['caregiver', 'elderly', 'family'],
      );

      final bridge = SceneDirection.defaultsFor(
        brand: PostBrand.angelsCare,
        brief: base.copyWith(audience: PieceAudience.mixedCare),
      );
      expect(
        bridge.personas.map((p) => p.roleId),
        ['caregiver', 'elderly', 'family'],
      );
    });

    test('mascote default OFF no brief', () {
      final ac = CreativeBrief.defaultsFor(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
      );
      final gat = CreativeBrief.defaultsFor(
        brand: PostBrand.gadgetApps,
        format: PostFormat.feed,
      );
      expect(ac.useAnjelino, isFalse);
      expect(gat.useAnjelino, isFalse);
    });
  });
}
