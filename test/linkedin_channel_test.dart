import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/queue/domain/fixed_weekly_grid.dart';
import 'package:gadget_publisher/features/queue/domain/posting_schedule_policy.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('LinkedIn', () {
    test('canal linkedin é reconhecido', () {
      expect(PostChannel.tryParse('linkedin'), PostChannel.linkedin);
      expect(PostChannel.linkedin.label, 'LinkedIn');
    });

    test('AGC e GAT no Feed usam LinkedIn', () {
      expect(
        PostingSchedulePolicy.brandUsesLinkedin(
          PostBrand.angelsCare,
          PostFormat.feed,
        ),
        isTrue,
      );
      expect(
        PostingSchedulePolicy.brandUsesLinkedin(
          PostBrand.gadgetApps,
          PostFormat.feed,
        ),
        isTrue,
      );
      for (final b in [PostBrand.diariaSegura]) {
        expect(
          PostingSchedulePolicy.brandUsesLinkedin(b, PostFormat.feed),
          isFalse,
        );
      }
      for (final f in [PostFormat.reels, PostFormat.stories]) {
        expect(
          PostingSchedulePolicy.brandUsesLinkedin(PostBrand.angelsCare, f),
          isFalse,
        );
      }
    });

    test('grade: AGC e GAT Feed ganham LinkedIn uma vez; DS e Reels não', () {
      final agcFeed = FixedWeeklyGrid.channelsForGridSlot(
        brand: PostBrand.angelsCare,
        format: PostFormat.feed,
      );
      expect(agcFeed.where((c) => c == PostChannel.linkedin).length, 1);
      final gatFeed = FixedWeeklyGrid.channelsForGridSlot(
        brand: PostBrand.gadgetApps,
        format: PostFormat.feed,
      );
      expect(gatFeed.where((c) => c == PostChannel.linkedin).length, 1);
      final dsFeed = FixedWeeklyGrid.channelsForGridSlot(
        brand: PostBrand.diariaSegura,
        format: PostFormat.feed,
      );
      expect(dsFeed, isNot(contains(PostChannel.linkedin)));
      final agcReels = FixedWeeklyGrid.channelsForGridSlot(
        brand: PostBrand.angelsCare,
        format: PostFormat.reels,
      );
      expect(agcReels, isNot(contains(PostChannel.linkedin)));
    });

    test('withLinkedin não duplica', () {
      final once = PostingSchedulePolicy.withLinkedin(
        PostBrand.angelsCare,
        PostFormat.feed,
        const [PostChannel.facebookPage],
      );
      final twice = PostingSchedulePolicy.withLinkedin(
        PostBrand.angelsCare,
        PostFormat.feed,
        once,
      );
      expect(twice, once);
    });

    test('Stories nunca leva LinkedIn', () {
      final c = PostingSchedulePolicy.normalizeChannels(const [
        PostChannel.linkedin,
      ], format: PostFormat.stories);
      expect(c, [PostChannel.instagram]);
    });
  });
}
