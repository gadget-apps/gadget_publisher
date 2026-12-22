import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/queue/domain/creative_brief.dart';
import 'package:gadget_publisher/features/queue/domain/fixed_weekly_grid.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('FixedWeeklyGrid YouTube mirror', () {
    test('AC/GAT/DS têm 2 slots YouTube (um por Reels) no mesmo horário', () {
      final yt = FixedWeeklyGrid.slots.where((s) => s.youtubeMirror).toList();
      expect(yt, hasLength(6));
      for (final s in yt) {
        expect(s.format, PostFormat.reels);
        expect(s.hour, 19);
        expect(s.minute, 0);
        expect(s.gridLabel, 'YouTube');
      }
    });

    test('YouTube e Reels dual no mesmo weekday por marca', () {
      expect(
        FixedWeeklyGrid.isYoutubeDualReelsDay(
          brand: PostBrand.angelsCare,
          day: DateTime(2026, 12, 9), // qua
        ),
        isTrue,
      );
      expect(
        FixedWeeklyGrid.isYoutubeDualReelsDay(
          brand: PostBrand.gadgetApps,
          day: DateTime(2026, 12, 10), // qui
        ),
        isTrue,
      );
      expect(
        FixedWeeklyGrid.isYoutubeDualReelsDay(
          brand: PostBrand.diariaSegura,
          day: DateTime(2026, 12, 11), // sex
        ),
        isTrue,
      );
      // DS terça tem Reels mas não é o dual YT.
      // DS Tuesday has Reels but is not the YT dual.
      expect(
        FixedWeeklyGrid.isYoutubeDualReelsDay(
          brand: PostBrand.diariaSegura,
          day: DateTime(2026, 12, 8),
        ),
        isFalse,
      );
    });

    test('channelsForGridSlot inclui YouTube só no Reels dual', () {
      final dual = FixedWeeklyGrid.channelsForGridSlot(
        brand: PostBrand.angelsCare,
        format: PostFormat.reels,
        day: DateTime(2026, 12, 9),
      );
      expect(dual, contains(PostChannel.youtube));
      expect(dual, contains(PostChannel.instagram));

      final feed = FixedWeeklyGrid.channelsForGridSlot(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
        day: DateTime(2026, 12, 9),
      );
      expect(feed, isNot(contains(PostChannel.youtube)));

      final otherReels = FixedWeeklyGrid.channelsForGridSlot(
        brand: PostBrand.diariaSegura,
        format: PostFormat.reels,
        day: DateTime(2026, 12, 8),
      );
      expect(otherReels, isNot(contains(PostChannel.youtube)));
    });

    test('slotsFor no dual lista Reels + YouTube separados', () {
      final slots = FixedWeeklyGrid.slotsFor(
        brand: PostBrand.angelsCare,
        day: DateTime(2026, 12, 9),
      );
      expect(slots, hasLength(2));
      expect(slots.where((s) => !s.isChannelMirror), hasLength(1));
      expect(slots.where((s) => s.youtubeMirror), hasLength(1));
      expect(slots[0].timeLabel, slots[1].timeLabel);
    });

    test('grade automática: Feed=STILL e Reels=MOTION', () {
      expect(
        FixedWeeklyGrid.pieceKindForAutomatedFormat(PostFormat.feed),
        PieceKind.staticImage,
      );
      expect(
        FixedWeeklyGrid.pieceKindForAutomatedFormat(PostFormat.stories),
        PieceKind.staticImage,
      );
      expect(
        FixedWeeklyGrid.pieceKindForAutomatedFormat(PostFormat.reels),
        PieceKind.motionVideo,
      );
    });
  });
}
