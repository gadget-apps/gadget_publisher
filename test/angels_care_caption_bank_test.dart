import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/angels_care_caption_bank.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_tip_strategy.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';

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

  test('pick por audiência muda o público na abertura', () {
    final fam = AngelsCareCaptionBank.pick(
      audience: PieceAudience.family,
      seed: 0,
    );
    final pro = AngelsCareCaptionBank.pick(
      audience: PieceAudience.caregiver,
      seed: 0,
    );
    expect(fam.toLowerCase(), contains('família'));
    expect(pro.toLowerCase(), contains('cuidador profissional'));
  });

  test('pick com excludeText não devolve a mesma', () {
    final first = AngelsCareCaptionBank.pick(
      lens: AngelsCareTipLens.family,
      seed: 0,
    );
    final second = AngelsCareCaptionBank.pick(
      lens: AngelsCareTipLens.family,
      seed: 0,
      excludeText: first,
    );
    expect(second, isNot(first));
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
