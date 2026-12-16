import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/image_prompt_builder.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  const builder = ImagePromptBuilder();

  int count(String hay, String needle) =>
      RegExp(RegExp.escape(needle)).allMatches(hay).length;

  test('contrato técnico: menor, sem misturar marcas no QUALITY', () {
    for (final brand in PostBrand.values) {
      final brief = CreativeBrief.defaultsFor(
        brand: brand,
        format: PostFormat.feed,
      ).copyWith(
        objective: 'Show a clear tip for the brand audience this week',
        scene:
            'Warm Brazilian living room, soft daylight, one clear focus subject',
        hookOnArt: 'Dica do dia',
        supportOnArt: 'Com carinho e clareza',
      );
      final p = builder
          .buildWithPlan(
            brand: brand,
            format: PostFormat.feed,
            briefing: 'tip of the week',
            creativeBrief: brief,
          )
          .prompt;

      // ignore: avoid_print
      print('${brand.label}: ${p.length} chars · '
          'CROSS×${count(p, 'CROSS-POST CONSISTENCY')} · '
          'LOGO×${count(p, 'LOGO HARD LOCK')}');
      expect(p, contains('NEGATIVES (${brand.label} only)'));
      expect(p, contains('every art engine'));
      expect(p, isNot(contains("If Angel's Care")));
      expect(p, isNot(contains('If Gadget Apps')));
      // CROSS-POST só no BRAND IDENTITY (1×), não no prefácio/cena/quality.
      // CROSS-POST only in BRAND IDENTITY (1×), not preamble/scene/quality.
      expect(count(p, 'CROSS-POST CONSISTENCY'), lessThanOrEqualTo(1));
      expect(count(p, 'LOGO HARD LOCK'), lessThanOrEqualTo(1));
      // Teto subiu com os locks de tipografia/logo digital (era 16000).
      // Ceiling raised with the tip-typography/digital-logo locks (was 16000).
      expect(p.length, lessThan(21000));
    }

    final gat = builder.build(
      brand: PostBrand.gadgetApps,
      format: PostFormat.feed,
      briefing: 'tip',
      creativeBrief: CreativeBrief.defaultsFor(
        brand: PostBrand.gadgetApps,
        format: PostFormat.feed,
      ).copyWith(
        objective: 'Show a clear B2B tip with clean workspace focus',
        scene: 'Clean modern desk with laptop and bold typography hierarchy',
        hookOnArt: 'Método claro',
      ),
    );
    expect(gat, isNot(contains('LINO WARDROBE LOCK')));
    expect(gat, isNot(contains('CAREGIVER UNIFORM LOOK LOCK')));
    expect(gat, isNot(contains('Diária navy')));
  });
}
