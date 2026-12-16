/// Rodízio de ganchos: escolhe um item do banco que NÃO foi usado nos posts recentes.
/// Hook rotation: picks a bank item that was NOT used in the recent posts.
///
/// Sem memória, o sorteio repete gancho com frequência (banco pequeno).
/// Without memory, random picking repeats hooks often (small bank).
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
  }) {
    if (hooks.isEmpty) return 0;
    final recent = <String>[
      for (final h in recentHooksNewestFirst)
        if (normalize(h).isNotEmpty) normalize(h),
    ];
    final normalized = [for (final h in hooks) normalize(h)];

    // Posição do último uso (0 = mais recente); -1 = nunca usado.
    // Last-use position (0 = most recent); -1 = never used.
    int lastUse(String h) => recent.indexOf(h);

    final unused = <int>[
      for (var i = 0; i < hooks.length; i++)
        if (lastUse(normalized[i]) < 0) i,
    ];
    if (unused.isNotEmpty) {
      return unused[seed.abs() % unused.length];
    }

    var oldest = -1;
    for (final h in normalized) {
      final pos = lastUse(h);
      if (pos > oldest) oldest = pos;
    }
    final oldestIdx = <int>[
      for (var i = 0; i < hooks.length; i++)
        if (lastUse(normalized[i]) == oldest) i,
    ];
    return oldestIdx[seed.abs() % oldestIdx.length];
  }
}
