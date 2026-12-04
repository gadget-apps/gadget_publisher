import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_credit.dart';

void main() {
  group('isImagineArtNoCreditError', () {
    test('detecta 402 e frases de saldo', () {
      expect(isImagineArtNoCreditError('ImagineArt 402: Payment Required'), isTrue);
      expect(isImagineArtNoCreditError('insufficient credits'), isTrue);
      expect(isImagineArtNoCreditError('sem saldo na conta'), isTrue);
      expect(isImagineArtNoCreditError('resource-exhausted'), isTrue);
      expect(isImagineArtNoCreditError('timeout polling'), isFalse);
      expect(isImagineArtNoCreditError('prompt curto demais'), isFalse);
    });
  });
}
