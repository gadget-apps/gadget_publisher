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

    test('resolveScheduleForPostCode usa dia do slot (15/12), não hoje', () {
      expect(
        FixedWeeklyGrid.resolveScheduleForPostCode(
          dayKey: '2026-12-15',
          timeLabel: '11:30',
        ),
        DateTime(2026, 12, 15, 11, 30),
      );
      // Sem horário ainda preserva o dia civil do agendamento.
      // Without time still keeps the civil schedule day.
      expect(
        FixedWeeklyGrid.resolveScheduleForPostCode(
          dayKey: '2026-12-15',
          timeLabel: null,
        ),
        DateTime(2026, 12, 15, 12, 0),
      );
      expect(
        FixedWeeklyGrid.resolveScheduleForPostCode(
          dayKey: '2026-12-15',
          timeLabel: '11-30',
        ),
        DateTime(2026, 12, 15, 11, 30),
      );
    });

    test('horário de hoje já passado bloqueia; futuro não', () {
      final afternoon = DateTime(2026, 12, 4, 17, 0);
      expect(
        FixedWeeklyGrid.isPastGridScheduleAt(
          day: DateTime(2026, 12, 4),
          hour: 11,
          minute: 30,
          now: afternoon,
        ),
        isTrue,
      );
      expect(
        FixedWeeklyGrid.isPastGridScheduleAt(
          day: DateTime(2026, 12, 4),
          hour: 19,
          minute: 0,
          now: afternoon,
        ),
        isFalse,
      );
      expect(
        FixedWeeklyGrid.isPastGridDayAndTime(
          dayKey: '2026-12-04',
          timeLabel: '11:30',
          now: afternoon,
        ),
        isTrue,
      );
      expect(
        FixedWeeklyGrid.isPastGridDayAndTime(
          dayKey: '2026-12-04',
          timeLabel: '19:00',
          now: afternoon,
        ),
        isFalse,
      );
    });

    test('spotKind: passado/futuro × com/sem post', () {
      expect(
        FixedWeeklyGrid.spotKind(slotPast: true, hasPost: false),
        GridSpotKind.brandReadOnly,
      );
      expect(
        FixedWeeklyGrid.spotKind(slotPast: true, hasPost: true),
        GridSpotKind.pastWithPost,
      );
      expect(
        FixedWeeklyGrid.spotKind(slotPast: false, hasPost: false),
        GridSpotKind.brandActive,
      );
      expect(
        FixedWeeklyGrid.spotKind(slotPast: false, hasPost: true),
        GridSpotKind.brandActive,
      );
      expect(
        FixedWeeklyGrid.spotKind(
          slotPast: true,
          hasPost: true,
          publishFailed: true,
        ),
        GridSpotKind.publishFailed,
      );
    });
  });
}
