import 'fixed_weekly_grid.dart';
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

  /// Canais padrão Meta do Publisher (YouTube só no Reels dual).
  /// Default Meta channels for the Publisher (YouTube only on dual Reels).
  static const defaultChannels = <PostChannel>[
    PostChannel.facebookPage,
    PostChannel.instagram,
    PostChannel.threads,
  ];

  /// LinkedIn: posts das três marcas, todos na página da Gadget Apps, só Feed.
  /// LinkedIn: posts of all three brands, all on the Gadget Apps page, Feed only.
  static bool usesLinkedin(PostFormat format) => format == PostFormat.feed;

  /// Acrescenta o LinkedIn nos posts de Feed (sem duplicar).
  /// Adds LinkedIn to Feed posts (no duplicates).
  static List<PostChannel> withLinkedin(
    PostFormat format,
    List<PostChannel> channels,
  ) {
    if (!usesLinkedin(format) || channels.contains(PostChannel.linkedin)) {
      return channels;
    }
    return [...channels, PostChannel.linkedin];
  }

  /// Stories (Graph): só Instagram Stories — sem Feed FB, Threads ou YouTube.
  /// Stories (Graph): Instagram Stories only — no FB Feed, Threads, or YouTube.
  static const storiesChannels = <PostChannel>[PostChannel.instagram];

  /// Canais incompatíveis com Stories (não publicam como Story no Graph atual).
  /// Channels incompatible with Stories (do not publish as Story on current Graph).
  static List<PostChannel> incompatibleChannelsForStories(
    List<PostChannel> channels,
  ) {
    return channels
        .where((c) => c != PostChannel.instagram)
        .toList(growable: false);
  }

  /// Mensagem se o post Stories tiver canal inválido; null se ok.
  /// Message if the Stories post has an invalid channel; null if ok.
  static String? storiesChannelGate({
    required PostFormat format,
    required List<PostChannel> channels,
  }) {
    if (format != PostFormat.stories) return null;
    final bad = incompatibleChannelsForStories(channels);
    if (bad.isEmpty) return null;
    return 'Stories só no Instagram. Remova: '
        '${bad.map((c) => c.label).join(', ')}.';
  }

  /// Normaliza canais: Stories → só IG; demais → FB+IG+Threads (+ YT se vier).
  /// Normalizes channels: Stories → IG only; else → FB+IG+Threads (+ YT if present).
  static List<PostChannel> normalizeChannels(
    List<PostChannel> channels, {
    PostFormat? format,
  }) {
    if (format == PostFormat.stories) {
      return List<PostChannel>.of(storiesChannels);
    }
    if (channels.isEmpty) return List.of(defaultChannels);
    final out = <PostChannel>[];
    for (final c in defaultChannels) {
      if (channels.contains(c)) out.add(c);
    }
    for (final c in channels) {
      // YouTube nunca em Stories; em Feed também não (só Reels dual).
      // YouTube never on Stories; nor on Feed (only dual Reels).
      if (c == PostChannel.youtube && format == PostFormat.feed) continue;
      if (!out.contains(c)) out.add(c);
    }
    return out;
  }

  /// Próximos slots da grade DVI engessada (marca + formato).
  /// Next locked DVI grid slots (brand + format).
  static List<ScheduleSuggestion> suggestOptions({
    required PostBrand brand,
    required PostFormat format,
    required List<PostChannel> channels,
    required Iterable<SocialPost> recentSameBrand,
    DateTime? now,
    int count = 3,
  }) {
    final clock = now ?? DateTime.now();
    final ch = normalizeChannels(channels, format: format);
    final occupied = _occupiedSlots(recentSameBrand, brand);
    final out = <ScheduleSuggestion>[];

    // Stories (e formatos fora da grade) usam janela de pico como contingência.
    // Stories (and off-grid formats) fall back to peak windows.
    // Só slots Meta da grade (espelho YouTube não gera horário extra).
    // Meta grid slots only (YouTube mirror does not add an extra time).
    // A grade muda com a data (antiga → balanceada), então escolhe por semana.
    // The grid changes with the date (old → balanced), so pick it per week.
    List<FixedEditorialSlot> gridSlotsOf(DateTime weekMonday) =>
        FixedWeeklyGrid.slotsOn(weekMonday)
            .where(
              (s) =>
                  s.brand == brand && s.format == format && !s.isChannelMirror,
            )
            .toList();
    final hasGrid =
        gridSlotsOf(clock).isNotEmpty ||
        gridSlotsOf(FixedWeeklyGrid.balancedGridStartDay).isNotEmpty;

    if (hasGrid) {
      final today = DateTime(clock.year, clock.month, clock.day);
      final monday = today.subtract(
        Duration(days: today.weekday - DateTime.monday),
      );
      for (var week = 0; week < 8 && out.length < count; week++) {
        final weekMonday = monday.add(Duration(days: week * 7));
        for (final slot in gridSlotsOf(weekMonday)) {
          if (out.length >= count) break;
          final candidate = slot.atOnWeek(weekMonday);
          if (!candidate.isAfter(clock)) continue;
          final busy = [...occupied, ...out.map((s) => s.when)];
          if (_conflicts(candidate, busy)) continue;
          out.add(
            ScheduleSuggestion(
              when: candidate,
              reasonPt:
                  'Slot fixo DVI · ${format.label} · '
                  '${slot.timeLabel} $timezoneLabel · '
                  '${ch.map((c) => c.label).join(' + ')}.',
              channelLabels: ch.map((c) => c.label).toList(),
              format: format,
            ),
          );
        }
      }
      if (out.isNotEmpty) return out;
    }

    // Contingência: janelas de pico (Stories / sem slot DVI).
    // Fallback: peak windows (Stories / no DVI slot).
    final windows = peakWindows[format] ?? peakWindows[PostFormat.feed]!;
    for (var day = 0; day < 21 && out.length < count; day++) {
      final base = DateTime(
        clock.year,
        clock.month,
        clock.day,
      ).add(Duration(days: day));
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
            out.add(
              ScheduleSuggestion(
                when: candidate,
                reasonPt:
                    'Contingência (fora da grade Feed/Reels) · '
                    '${format.label} · pico $timezoneLabel.',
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
              'Prefira slots DVI para Feed/Reels.',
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
  }) => suggestOptions(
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
      // Só horário real de agenda/publicação — createdAt não pode “ocupar” o slot.
      // Only real schedule/publish times — createdAt must not “occupy” the slot.
      final at = p.scheduleAt ?? p.publishedAt;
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
}
