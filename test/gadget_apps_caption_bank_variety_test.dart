import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/gadget_apps_caption_bank.dart';

void main() {
  test('banco GAT: legenda, gancho e cena no mesmo comprimento', () {
    expect(GadgetAppsCaptionBank.captions.length, 8);
    expect(
      GadgetAppsCaptionBank.onArt.length,
      GadgetAppsCaptionBank.captions.length,
    );
    expect(
      GadgetAppsCaptionBank.sceneBodies.length,
      GadgetAppsCaptionBank.captions.length,
    );
    expect(
      GadgetAppsCaptionBank.narrationOpenings.length,
      GadgetAppsCaptionBank.captions.length,
    );
  });

  test('sementes diferentes → índices/cenas diferentes na maioria', () {
    final scenes = <String>{};
    for (var s = 0; s < 40; s++) {
      final i = GadgetAppsCaptionBank.indexFor(seed: s * 97 + 3);
      scenes.add(GadgetAppsCaptionBank.sceneBodyForIndex(i));
    }
    expect(scenes.length, greaterThanOrEqualTo(5));
  });

  test('GAT-02 não é a única cena possível', () {
    final gat02 = GadgetAppsCaptionBank.sceneBodyForIndex(1);
    final gat03 = GadgetAppsCaptionBank.sceneBodyForIndex(2);
    expect(gat02, isNot(gat03));
    expect(gat02, contains('war-room técnico limpo'));
    expect(gat03, contains('discovery'));
  });
}
