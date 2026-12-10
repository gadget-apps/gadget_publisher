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

    test('motion style palestra = fullScene', () {
      for (var i = 0; i < 6; i++) {
        expect(
          MotionLectureStrategy.motionStyleForLectureSlot(i),
          MotionStyle.fullScene,
        );
      }
    });

    test('ação visual trava organização e mobilidade', () {
      expect(
        MotionLectureStrategy.visualActionFromNarrationPt(
          'Família: escreva no quadro quem faz o quê na rotina.',
        ),
        contains('organiz'),
      );
      expect(
        MotionLectureStrategy.visualActionFromNarrationPt(
          'Apoie o assistido a caminhar no corredor sem risco de queda.',
        ),
        contains('mobilidade'),
      );
    });

    test('prompt lock EN cita narrador e cena alinhada', () {
      final lock = MotionLectureStrategy.promptLockEn(
        mascotOn: true,
        narrationOrTip: 'Organize a rotina no quadro.',
      );
      expect(lock, contains('LECTURE-FORMAT'));
      expect(lock, contains('NEVER speak'));
      expect(lock, contains('organiz'));
    });
  });
}
