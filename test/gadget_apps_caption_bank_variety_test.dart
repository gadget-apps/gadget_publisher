import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/diaria_segura_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/gadget_apps_caption_bank.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_tip_strategy.dart';

void main() {
  test('GAT: 24 pares on-art conectados e cenas alinhadas', () {
    expect(GadgetAppsCaptionBank.onArt.length, 24);
    expect(GadgetAppsCaptionBank.sceneBodies.length, 24);
    expect(GadgetAppsCaptionBank.narrationOpenings.length, 24);
    expect(GadgetAppsCaptionBank.onArtPillars.length, 24);
    expect(GadgetAppsCaptionBank.captions.length, 15);
    expect(GadgetAppsCaptionBank.captionPillars.length, 15);
    final hooks = GadgetAppsCaptionBank.onArt.map((e) => e.hook).toSet();
    expect(hooks.length, 24);
  });

  test('GAT: pelo menos 3 legendas por pilar e todo pilar tem gancho', () {
    for (final p in GatPillar.values) {
      final captions =
          GadgetAppsCaptionBank.captionPillars.where((x) => x == p).length;
      final hooks =
          GadgetAppsCaptionBank.onArtPillars.where((x) => x == p).length;
      expect(captions, greaterThanOrEqualTo(3), reason: p.labelPt);
      expect(hooks, greaterThanOrEqualTo(3), reason: p.labelPt);
    }
  });

  test('GAT: legenda sorteada segue o pilar do gancho da arte', () {
    for (var i = 0; i < GadgetAppsCaptionBank.onArt.length; i++) {
      final hook = GadgetAppsCaptionBank.onArt[i].hook;
      final pillar = GadgetAppsCaptionBank.onArtPillars[i];
      for (var seed = 0; seed < 6; seed++) {
        final c = GadgetAppsCaptionBank.pick(seed: seed, hook: hook);
        final idx = GadgetAppsCaptionBank.captions.indexOf(c);
        expect(GadgetAppsCaptionBank.captionPillars[idx], pillar);
      }
    }
  });

  test('GAT: ciclo de quatro etapas no máximo em uma legenda', () {
    final withCycle = GadgetAppsCaptionBank.captions
        .where((c) => c.contains('desenvolver e implantar') ||
            c.contains('desenvolvimento e implantação'))
        .length;
    expect(withCycle, lessThanOrEqualTo(1));
  });

  test('DS: 16 pares on-art', () {
    expect(DiariaSeguraCaptionBank.onArt.length, 24);
    final a = DiariaSeguraCaptionBank.pickOnArt(seed: 3);
    final b = DiariaSeguraCaptionBank.pickOnArt(seed: 3);
    expect(a.hook, b.hook);
  });

  test('AC: 16 temas tipográficos', () {
    expect(AngelsCareTipStrategy.themes.length, 16);
    final ids = AngelsCareTipStrategy.themes.map((t) => t.id).toSet();
    expect(ids.length, 16);
  });
}
