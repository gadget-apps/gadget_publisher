import 'package:flutter_test/flutter_test.dart';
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

    test('seed GAT limpo passa', () {
      const ok =
          'Startup de Inteligência Artificial não se prova em slide. '
          'Se prova em delivery. '
          'Ciclo completo: consultoria em processos e orquestração de IA.';
      expect(SpokenNarration.hasForbidden(ok), isFalse);
      expect(SpokenNarration.isSpeakable(ok), isTrue);
      expect(SpokenNarration.sanitize(ok), ok);
    });

    test('bloqueia setas e cerquilha', () {
      expect(SpokenNarration.hasForbidden('A → B'), isTrue);
      expect(SpokenNarration.hasForbidden('tag #IA'), isTrue);
      expect(SpokenNarration.sanitize('A → B #IA'), 'A B IA');
    });

    test('blockReasonPt quando sujo', () {
      final r = SpokenNarration.blockReasonPt('foo + bar (meta)');
      expect(r.toLowerCase(), contains('caractere especial'));
      expect(r.toLowerCase(), contains('bloqueada'));
    });
  });
}
