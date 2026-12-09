import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/caption_quality.dart';

void main() {
  group('isCaptionPlaceholder', () {
    test('vazios e oficiais', () {
      expect(isCaptionPlaceholder(''), isTrue);
      expect(isCaptionPlaceholder('\n\t'), isTrue);
      expect(
        isCaptionPlaceholder(
          'A legenda final será gerada automaticamente depois que o still '
          'for aprovado (Gadget Apps).',
        ),
        isTrue,
      );
      expect(
        isCaptionPlaceholder('Revise o prompt; legenda final ao anexar.'),
        isTrue,
      );
    });

    test('conteúdo real', () {
      expect(
        isCaptionPlaceholder(
          'Uniforme fixo gera confiança. Mesmo scrub todos os dias.',
        ),
        isFalse,
      );
    });
  });

  group('isCaptionReadyForApprove', () {
    test('placeholder nunca ready', () {
      expect(
        isCaptionReadyForApprove(
          'A legenda final será gerada automaticamente depois que o still '
          'for aprovado (Angel\'s Care).',
        ),
        isFalse,
      );
    });

    test('texto curto demais não ready', () {
      expect(isCaptionReadyForApprove('oi'), isFalse);
    });

    test('texto com corpo ready', () {
      expect(
        isCaptionReadyForApprove(
          'Uniforme fixo gera confiança e método no plantão profissional.',
        ),
        isTrue,
      );
    });
  });
}
