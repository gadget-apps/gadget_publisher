import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/motion_error_message.dart';

void main() {
  test('Veo person/face vira mensagem PT acionável', () {
    const raw =
        '[firebase_functions/internal] Veo operation error (veo-3.1-generate-001): '
        '{"code":3,"message":"The input image contains content that has been '
        'blocked by your current safety settings for person/face generation. '
        'Support codes: 17301594"} [500]';
    final pt = motionErrorMessagePt(raw);
    expect(pt, contains('bloqueou'));
    expect(pt, contains('Troque o still'));
    expect(pt, isNot(contains('"code":3')));
  });
}
