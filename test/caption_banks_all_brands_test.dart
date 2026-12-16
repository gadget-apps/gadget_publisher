import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/angels_care_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/diaria_segura_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/gadget_apps_caption_bank.dart';

void main() {
  group('DiariaSeguraCaptionBank API', () {
    test('isMetaFiller', () {
      expect(DiariaSeguraCaptionBank.isMetaFiller('curto'), isTrue);
      expect(
        DiariaSeguraCaptionBank.isMetaFiller(
          'Uma dica simples pode facilitar o dia a dia da diarista com rotina.',
        ),
        isTrue,
      );
      expect(
        DiariaSeguraCaptionBank.isMetaFiller(
          'Luvas certas evitam alergia na pele. Troque o par entre cômodos '
          'e mantenha o kit de limpeza organizado para a próxima diária.',
        ),
        isFalse,
      );
    });

    test('pick determinístico por seed', () {
      final a = DiariaSeguraCaptionBank.pick(seed: 42);
      final b = DiariaSeguraCaptionBank.pick(seed: 42);
      expect(a, b);
      expect(a.length, greaterThan(80));
    });
  });

  group('GadgetAppsCaptionBank API', () {
    test('banco tem 10 legendas longas com site e 24 tipografias', () {
      expect(GadgetAppsCaptionBank.captions.length, 10);
      expect(
        GadgetAppsCaptionBank.captions,
        contains(startsWith('Método claro. Execução de ponta a ponta.')),
      );
      expect(
        GadgetAppsCaptionBank.captions,
        contains(startsWith('Quatro etapas bem definidas. Nenhum atalho entre o problema e a entrega.')),
      );
      expect(GadgetAppsCaptionBank.onArt.length, 24);
      for (final c in GadgetAppsCaptionBank.captions) {
        expect(c, contains(GadgetAppsCaptionBank.siteUrl));
        expect(c, contains('#GadgetApps'));
        expect(c.length, greaterThan(280));
      }
    });

    test('pick cicla', () {
      final a = GadgetAppsCaptionBank.pick(seed: 1);
      final b = GadgetAppsCaptionBank.pick(seed: 1);
      expect(a, b);
    });
  });

  group('AngelsCareCaptionBank API — ensureConcrete', () {
    test('aceita legenda longa concreta', () {
      const good = 'Uniforme fixo gera confiança no plantão profissional. '
          'O mesmo scrub todos os dias organiza a rotina e transmite '
          'segurança para a família que chega em casa. Método, presença '
          'e previsibilidade — quem reconhece o padrão confia no cuidado. '
          'Na Angel\'s Care o profissional chega com método. '
          '#AngelsCare #CuidadoComCarinho #CuidadoIdoso';
      expect(good.length >= 280, isTrue);
      expect(
        AngelsCareCaptionBank.ensureConcrete(candidate: good),
        good.trim(),
      );
    });

    test('rejeita meta filler', () {
      expect(
        () => AngelsCareCaptionBank.ensureConcrete(
          candidate: 'Uma dica simples pode tornar o cuidado mais leve.',
        ),
        throwsStateError,
      );
    });
  });
}
