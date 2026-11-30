import 'social_post.dart';

/// Meta semanal por marca (calendário editorial do DVI).
/// Weekly quota per brand (DVI editorial calendar).
class BrandWeeklyQuota {
  const BrandWeeklyQuota({
    required this.feed,
    required this.reels,
    required this.stories,
  });

  final int feed;
  final int reels;
  final int stories;

  int targetOf(PostFormat format) {
    switch (format) {
      case PostFormat.feed:
        return feed;
      case PostFormat.reels:
        return reels;
      case PostFormat.stories:
        return stories;
    }
  }
}

/// Estratégia editorial: decide formato em função das últimas postagens.
/// Editorial strategy: picks format based on recent posts.
abstract final class EditorialStrategy {
  /// Cotas semanais automáticas (Feed + Reels; Stories entram se a semana estiver vazia nelas).
  /// Automatic weekly quotas (Feed + Reels; Stories if the week has none).
  static const quotas = <PostBrand, BrandWeeklyQuota>{
    PostBrand.angelsCare:
        BrandWeeklyQuota(feed: 3, reels: 2, stories: 3),
    PostBrand.diariaSegura:
        BrandWeeklyQuota(feed: 2, reels: 2, stories: 2),
    PostBrand.gadgetApps:
        BrandWeeklyQuota(feed: 2, reels: 1, stories: 1),
  };

  /// Prioridade quando empate de déficit: Feed → Reels → Stories.
  /// Tie-break priority: Feed → Reels → Stories.
  static const priority = <PostFormat>[
    PostFormat.feed,
    PostFormat.reels,
    PostFormat.stories,
  ];

  static BrandWeeklyQuota quotaFor(PostBrand brand) =>
      quotas[brand] ?? const BrandWeeklyQuota(feed: 2, reels: 1, stories: 1);

  /// Conta posts da marca na janela (ex.: últimos 7 dias).
  /// Counts brand posts in the window (e.g. last 7 days).
  static Map<PostFormat, int> countsInWindow(
    Iterable<SocialPost> posts,
    PostBrand brand,
    DateTime since,
  ) {
    final map = <PostFormat, int>{
      for (final f in PostFormat.values) f: 0,
    };
    for (final p in posts) {
      if (p.brand != brand) continue;
      final at = p.createdAt ?? p.publishedAt;
      if (at == null || at.isBefore(since)) continue;
      // Ignora só erro de geração sem peça útil.
      // Skip generation errors without usable creative.
      if (p.status == PostStatus.erroGeracao && p.mediaUrl == null) continue;
      map[p.format] = (map[p.format] ?? 0) + 1;
    }
    return map;
  }

  /// Escolhe o formato com maior déficit relativo à cota semanal.
  /// Picks the format with the largest deficit vs weekly quota.
  static FormatDecision decide({
    required PostBrand brand,
    required Iterable<SocialPost> recentPosts,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final since = clock.subtract(const Duration(days: 7));
    final counts = countsInWindow(recentPosts, brand, since);
    final quota = quotaFor(brand);

    PostFormat best = PostFormat.feed;
    double bestScore = double.negativeInfinity;
    final deficits = <PostFormat, int>{};

    for (final format in priority) {
      final target = quota.targetOf(format);
      final have = counts[format] ?? 0;
      final deficit = target - have;
      deficits[format] = deficit;
      // Score: déficit absoluto; desempate pela ordem de prioridade.
      // Score: absolute deficit; tie-break by priority order.
      final score = deficit * 10.0 - priority.indexOf(format);
      if (score > bestScore) {
        bestScore = score;
        best = format;
      }
    }

    return FormatDecision(
      format: best,
      brand: brand,
      countsLast7Days: counts,
      deficits: deficits,
      quota: quota,
      reason: _reason(best, counts, quota),
    );
  }

  /// Formatos ainda em atraso na semana (déficit > 0), na ordem de prioridade.
  /// Formats still behind this week (deficit > 0), in priority order.
  static List<PostFormat> formatsBehind({
    required PostBrand brand,
    required Iterable<SocialPost> recentPosts,
    DateTime? now,
  }) {
    final decision = decide(
      brand: brand,
      recentPosts: recentPosts,
      now: now,
    );
    return [
      for (final f in priority)
        if ((decision.deficits[f] ?? 0) > 0) f,
    ];
  }

  static String _reason(
    PostFormat chosen,
    Map<PostFormat, int> counts,
    BrandWeeklyQuota quota,
  ) {
    final f = counts[PostFormat.feed] ?? 0;
    final r = counts[PostFormat.reels] ?? 0;
    final s = counts[PostFormat.stories] ?? 0;
    return 'Sugerido ${chosen.label}: nos últimos 7 dias há '
        '$f Feed / $r Reels / $s Stories '
        '(meta semanal ${quota.feed}F + ${quota.reels}R + ${quota.stories}S).';
  }
}

class FormatDecision {
  FormatDecision({
    required this.format,
    required this.brand,
    required this.countsLast7Days,
    required this.deficits,
    required this.quota,
    required this.reason,
  });

  final PostFormat format;
  final PostBrand brand;
  final Map<PostFormat, int> countsLast7Days;
  final Map<PostFormat, int> deficits;
  final BrandWeeklyQuota quota;
  final String reason;
}
