import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/queue/domain/fixed_weekly_grid.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  group('FixedWeeklyGrid Threads mirror', () {
    test('cada Feed da grade tem espelho Threads no mesmo horário', () {
      final feeds = FixedWeeklyGrid.slots
          .where((s) => s.format == PostFormat.feed && !s.isChannelMirror)
          .toList();
      final threads = FixedWeeklyGrid.slots
          .where((s) => s.threadsMirror)
          .toList();
      expect(threads, hasLength(feeds.length));
      for (final f in feeds) {
        expect(
          threads.any(
            (t) =>
                t.brand == f.brand &&
                t.weekday == f.weekday &&
                t.hour == f.hour &&
                t.minute == f.minute &&
                t.gridLabel == 'Threads',
          ),
          isTrue,
        );
      }
    });

    test('channelsForGridSlot inclui Threads no Feed', () {
      final feed = FixedWeeklyGrid.channelsForGridSlot(
        brand: PostBrand.gadgetApps,
        format: PostFormat.feed,
        day: DateTime(2026, 12, 9),
      );
      expect(feed, contains(PostChannel.threads));
      expect(feed, contains(PostChannel.facebookPage));
      expect(feed, contains(PostChannel.instagram));
      expect(feed, isNot(contains(PostChannel.youtube)));
    });

    test('slotsFor no dia de Feed do AGC lista Feed + Threads + LinkedIn', () {
      final slots = FixedWeeklyGrid.slotsFor(
        brand: PostBrand.angelsCare,
        day: DateTime(2027, 1, 5), // ter Feed
      );
      expect(slots, hasLength(3));
      expect(slots.where((s) => !s.isChannelMirror), hasLength(1));
      expect(slots.where((s) => s.threadsMirror), hasLength(1));
      expect(slots.where((s) => s.linkedinMirror), hasLength(1));
      expect(slots.map((s) => s.timeLabel).toSet(), hasLength(1));
    });

    test('LinkedIn não aparece em dias antes de 21/12/2026', () {
      final before = FixedWeeklyGrid.slotsFor(
        brand: PostBrand.angelsCare,
        day: DateTime(2026, 12, 8), // ter Feed, antes do início
      );
      expect(before.where((s) => s.linkedinMirror), isEmpty);
      expect(before.where((s) => s.threadsMirror), hasLength(1));
      final from = FixedWeeklyGrid.slotsFor(
        brand: PostBrand.angelsCare,
        day: DateTime(2026, 12, 22), // ter Feed, depois do início
      );
      expect(from.where((s) => s.linkedinMirror), hasLength(1));
    });

    test('LinkedIn só espelha o Feed do AGC e da GAT (DS não tem)', () {
      final linkedin = FixedWeeklyGrid.slots.where((s) => s.linkedinMirror);
      expect(linkedin, isNotEmpty);
      expect(linkedin.every((s) => s.brand != PostBrand.diariaSegura), isTrue);
      expect(
        linkedin.where((s) => s.brand == PostBrand.gadgetApps),
        isNotEmpty,
      );
      expect(linkedin.every((s) => s.format == PostFormat.feed), isTrue);
    });
  });
}
