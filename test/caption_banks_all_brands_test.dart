import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/angels_care_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/caption_quality.dart';
import 'package:gadget_publisher/features/generation/domain/diaria_segura_caption_bank.dart';
import 'package:gadget_publisher/features/generation/domain/gadget_apps_caption_bank.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_feature_posts.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_tip_strategy.dart';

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
    test('banco tem 15 legendas longas com site e 24 tipografias', () {
      expect(GadgetAppsCaptionBank.captions.length, 15);
      expect(
        GadgetAppsCaptionBank.captions,
        contains(
          startsWith(
            'Ter várias ferramentas de Inteligência Artificial não é o mesmo que usar Inteligência Artificial bem.',
          ),
        ),
      );
      expect(GadgetAppsCaptionBank.onArt.length, 24);
      final siglaIa = RegExp(r'\bIAs?\b');
      for (final c in GadgetAppsCaptionBank.captions) {
        expect(c, contains(GadgetAppsCaptionBank.siteUrl));
        expect(c, contains('#GadgetApps'));
        expect(c.length, greaterThan(280));
        expect(siglaIa.hasMatch(c), isFalse, reason: c);
      }
      for (var i = 0; i < GadgetAppsCaptionBank.onArt.length; i++) {
        final a = GadgetAppsCaptionBank.onArt[i];
        final n = GadgetAppsCaptionBank.narrationForIndex(i);
        expect(siglaIa.hasMatch(a.hook), isFalse, reason: a.hook);
        expect(siglaIa.hasMatch(a.support), isFalse, reason: a.support);
        expect(siglaIa.hasMatch(n), isFalse, reason: n);
      }
      for (final t in [...AngelsCareTipStrategy.themes, ...AngelsCareFeaturePosts.themes]) {
        expect(siglaIa.hasMatch(t.hookOnArt), isFalse, reason: t.id);
        expect(siglaIa.hasMatch(t.supportOnArt), isFalse, reason: t.id);
        expect(siglaIa.hasMatch(t.narration), isFalse, reason: t.id);
        if (t.fixedCaption != null) {
          expect(siglaIa.hasMatch(t.fixedCaption!), isFalse, reason: t.id);
        }
      }
    });

    test('expandAiAbbreviationPt expande IA/IAs preservando o verbo ia', () {
      expect(
        expandAiAbbreviationPt('A IA responde o que é padrão. #IA'),
        'A Inteligência Artificial responde o que é padrão. #InteligenciaArtificial',
      );
      expect(
        expandAiAbbreviationPt('Ela ia limpar a bancada todos os dias.'),
        'Ela ia limpar a bancada todos os dias.',
      );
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
