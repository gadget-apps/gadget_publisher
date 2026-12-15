import 'social_post.dart';

/// Escolhe o post do post-it: horário exato → único do formato → mais perto do slot.
/// Picks the post-it post: exact time → sole format match → closest to the slot.
SocialPost? pickPostForGridSlot({
  required List<SocialPost> candidates,
  required int hour,
  required int minute,
}) {
  if (candidates.isEmpty) return null;
  for (final p in candidates) {
    final at = p.calendarAt;
    if (at != null && at.hour == hour && at.minute == minute) return p;
  }
  if (candidates.length == 1) return candidates.first;
  candidates = List<SocialPost>.from(candidates)
    ..sort((a, b) {
      final da = _minuteClockDistance(a.calendarAt, hour, minute);
      final db = _minuteClockDistance(b.calendarAt, hour, minute);
      return da.compareTo(db);
    });
  return candidates.first;
}

int _minuteClockDistance(DateTime? at, int hour, int minute) {
  if (at == null) return 24 * 60;
  return ((at.hour * 60 + at.minute) - (hour * 60 + minute)).abs();
}
