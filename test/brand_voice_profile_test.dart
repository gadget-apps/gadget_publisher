import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/brand_voice_profile.dart';
import 'package:gadget_publisher/features/generation/domain/imagineart_credit.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('BrandVoiceProfile / NarratorVoiceProfile', () {
    test('forBrand AC/GAT/DS', () {
      expect(BrandVoiceProfile.forBrand(PostBrand.angelsCare), isNotNull);
      expect(BrandVoiceProfile.forBrand(PostBrand.gadgetApps), isNotNull);
      expect(BrandVoiceProfile.forBrand(PostBrand.diariaSegura), isNull);
      expect(NarratorVoiceProfile.engine, 'imagineart_tts');
      expect(NarratorVoiceProfile.lockLineEn, contains('MALE'));
      expect(NarratorVoiceProfile.lockLinePt, contains('MASCULINA'));
    });

    test('appliesTo exige mascote quando required', () {
      final ac = BrandVoiceProfile.forBrand(PostBrand.angelsCare)!;
      expect(ac.requiresOfficialMascot, isTrue);
      expect(ac.appliesTo(officialMascotOn: false), isFalse);
      expect(ac.appliesTo(officialMascotOn: true), isTrue);
    });

    test('promptAudioLockEn matriz de cast', () {
      expect(
        BrandVoiceProfile.promptAudioLockEn(
          brand: PostBrand.angelsCare,
          voiceCast: VoiceCast.narratorOnly,
          officialMascotOn: false,
        ),
        NarratorVoiceProfile.lockLineEn,
      );
      final mascot = BrandVoiceProfile.promptAudioLockEn(
        brand: PostBrand.angelsCare,
        voiceCast: VoiceCast.mascotOnly,
        officialMascotOn: true,
      );
      expect(mascot, isNot(NarratorVoiceProfile.lockLineEn));
      final beats = BrandVoiceProfile.promptAudioLockEn(
        brand: PostBrand.angelsCare,
        voiceCast: VoiceCast.narratorWithMascotBeats,
        officialMascotOn: true,
      );
      expect(beats, contains('narrator'));
      expect(beats.toLowerCase(), contains('mascot'));
    });

    test('castLockLinePt / ttsStepReasonPt / TTS command', () {
      expect(
        BrandVoiceProfile.castLockLinePt(
          brand: PostBrand.gadgetApps,
          voiceCast: VoiceCast.narratorOnly,
          officialMascotOn: false,
        ),
        contains('NARRADOR'),
      );
      expect(
        BrandVoiceProfile.ttsStepReasonPt(
          brand: PostBrand.angelsCare,
          voiceCast: VoiceCast.mascotOnly,
          officialMascotOn: true,
        ),
        contains('mascote'),
      );
      final cmd = BrandVoiceProfile.imagineArtTtsCommandEn(
        brand: PostBrand.angelsCare,
        voiceCast: VoiceCast.narratorOnly,
        officialMascotOn: false,
        narrationScript: 'Uniforme fixo gera confiança.',
      );
      expect(cmd, contains('TOOL: Text to Speech'));
      expect(cmd, contains('Uniforme fixo gera confiança.'));
    });
  });

  group('ImagineArt credit fallback strings', () {
    test('constantes de fallback', () {
      expect(imagineArtNoCreditFallbackPt, contains('sem saldo'));
      expect(veoFailedCursorFallbackPt, contains('Motion'));
      expect(isImagineArtNoCreditError('no credits'), isTrue);
    });
  });
}
