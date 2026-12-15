import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/generation/domain/generation_service_gates.dart';
import 'package:gadget_publisher/features/queue/domain/posting_schedule_policy.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('gateStoriesStillAspect', () {
    test('9:16 ok', () {
      expect(
        gateStoriesStillAspect(
          format: PostFormat.stories,
          width: 1080,
          height: 1920,
        ),
        isNull,
      );
    });

    test('1:1 Feed barrado', () {
      final msg = gateStoriesStillAspect(
        format: PostFormat.stories,
        width: 1080,
        height: 1080,
      );
      expect(msg, isNotNull);
      expect(msg!.toLowerCase(), contains('1:1'));
    });

    test('Feed format ignora gate', () {
      expect(
        gateStoriesStillAspect(
          format: PostFormat.feed,
          width: 1080,
          height: 1080,
        ),
        isNull,
      );
    });
  });

  group('Stories channels', () {
    test('normalize força só Instagram', () {
      final ch = PostingSchedulePolicy.normalizeChannels(
        PostingSchedulePolicy.defaultChannels,
        format: PostFormat.stories,
      );
      expect(ch, [PostChannel.instagram]);
    });

    test('gateMotionBytes Stories rejeita webm', () {
      final msg = gateMotionBytes(
        bytesEmpty: false,
        fileName: 'clip.webm',
        format: PostFormat.stories,
      );
      expect(msg, isNotNull);
      expect(msg!.toLowerCase(), contains('stories'));
    });
  });
}
