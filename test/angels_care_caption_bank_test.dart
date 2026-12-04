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

  test('banco tem legenda completa com dica concreta', () {
    for (var i = 0; i < AngelsCareCaptionBank.captions.length; i++) {
      final c = AngelsCareCaptionBank.pick(seed: i);
      expect(c.length, greaterThan(400), reason: 'AC-${i + 1} curta demais');
      expect(AngelsCareCaptionBank.isMetaFiller(c), isFalse);
      expect(c.toLowerCase(), contains('angel'));
      expect(c.split('\n\n').length, greaterThanOrEqualTo(4));
    }
  });

  test('ensureConcrete troca filler pelo banco', () {
    final out = AngelsCareCaptionBank.ensureConcrete(
      candidate:
          'Uma dica simples pode tornar o cuidado mais leve, seguro e afetuoso no dia a dia.\n\n'
          'Angel\'s Care — cuidado com presença.\n\n#AngelsCare',
      seed: 1,
    );
    expect(AngelsCareCaptionBank.isMetaFiller(out), isFalse);
    expect(out.length, greaterThan(80));
  });
}
