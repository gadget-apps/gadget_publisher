import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/queue/domain/angels_care_tip_strategy.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';
import 'package:gadget_publisher/features/queue/domain/weekly_creative_mix.dart';

void main() {
  group('WeeklyCreativeMix', () {
    test('3 slots Meta por marca AC/GAT/DS', () {
      expect(
        WeeklyCreativeMix.metaSlots(PostBrand.angelsCare, DateTime(2027, 1, 5)),
        hasLength(3),
      );
      expect(
        WeeklyCreativeMix.metaSlots(PostBrand.gadgetApps, DateTime(2027, 1, 5)),
        hasLength(3),
      );
      expect(
        WeeklyCreativeMix.metaSlots(
          PostBrand.diariaSegura,
          DateTime(2027, 1, 5),
        ),
        hasLength(3),
      );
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
        expect(p.motionStyle, MotionStyle.simpleFromStill);
        seen.add(p.audioPlan);
      }
      expect(
        seen,
        containsAll([AudioPlan.narrationOnly, AudioPlan.musicAndNarration]),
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

    test('AC: dica do banco inteiro por slot; audiência segue a dica', () {
      // Cada pedido novo varia o conceito (banco inteiro) — a lente não é fixa.
      // Each new request varies the concept (full bank) — the lens is not fixed.
      for (var i = 0; i < 3; i++) {
        final p = WeeklyCreativeMix.planAt(
          brand: PostBrand.angelsCare,
          format: PostFormat.feed,
          slotIndex: i,
          slotCount: 3,
          weekSalt: 0,
        );
        expect(p.acTip, isNotNull);
        expect(p.audience, p.acTip!.audience);
      }
    });

    test('AC lensForSlot rotaciona família → profissional → ponte', () {
      final lenses = {
        for (var i = 0; i < 3; i++)
          AngelsCareTipStrategy.lensForSlot(slotIndex: i, weekSalt: 0),
      };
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
