import 'social_post.dart';

/// Sugestão de agenda com motivo (melhores práticas Meta BR).
/// Schedule suggestion with rationale (Meta BR best practices).
class ScheduleSuggestion {
  const ScheduleSuggestion({
    required this.when,
    required this.reasonPt,
    required this.channelLabels,
    required this.format,
  });

  final DateTime when;
  final String reasonPt;
  final List<String> channelLabels;
  final PostFormat format;
}

/// Política de publicação: Brasil (BRT), Instagram + Facebook Página.
/// Publishing policy: Brazil (BRT), Instagram + Facebook Page.
abstract final class PostingSchedulePolicy {
  /// Fuso operacional do Publisher (mercado Brasil).
  /// Publisher operational timezone (Brazil market).
  static const timezoneLabel = 'America/Sao_Paulo (BRT)';

  /// Intervalo mínimo entre posts da mesma marca.
  /// Minimum gap between posts of the same brand.
  static const minGapSameBrand = Duration(hours: 3);

  /// Máximo preferencial de posts/dia por marca.
  /// Preferred max posts/day per brand.
  static const maxPostsPerDayPerBrand = 2;

  /// Janelas de pico (hora local BRT) por formato — início inclusivo, fim exclusivo.
  /// Peak windows (local BRT hour) per format — start inclusive, end exclusive.
  static const Map<PostFormat, List<(int start, int end)>> peakWindows = {
    PostFormat.feed: [(11, 13), (18, 21)],
    PostFormat.reels: [(12, 14), (19, 22)],
    PostFormat.stories: [(8, 10), (12, 14), (18, 20)],
  };

  /// Canais padrão Meta do Publisher.
  /// Default Meta channels for the Publisher.
  static const defaultChannels = <PostChannel>[
    PostChannel.facebookPage,
    PostChannel.instagram,
  ];

  /// Normaliza canais: FB Página + Instagram quando vazio.
  /// Normalizes channels: FB Page + Instagram when empty.
  static List<PostChannel> normalizeChannels(List<PostChannel> channels) {
    if (channels.isEmpty) return List.of(defaultChannels);
    final out = <PostChannel>[];
    for (final c in defaultChannels) {
      if (channels.contains(c)) out.add(c);
    }
    for (final c in channels) {
      if (!out.contains(c)) out.add(c);
    }
    return out;
  }

  /// Próximas sugestões de horário (evita colisão e respeita pico + gap).
  /// Next time suggestions (avoids collision; respects peak + gap).
  static List<ScheduleSuggestion> suggestOptions({
    required PostBrand brand,
    required PostFormat format,
    required List<PostChannel> channels,
    required Iterable<SocialPost> recentSameBrand,
    DateTime? now,
    int count = 3,
  }) {
    final clock = now ?? DateTime.now();
    final ch = normalizeChannels(channels);
    final windows = peakWindows[format] ?? peakWindows[PostFormat.feed]!;
    final occupied = _occupiedSlots(recentSameBrand, brand);
    final out = <ScheduleSuggestion>[];

    for (var day = 0; day < 21 && out.length < count; day++) {
      final base = DateTime(clock.year, clock.month, clock.day)
          .add(Duration(days: day));
      final dayCount = [
        ...occupied,
        ...out.map((s) => s.when),
      ]
          .where(
            (t) =>
                t.year == base.year && t.month == base.month && t.day == base.day,
          )
          .length;
      if (dayCount >= maxPostsPerDayPerBrand) continue;

      for (final (start, end) in windows) {
        for (var hour = start; hour < end && out.length < count; hour++) {
          for (final minute in const [0, 30]) {
            final candidate = DateTime(
              base.year,
              base.month,
              base.day,
              hour,
              minute,
            );
            if (!candidate.isAfter(clock)) continue;
            final busy = [...occupied, ...out.map((s) => s.when)];
            if (_conflicts(candidate, busy)) continue;

            final postsThatDay = busy
                .where(
                  (t) =>
                      t.year == candidate.year &&
                      t.month == candidate.month &&
                      t.day == candidate.day,
                )
                .length;
            out.add(
              ScheduleSuggestion(
                when: candidate,
                reasonPt: _reason(format, ch, candidate, postsThatDay),
                channelLabels: ch.map((c) => c.label).toList(),
                format: format,
              ),
            );
            break;
          }
        }
      }
    }

    if (out.isEmpty) {
      var fallback = clock.add(minGapSameBrand);
      fallback = DateTime(
        fallback.year,
        fallback.month,
        fallback.day,
        fallback.hour,
        fallback.minute >= 30 ? 30 : 0,
      );
      while (_conflicts(fallback, occupied)) {
        fallback = fallback.add(const Duration(minutes: 30));
      }
      out.add(
        ScheduleSuggestion(
          when: fallback,
          reasonPt:
              'Contingência (+gap ${minGapSameBrand.inHours}h). '
              'Prefira picos $timezoneLabel para ${format.label}.',
          channelLabels: ch.map((c) => c.label).toList(),
          format: format,
        ),
      );
    }
    return out;
  }

  static ScheduleSuggestion suggestNext({
    required PostBrand brand,
    required PostFormat format,
    required List<PostChannel> channels,
    required Iterable<SocialPost> recentSameBrand,
    DateTime? now,
  }) =>
      suggestOptions(
        brand: brand,
        format: format,
        channels: channels,
        recentSameBrand: recentSameBrand,
        now: now,
        count: 1,
      ).first;

  static List<DateTime> _occupiedSlots(
    Iterable<SocialPost> posts,
    PostBrand brand,
  ) {
    final list = <DateTime>[];
    for (final p in posts) {
      if (p.brand != brand) continue;
      if (p.status == PostStatus.erroGeracao && p.mediaUrl == null) continue;
      final at = p.scheduleAt ?? p.publishedAt ?? p.approvedAt ?? p.createdAt;
      if (at != null) list.add(at);
    }
    return list;
  }

  static bool _conflicts(DateTime candidate, List<DateTime> occupied) {
    for (final o in occupied) {
      if (o.difference(candidate).abs() < minGapSameBrand) return true;
    }
    return false;
  }

  static String _reason(
    PostFormat format,
    List<PostChannel> channels,
    DateTime when,
    int postsThatDay,
  ) {
    final ch = channels.map((c) => c.label).join(' + ');
    final weekday = const [
      'segunda',
      'terça',
      'quarta',
      'quinta',
      'sexta',
      'sábado',
      'domingo',
    ][when.weekday - 1];
    return 'Melhor prática $timezoneLabel · ${format.label} · $ch · '
        '$weekday ${when.hour.toString().padLeft(2, '0')}:'
        '${when.minute.toString().padLeft(2, '0')} '
        '(pico; ${postsThatDay + 1}/$maxPostsPerDayPerBrand no dia; '
        'gap ≥ ${minGapSameBrand.inHours}h).';
  }
}
