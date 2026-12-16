import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/diaria_segura_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/gadget_apps_caption_bank.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_tip_strategy.dart';

void main() {
  test('GAT: 16 pares on-art conectados e cenas alinhadas', () {
    expect(GadgetAppsCaptionBank.onArt.length, 24);
    expect(GadgetAppsCaptionBank.sceneBodies.length, 24);
    expect(GadgetAppsCaptionBank.narrationOpenings.length, 24);
    expect(GadgetAppsCaptionBank.captions.length, 10);
    // Par clássico desconexo removido.
    // Classic disconnected pair removed.
    final hooks = GadgetAppsCaptionBank.onArt.map((e) => e.hook).toSet();
    expect(hooks, isNot(contains('Se prova em delivery.')));
    expect(
      GadgetAppsCaptionBank.onArt.first.hook,
      'Não se prova em slide.',
    );
    expect(
      GadgetAppsCaptionBank.onArt.first.support,
      'Se prova em delivery.',
    );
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
