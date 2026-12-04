import 'package:flutter_test/flutter_test.dart';
import 'package:gadget_publisher/features/queue/domain/fixed_weekly_grid.dart';

void main() {
  group('FixedWeeklyGrid past calendar day', () {
    final now = DateTime(2026, 12, 4, 10, 0);

    test('ontem é passado; hoje e amanhã não', () {
      expect(
        FixedWeeklyGrid.isPastCalendarDay(DateTime(2026, 12, 3), now: now),
        isTrue,
      );
      expect(
        FixedWeeklyGrid.isPastCalendarDay(DateTime(2026, 12, 4), now: now),
        isFalse,
      );
      expect(
        FixedWeeklyGrid.isPastCalendarDay(DateTime(2026, 12, 5), now: now),
        isFalse,
      );
    });

    test('parse day key', () {
      expect(
        FixedWeeklyGrid.tryParseDayKey('2026-12-04'),
        DateTime(2026, 12, 4),
      );
      expect(FixedWeeklyGrid.tryParseDayKey('x'), isNull);
    });

    test('parse grid schedule day+time', () {
      expect(
        FixedWeeklyGrid.tryParseGridScheduleAt(
          dayKey: '2026-12-08',
          timeLabel: '11:30',
        ),
        DateTime(2026, 12, 8, 11, 30),
      );
      expect(
        FixedWeeklyGrid.tryParseGridScheduleAt(
          dayKey: '2026-12-08',
          timeLabel: 'bad',
        ),
        isNull,
      );
    });
  });
}
