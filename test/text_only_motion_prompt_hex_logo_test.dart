import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/text_only_motion_prompt.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  test('motionDirectEn: sem hex na tipografia + logo digital', () {
    final p = TextOnlyMotionPrompt.motionDirectEn(
      brand: PostBrand.gadgetApps,
      hook: 'Começa no problema.',
      support: 'Só então a solução e o build.',
      durationSec: 15,
      format: PostFormat.reels,
      sceneEn: 'War-room com paleta #E67E22 / #2C3E50 na nota de cena.',
      objectiveEn: 'Afirmar método',
    );
    expect(p, contains('Começa no problema.'));
    expect(p, contains('Só então a solução e o build.'));
    expect(p, contains('DIGITAL LOGO LOCK'));
    expect(p, contains('Gadget Apps wordmark'));
    // Hex da cena é stripado; tip não injeta hex.
    // Scene hex is stripped; tip does not inject hex.
    expect(p, isNot(contains('#E67E22')));
    expect(p, isNot(contains('#2C3E50')));
    expect(p, isNot(contains('#AA6523')));
  });
}
