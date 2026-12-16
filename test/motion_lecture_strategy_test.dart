import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/motion_lecture_strategy.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('MotionLectureStrategy', () {
    test('áudio motion sempre inclui narrador', () {
      for (var i = 0; i < 9; i++) {
        final a = MotionLectureStrategy.audioForMotionSlot(i);
        expect(a.needsNarration, isTrue);
        expect(a, isNot(AudioPlan.musicOnly));
        expect(a, isNot(AudioPlan.none));
      }
    });

    test('mascote motion ~2/3 (OFF só no índice %3==2)', () {
      var on = 0;
      for (var i = 0; i < 3; i++) {
        if (MotionLectureStrategy.preferMascotForMotionSlot(
          brand: PostBrand.angelsCare,
          slotIndex: i,
        )) {
          on++;
        }
      }
      expect(on, 2);
      expect(
        MotionLectureStrategy.preferMascotForMotionSlot(
          brand: PostBrand.angelsCare,
          slotIndex: 2,
        ),
        isFalse,
      );
    });

    test('motion style palestra = tipografia animada (simpleFromStill)', () {
      for (var i = 0; i < 6; i++) {
        expect(
          MotionLectureStrategy.motionStyleForLectureSlot(i),
          MotionStyle.simpleFromStill,
        );
      }
    });

    test('ação visual trava organização e mobilidade', () {
      expect(
        MotionLectureStrategy.visualActionFromNarrationPt(
          'Família: escreva no quadro quem faz o quê na rotina.',
        ),
        contains('organiza'),
      );
      expect(
        MotionLectureStrategy.visualActionFromNarrationPt(
          'Apoie o assistido a caminhar no corredor sem risco de queda.',
        ),
        contains('mobilidade'),
      );
    });

    test('fundo contextual de mobilidade é real desfocado', () {
      final bg = MotionLectureStrategy.backgroundPlateFromNarrationPt(
        'Apoie o assistido a caminhar no corredor sem risco de queda.',
      );
      expect(bg.toLowerCase(), contains('desfocado'));
      expect(bg.toLowerCase(), contains('caminh'));
    });

    test('prompt lock EN prioriza marca e fundo secundário', () {
      final lock = MotionLectureStrategy.promptLockEn(
        mascotOn: true,
        narrationOrTip: 'Organize a rotina no quadro.',
      );
      expect(lock, contains('SIMPLE LECTURE-FORMAT'));
      expect(lock, contains('NEVER speak'));
      expect(lock, contains('BACKGROUND plate'));
      expect(lock, contains('blurred'));
      expect(lock, contains('organiza'));
    });
  });
}
