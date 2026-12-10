import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/caption_lock.dart';

void main() {
  test('CAPTION LOCK usa só o gancho e limpa ENE/legenda longa', () {
    const fullCap =
        'Startup de Inteligência Artificial não se prova em slide. Se prova em delivery.\n\n'
        'O mercado exige velocidade e robustez, mas muitas empresas tropeçam.\n\n'
        'Acesse nosso site: https://gadgetapps-portal.web.app/\n\n'
        '#GadgetApps #InteligenciaArtificial';
    const mixed =
        'CAPTION LOCK (NON-NEGOTIABLE — still must illustrate THIS caption):\n'
        '"$fullCap"\n\n'
        'ENE / COMPOSITION (English only):\n'
        'A clean tech workspace with a sleek desk and GAT mascot.';

    final hook = CaptionLock.illustrationFromCaption(fullCap);
    expect(hook, contains('Se prova em delivery'));
    expect(hook, isNot(contains('O mercado exige')));
    expect(hook, isNot(contains('gadgetapps-portal')));

    final out = CaptionLock.apply(imagePrompt: mixed, caption: fullCap);
    expect(out, contains('"$hook"'));
    expect(out, isNot(contains('O mercado exige velocidade')));
    expect(out, contains('SCENE / COMPOSITION (English instructions only'));
    expect(out, contains('A clean tech workspace'));
    expect(out, isNot(contains('ENE / COMPOSITION (English only)')));
  });
}
