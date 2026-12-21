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

    test('só o Feed usa LinkedIn', () {
      expect(PostingSchedulePolicy.usesLinkedin(PostFormat.feed), isTrue);
      expect(PostingSchedulePolicy.usesLinkedin(PostFormat.reels), isFalse);
      expect(PostingSchedulePolicy.usesLinkedin(PostFormat.stories), isFalse);
    });

    test('grade: Feed das três marcas ganha LinkedIn uma vez; Reels não', () {
      for (final brand in PostBrand.values) {
        final feed = FixedWeeklyGrid.channelsForGridSlot(
          brand: brand,
          format: PostFormat.feed,
        );
        expect(
          feed.where((c) => c == PostChannel.linkedin).length,
          1,
          reason: brand.code,
        );
        final reels = FixedWeeklyGrid.channelsForGridSlot(
          brand: brand,
          format: PostFormat.reels,
        );
        expect(reels, isNot(contains(PostChannel.linkedin)));
      }
    });

    test('withLinkedin não duplica', () {
      final once = PostingSchedulePolicy.withLinkedin(PostFormat.feed, const [
        PostChannel.facebookPage,
      ]);
      final twice = PostingSchedulePolicy.withLinkedin(PostFormat.feed, once);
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
