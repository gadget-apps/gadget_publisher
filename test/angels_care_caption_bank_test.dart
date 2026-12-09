import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/angels_care_caption_bank.dart';

void main() {
  test('rejeita filler meta sem dica concreta', () {
    expect(
      AngelsCareCaptionBank.isMetaFiller(
        'Uma dica simples pode tornar o cuidado mais leve, seguro e afetuoso no dia a dia.',
      ),
      isTrue,
    );
    expect(
      AngelsCareCaptionBank.isMetaFiller('Uma dica de cuidado.'),
      isTrue,
    );
  });

  test('detecta cópia literal do banco (ex.: AC-P02 plantão)', () {
    const bankP02 = 'Cuidador profissional: o que funcionou no turno, anote e passe — '
        'hidratação, humor, recusa, o que acalmou.\n\n'
        'Plantão sem registro vira achismo no próximo. Informação clara é continuidade '
        'do cuidado, não burocracia vazia.\n\n'
        'Use um bloco simples: horário, o que observou, o que fez, o que a família '
        'precisa saber. Entregue no fim do turno — oral e escrito.';
    expect(AngelsCareCaptionBank.looksLikeBankCaption(bankP02), isTrue);
    expect(
      AngelsCareCaptionBank.looksLikeBankCaption(
        'No still, a dica é avisar antes do banho com uma frase calma. '
        'Isso reduz susto e devolve dignidade. Angel\'s Care — cuidado com presença. '
        '#AngelsCare #CuidadoComCarinho #CuidadoIdoso #FamiliaQueCuida',
      ),
      isFalse,
    );
  });

  test('ensureConcrete não devolve banco — exige still+prompt', () {
    expect(
      () => AngelsCareCaptionBank.ensureConcrete(
        candidate:
            'Uma dica simples pode tornar o cuidado mais leve, seguro e afetuoso no dia a dia.\n\n'
            'Angel\'s Care — cuidado com presença.\n\n#AngelsCare',
        seed: 1,
      ),
      throwsStateError,
    );
  });
}
