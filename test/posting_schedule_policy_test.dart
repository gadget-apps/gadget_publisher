import "package:flutter_test/flutter_test.dart";
import "package:gadget_publisher/features/queue/domain/posting_schedule_policy.dart";
import "package:gadget_publisher/features/queue/domain/social_post.dart";

void main() {
  test("sugere horario futuro em janela de pico", () {
    final now = DateTime(2026, 11, 30, 9, 0); // segunda 09:00
    final s = PostingSchedulePolicy.suggestNext(
      brand: PostBrand.angelsCare,
      format: PostFormat.feed,
      channels: const [],
      recentSameBrand: const [],
      now: now,
    );
    expect(s.when.isAfter(now), true);
    expect(s.when.hour, anyOf(11, 12, 18, 19, 20));
    expect(s.channelLabels, contains("Instagram"));
  });
}
