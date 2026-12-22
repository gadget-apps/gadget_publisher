import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/queue/domain/fixed_weekly_grid.dart';
import 'package:gadget_publisher/features/queue/domain/social_post.dart';

void main() {
  final pieces = FixedWeeklyGrid.slots
      .where((s) => !s.isChannelMirror)
      .toList();

  group('Grade balanceada (a partir de 28/12/2026)', () {
    test('todo dia da semana tem post, no máximo 2', () {
      for (var wd = DateTime.monday; wd <= DateTime.sunday; wd++) {
        final n = pieces.where((s) => s.weekday == wd).length;
        expect(n, inInclusiveRange(1, 2), reason: 'dia $wd');
      }
    });

    test(
      'cada marca posta 3x com 2+ dias entre posts (inclui virada da semana)',
      () {
        for (final brand in PostBrand.values) {
          final days =
              pieces
                  .where((s) => s.brand == brand)
                  .map((s) => s.weekday)
                  .toList()
                ..sort();
          expect(days, hasLength(FixedWeeklyGrid.maxPostsPerBrandPerWeek));
          for (var i = 0; i < days.length; i++) {
            final next = i + 1 < days.length ? days[i + 1] : days.first + 7;
            expect(next - days[i], greaterThanOrEqualTo(2), reason: brand.code);
          }
        }
      },
    );

    test('LinkedIn recebe no máximo 1 post por dia (1 Feed por dia)', () {
      for (var wd = DateTime.monday; wd <= DateTime.sunday; wd++) {
        final feeds = pieces.where(
          (s) => s.weekday == wd && s.format == PostFormat.feed,
        );
        expect(feeds.length, lessThanOrEqualTo(1), reason: 'dia $wd');
      }
    });

    test('dia com 2 marcas: horários diferentes', () {
      for (var wd = DateTime.monday; wd <= DateTime.sunday; wd++) {
        final day = pieces.where((s) => s.weekday == wd).toList();
        if (day.length < 2) continue;
        expect(day.map((s) => s.brand).toSet(), hasLength(2));
        expect(day.map((s) => s.timeLabel).toSet(), hasLength(2));
      }
    });

    test('cada marca tem 2 Reels (ambos duais no YouTube) e 1 Feed', () {
      for (final brand in PostBrand.values) {
        final yt = FixedWeeklyGrid.slots.where(
          (s) => s.youtubeMirror && s.brand == brand,
        );
        expect(yt, hasLength(2), reason: brand.code);
        final mine = pieces.where((s) => s.brand == brand);
        expect(
          mine.where((s) => s.format == PostFormat.reels),
          hasLength(2),
          reason: brand.code,
        );
        expect(
          mine.where((s) => s.format == PostFormat.feed),
          hasLength(1),
          reason: brand.code,
        );
      }
    });

    test('antes de 28/12/2026 vale a grade antiga; depois, a balanceada', () {
      expect(
        FixedWeeklyGrid.slotsOn(DateTime(2026, 12, 27)),
        same(FixedWeeklyGrid.legacySlots),
      );
      expect(
        FixedWeeklyGrid.slotsOn(DateTime(2026, 12, 28)),
        same(FixedWeeklyGrid.slots),
      );
      final monday = FixedWeeklyGrid.slotsFor(
        brand: PostBrand.diariaSegura,
        day: DateTime(2026, 12, 28),
      );
      expect(monday.where((s) => !s.isChannelMirror), hasLength(1));
    });
  });
}
