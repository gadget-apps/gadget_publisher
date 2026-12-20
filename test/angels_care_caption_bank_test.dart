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
    const bankP02 = 'Cuidador profissional: no fim do turno, conte ao colega o que funcionou — '
        'se bebeu água, se recusou algo, o que acalmou.\n\n'
        'Plantão sem conversa vira achismo no próximo turno. Duas frases claras '
        'dão continuidade ao cuidado.\n\n'
        'Fale com quem chega antes de sair.';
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
