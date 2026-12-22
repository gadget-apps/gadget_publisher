import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/spoken_narration.dart';

void main() {
  group('SpokenNarration', () {
    test('detecta + e parênteses de meta (caso PLIS)', () {
      const dirty =
          'Ciclo completo + consultoria em processos e orquestração de IA '
          '(padrão banco GAT-01…08).';
      expect(SpokenNarration.hasForbidden(dirty), isTrue);
      final clean = SpokenNarration.sanitize(dirty);
      expect(clean.toLowerCase(), isNot(contains('+')));
      expect(clean.toLowerCase(), isNot(contains('padrão')));
      expect(clean.toLowerCase(), isNot(contains('gat-01')));
      expect(clean, contains('consultoria em processos'));
      expect(clean, contains(' e '));
      expect(SpokenNarration.hasForbidden(clean), isFalse);
    });

    test('seed GAT limpo passa e expande sigla IA para Inteligência Artificial', () {
      const ok =
          'Startup de Inteligência Artificial não se prova em slide. '
          'Se prova em delivery. '
          'Ciclo completo: consultoria em processos e orquestração de Inteligência Artificial.';
      expect(SpokenNarration.hasForbidden(ok), isFalse);
      expect(SpokenNarration.isSpeakable(ok), isTrue);
      expect(SpokenNarration.sanitize(ok), ok);
      expect(
        SpokenNarration.sanitize('Orquestração de IA sem retrabalho.'),
        'Orquestração de Inteligência Artificial sem retrabalho.',
      );
      expect(
        SpokenNarration.sanitize('Ela ia limpar o vidro antes do almoço.'),
        'Ela ia limpar o vidro antes do almoço.',
      );
    });

    test('bloqueia setas e cerquilha', () {
      expect(SpokenNarration.hasForbidden('A → B'), isTrue);
      expect(SpokenNarration.hasForbidden('tag #IA'), isTrue);
      expect(
        SpokenNarration.sanitize('A → B #IA'),
        'A B Inteligência Artificial',
      );
    });

    test('blockReasonPt quando sujo', () {
      final r = SpokenNarration.blockReasonPt('foo + bar (meta)');
      expect(r.toLowerCase(), contains('caractere especial'));
      expect(r.toLowerCase(), contains('bloqueada'));
    });

    test('ensureSigned acrescenta fecho se faltar', () {
      final signed = SpokenNarration.ensureSigned(
        'Método e entrega real no ciclo completo.',
        PostBrand.gadgetApps,
        variationSeed: 0,
      );
      expect(SpokenNarration.hasSignOff(signed, PostBrand.gadgetApps), isTrue);
      expect(
        signed,
        anyOf(
          endsWith('Gadget Apps.'),
          endsWith('Acesse nosso site.'),
          endsWith('O link está na bio.'),
          endsWith('Links na nossa bio.'),
          endsWith('Entre em contato.'),
        ),
      );
    });

    test('ensureSigned não duplica fecho existente', () {
      const withBrand =
          'Se prova em delivery. Ciclo completo. Gadget Apps.';
      expect(
        SpokenNarration.ensureSigned(withBrand, PostBrand.gadgetApps),
        withBrand,
      );
      const withBio = 'Uma dica simples de cuidado. O link está na bio.';
      expect(
        SpokenNarration.ensureSigned(withBio, PostBrand.angelsCare),
        withBio,
      );
      const withContact = 'Fale com a gente. Entre em contato.';
      expect(
        SpokenNarration.ensureSigned(withContact, PostBrand.diariaSegura),
        withContact,
      );
      const withLinks = 'Mais dicas no perfil. Links na nossa bio.';
      expect(
        SpokenNarration.hasSignOff(withLinks, PostBrand.gadgetApps),
        isTrue,
      );
    });
  });
}
