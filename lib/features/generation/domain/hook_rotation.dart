import '../../queue/domain/social_post.dart';

/// Rodízio de ganchos e contextos: ordem fixa de contexto + memória anti-repetição.
/// Hook and context rotation: fixed context order + anti-repetition memory.
///
/// Regras garantidas:
/// Guaranteed rules:
/// 1) O contexto/pilar avança em ordem fixa (sem sorteio de tipo).
/// 1) Context/pillar advances in fixed order (no random type roll).
/// 2) Não repete gancho usado recentemente enquanto houver opção inédita.
/// 2) Never repeats a recently used hook while an unused option exists.
/// 3) Evita clusters visuais/semânticos parecidos em sequência.
/// 3) Avoids visually/semantically similar clusters back-to-back.
abstract final class HookRotation {
  /// Normaliza para comparar (caixa, espaços e pontuação final).
  /// Normalizes for comparison (case, spaces and trailing punctuation).
  static String normalize(String raw) => raw
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'[.!?…\s]+$'), '')
      .trim();

  /// Índice em [hooks] que não repete [recentHooksNewestFirst].
  /// Index in [hooks] that does not repeat [recentHooksNewestFirst].
  ///
  /// 1) Há ganchos nunca usados recentemente → sorteia entre eles (pela semente).
  /// 2) Todos já usados → pega o usado há mais tempo (rodízio, nunca o último).
  /// 1) Hooks not recently used exist → pick among them (by seed).
  /// 2) All were used → pick the least recently used (round-robin, never the latest).
  static int pickIndex({
    required List<String> hooks,
    required int seed,
    Iterable<String> recentHooksNewestFirst = const [],
    List<String>? conceptClusters,
    Iterable<String> recentClustersNewestFirst = const [],
  }) {
    if (hooks.isEmpty) return 0;
    final recent = <String>[
      for (final h in recentHooksNewestFirst)
        if (normalize(h).isNotEmpty) normalize(h),
    ];
    final blockedClusters = <String>{
      for (final c in recentClustersNewestFirst)
        if (c.trim().isNotEmpty) c.trim(),
    };
    final normalized = [for (final h in hooks) normalize(h)];

    // Posição do último uso (0 = mais recente); -1 = nunca usado.
    // Last-use position (0 = most recent); -1 = never used.
    int lastUse(String h) => recent.indexOf(h);

    bool clusterFresh(int i) =>
        conceptClusters == null ||
        i >= conceptClusters.length ||
        !blockedClusters.contains(conceptClusters[i]);

    final unusedFresh = <int>[
      for (var i = 0; i < hooks.length; i++)
        if (lastUse(normalized[i]) < 0 && clusterFresh(i)) i,
    ];
    if (unusedFresh.isNotEmpty) {
      return unusedFresh[seed.abs() % unusedFresh.length];
    }

    final unused = <int>[
      for (var i = 0; i < hooks.length; i++)
        if (lastUse(normalized[i]) < 0) i,
    ];
    if (unused.isNotEmpty) {
      return unused[seed.abs() % unused.length];
    }

    // Todos já foram usados: prioriza os fora do cluster recente, mais antigos.
    // All were already used: prioritize items outside recent clusters, oldest first.
    final freshPool = <int>[
      for (var i = 0; i < hooks.length; i++)
        if (clusterFresh(i)) i,
    ];
    final candidates = freshPool.isNotEmpty
        ? freshPool
        : [for (var i = 0; i < hooks.length; i++) i];

    var oldest = -1;
    for (final i in candidates) {
      final pos = lastUse(normalized[i]);
      if (pos > oldest) oldest = pos;
    }
    final oldestIdx = <int>[
      for (final i in candidates)
        if (lastUse(normalized[i]) == oldest) i,
    ];
    return oldestIdx[seed.abs() % oldestIdx.length];
  }

  /// Escolhe o próximo índice avançando [categories] na ordem fixa [cycleOrder].
  /// Picks the next index advancing [categories] in fixed [cycleOrder].
  ///
  /// - Continua exatamente de onde o último post da marca parou.
  /// - Continua sem repetir gancho enquanto houver inédito no banco inteiro.
  /// - Evita repetir o mesmo cluster visual/semântico dos últimos posts.
  /// - Continues right after the brand's latest post category.
  /// - Never repeats a hook while any unused hook remains in the full bank.
  /// - Avoids repeating the visual/semantic cluster of the last posts.
  static int pickIndexInFixedCycle<C>({
    required List<String> hooks,
    required List<C> categories,
    required List<C> cycleOrder,
    required int seed,
    Iterable<String> recentHooksNewestFirst = const [],
    List<String>? conceptClusters,
    Iterable<String> extraRecentClusters = const [],
    int avoidClusterWindow = 3,
    C? startAtCategory,
    Set<C> avoidImmediateCategories = const {},
  }) {
    if (hooks.isEmpty) return 0;
    if (categories.length != hooks.length || cycleOrder.isEmpty) {
      return pickIndex(
        hooks: hooks,
        seed: seed,
        recentHooksNewestFirst: recentHooksNewestFirst,
        conceptClusters: conceptClusters,
        recentClustersNewestFirst: extraRecentClusters,
      );
    }

    final normalized = [for (final h in hooks) normalize(h)];
    final recent = <String>[
      for (final h in recentHooksNewestFirst)
        if (normalize(h).isNotEmpty) normalize(h),
    ];

    // Descobre a categoria do post mais recente que pertence a este banco.
    // Finds the category of the most recent post belonging to this bank.
    C? lastCat;
    final recentClusters = <String>[
      for (final c in extraRecentClusters)
        if (c.trim().isNotEmpty) c.trim(),
    ];
    for (final r in recent) {
      final idx = normalized.indexOf(r);
      if (idx < 0) continue;
      lastCat ??= categories[idx];
      if (conceptClusters != null &&
          idx < conceptClusters.length &&
          recentClusters.length < avoidClusterWindow) {
        final cl = conceptClusters[idx].trim();
        if (cl.isNotEmpty && !recentClusters.contains(cl)) {
          recentClusters.add(cl);
        }
      }
    }
    if (recentClusters.length > avoidClusterWindow) {
      recentClusters.removeRange(avoidClusterWindow, recentClusters.length);
    }

    int startOffset;
    if (startAtCategory != null && cycleOrder.contains(startAtCategory)) {
      startOffset = cycleOrder.indexOf(startAtCategory);
    } else if (lastCat != null && cycleOrder.contains(lastCat)) {
      startOffset = (cycleOrder.indexOf(lastCat) + 1) % cycleOrder.length;
    } else {
      startOffset = seed.abs() % cycleOrder.length;
    }

    // Se a categoria inicial coincide com uma categoria bloqueada (ex.: post
    // anterior foi funcionalidade da mesma audiência), avança mais um passo.
    // If the starting category matches a blocked immediate category, step +1.
    if (avoidImmediateCategories.isNotEmpty && cycleOrder.length > 1) {
      for (var guard = 0; guard < cycleOrder.length; guard++) {
        if (!avoidImmediateCategories.contains(cycleOrder[startOffset])) break;
        startOffset = (startOffset + 1) % cycleOrder.length;
      }
    }

    final recentSet = recent.toSet();
    final blockedClusters = recentClusters.toSet();
    bool isUnused(int i) => !recentSet.contains(normalized[i]);
    bool clusterFresh(int i) =>
        conceptClusters == null ||
        i >= conceptClusters.length ||
        !blockedClusters.contains(conceptClusters[i]);

    // Passo 1: inéditos na ordem fixa de categorias e com cluster visual novo.
    // Pass 1: unused hooks in fixed category order with a fresh visual cluster.
    for (var step = 0; step < cycleOrder.length; step++) {
      final cat = cycleOrder[(startOffset + step) % cycleOrder.length];
      final candidates = <int>[
        for (var i = 0; i < hooks.length; i++)
          if (categories[i] == cat && isUnused(i) && clusterFresh(i)) i,
      ];
      if (candidates.isNotEmpty) {
        return candidates[seed.abs() % candidates.length];
      }
    }

    // Passo 2: inéditos na ordem fixa de categorias (relaxa apenas o cluster).
    // Pass 2: unused hooks in fixed category order (relaxes cluster only).
    for (var step = 0; step < cycleOrder.length; step++) {
      final cat = cycleOrder[(startOffset + step) % cycleOrder.length];
      final candidates = <int>[
        for (var i = 0; i < hooks.length; i++)
          if (categories[i] == cat && isUnused(i)) i,
      ];
      if (candidates.isNotEmpty) {
        return candidates[seed.abs() % candidates.length];
      }
    }

    // Passo 3: banco inteiro já rodou — pega o mais antigo na próxima categoria.
    // Pass 3: full bank already cycled — pick the oldest in the next category.
    final targetCat = cycleOrder[startOffset];
    final catIndices = <int>[
      for (var i = 0; i < hooks.length; i++)
        if (categories[i] == targetCat) i,
    ];
    if (catIndices.isEmpty) {
      return pickIndex(
        hooks: hooks,
        seed: seed,
        recentHooksNewestFirst: recentHooksNewestFirst,
        conceptClusters: conceptClusters,
        recentClustersNewestFirst: recentClusters,
      );
    }
    final subHooks = [for (final i in catIndices) hooks[i]];
    final subClusters = conceptClusters == null
        ? null
        : [
            for (final i in catIndices)
              i < conceptClusters.length ? conceptClusters[i] : '',
          ];
    final subPick = pickIndex(
      hooks: subHooks,
      seed: seed,
      recentHooksNewestFirst: recentHooksNewestFirst,
      conceptClusters: subClusters,
      recentClustersNewestFirst: recentClusters,
    );
    return catIndices[subPick];
  }

  /// Ordena os ganchos relevantes para um novo pedido (sessão → mesma semana → adjacentes → resto).
  /// Orders relevant hooks for a new request (session → same week → adjacent weeks → rest).
  ///
  /// Isso evita repetir contexto na mesma semana mesmo quando o operador cria
  /// posts fora da ordem cronológica (ex.: preenchendo buraco em semana anterior).
  /// Prevents repeating context in the same week even when the operator creates
  /// posts out of chronological order (e.g. filling a gap in an earlier week).
  static List<String> orderedRecentHooksForSlot({
    required Iterable<SocialPost> posts,
    required PostBrand brand,
    DateTime? gridDay,
    Iterable<String> sessionHooksNewestFirst = const [],
  }) {
    final out = <String>[];
    final seenNorm = <String>{};
    void push(String raw) {
      final trimmed = raw.trim();
      final norm = normalize(trimmed);
      if (norm.isEmpty || !seenNorm.add(norm)) return;
      out.add(trimmed);
    }

    for (final h in sessionHooksNewestFirst) {
      push(h);
    }

    final valid = <SocialPost>[
      for (final p in posts)
        if (p.brand == brand &&
            p.creativeBrief.hookOnArt.trim().isNotEmpty &&
            !(p.status == PostStatus.erroGeracao && p.mediaUrl == null))
          p,
    ];

    DateTime effectiveAt(SocialPost p) =>
        p.scheduleAt ??
        p.gridScheduleAt ??
        p.publishedAt ??
        p.createdAt ??
        DateTime.fromMillisecondsSinceEpoch(0);

    if (gridDay == null) {
      valid.sort((a, b) => effectiveAt(b).compareTo(effectiveAt(a)));
      for (final p in valid) {
        push(p.creativeBrief.hookOnArt);
      }
      return out;
    }

    final targetDay = DateTime(gridDay.year, gridDay.month, gridDay.day);
    final weekStart = targetDay.subtract(
      Duration(days: targetDay.weekday - DateTime.monday),
    );
    final weekEnd = weekStart.add(const Duration(days: 7));
    final nearStart = weekStart.subtract(const Duration(days: 7));
    final nearEnd = weekEnd.add(const Duration(days: 7));

    DateTime? scheduledDayOf(SocialPost p) {
      final raw = p.scheduleAt ?? p.gridScheduleAt ?? p.publishedAt;
      if (raw == null) return null;
      final local = raw.toLocal();
      return DateTime(local.year, local.month, local.day);
    }

    final sameWeek = <SocialPost>[];
    final adjacentWeeks = <SocialPost>[];
    final others = <SocialPost>[];

    for (final p in valid) {
      final d = scheduledDayOf(p);
      if (d != null && !d.isBefore(weekStart) && d.isBefore(weekEnd)) {
        sameWeek.add(p);
      } else if (d != null && !d.isBefore(nearStart) && d.isBefore(nearEnd)) {
        adjacentWeeks.add(p);
      } else {
        others.add(p);
      }
    }

    int distDays(SocialPost p) {
      final d = scheduledDayOf(p);
      if (d == null) return 99999;
      return d.difference(targetDay).inDays.abs();
    }

    // Mesma semana primeiro (mais próximo do dia alvo no topo).
    // Same week first (closest to the target day on top).
    sameWeek.sort((a, b) {
      final byDist = distDays(a).compareTo(distDays(b));
      if (byDist != 0) return byDist;
      return effectiveAt(b).compareTo(effectiveAt(a));
    });
    adjacentWeeks.sort((a, b) {
      final byDist = distDays(a).compareTo(distDays(b));
      if (byDist != 0) return byDist;
      return effectiveAt(b).compareTo(effectiveAt(a));
    });
    others.sort((a, b) => effectiveAt(b).compareTo(effectiveAt(a)));

    for (final p in [...sameWeek, ...adjacentWeeks, ...others]) {
      push(p.creativeBrief.hookOnArt);
    }
    return out;
  }
}
