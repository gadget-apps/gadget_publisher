import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_tip_strategy.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/weekly_creative_mix.dart';

void main() {
  group('WeeklyCreativeMix', () {
    test('3 slots Meta por marca AC/GAT/DS', () {
      expect(WeeklyCreativeMix.metaSlots(PostBrand.angelsCare), hasLength(3));
      expect(WeeklyCreativeMix.metaSlots(PostBrand.gadgetApps), hasLength(3));
      expect(WeeklyCreativeMix.metaSlots(PostBrand.diariaSegura), hasLength(3));
    });

    test('áudio motion palestra: narrador sempre (± cama); sem musicOnly', () {
      final seen = <AudioPlan>{};
      for (var i = 0; i < 3; i++) {
        final p = WeeklyCreativeMix.planAt(
          brand: PostBrand.gadgetApps,
          format: PostFormat.reels,
          slotIndex: i,
          slotCount: 3,
        );
        expect(p.motion, isTrue);
        expect(p.audioPlan.needsNarration, isTrue);
        expect(p.audioPlan, isNot(AudioPlan.musicOnly));
        expect(p.useTalkingAvatar, isFalse);
        expect(p.motionStyle, MotionStyle.fullScene);
        seen.add(p.audioPlan);
      }
      expect(
        seen,
        containsAll([
          AudioPlan.narrationOnly,
          AudioPlan.musicAndNarration,
        ]),
      );
    });

    test('avatar falante nunca vem no mix automático (anti lip-sync)', () {
      for (var i = 0; i < 9; i++) {
        final p = WeeklyCreativeMix.planAt(
          brand: PostBrand.angelsCare,
          format: PostFormat.reels,
          slotIndex: i,
          slotCount: 3,
        );
        expect(p.useTalkingAvatar, isFalse);
      }
    });

    test('still pares ON; motion palestra mascote ~2/3', () {
      // Feed i=0 still ON; i=1 motion ON; i=2 still ON → 3/3 neste salt.
      // Feed i=0 still ON; i=1 motion ON; i=2 still ON → 3/3 for this salt.
      var feedOn = 0;
      for (var i = 0; i < 3; i++) {
        final p = WeeklyCreativeMix.planAt(
          brand: PostBrand.angelsCare,
          format: PostFormat.feed,
          slotIndex: i,
          slotCount: 3,
        );
        if (p.useOfficialMascot) feedOn++;
      }
      expect(feedOn, 3);

      var reelsOn = 0;
      for (var i = 0; i < 3; i++) {
        final p = WeeklyCreativeMix.planAt(
          brand: PostBrand.angelsCare,
          format: PostFormat.reels,
          slotIndex: i,
          slotCount: 3,
        );
        expect(p.motion, isTrue);
        if (p.useOfficialMascot) reelsOn++;
      }
      expect(reelsOn, 2); // OFF só em i%3==2
    });

    test('Feed Tue 11:30 AC resolve índice e plano estável', () {
      final day = DateTime(2026, 12, 8); // terça
      final p = WeeklyCreativeMix.planFor(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
        day: day,
        timeLabel: '11:30',
      );
      expect(p, isNotNull);
      expect(p!.slotCount, 3);
    });

    test('AC semana: 1 família + 1 profissional + 1 ponte', () {
      final lenses = <AngelsCareTipLens>{};
      for (var i = 0; i < 3; i++) {
        final p = WeeklyCreativeMix.planAt(
          brand: PostBrand.angelsCare,
          format: PostFormat.feed,
          slotIndex: i,
          slotCount: 3,
          weekSalt: 0,
        );
        expect(p.acTip, isNotNull);
        lenses.add(p.acTip!.lens);
        expect(p.audience, p.acTip!.audience);
      }
      expect(
        lenses,
        containsAll([
          AngelsCareTipLens.family,
          AngelsCareTipLens.caregiver,
          AngelsCareTipLens.both,
        ]),
      );
    });
  });
}
