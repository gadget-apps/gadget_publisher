import 'social_post.dart';

/// Código operacional do post: `{MARCA}-{AAAAMMDD}-{NNN}`.
/// Operational post code: `{BRAND}-{YYYYMMDD}-{NNN}`.
///
/// Exemplos: `GAT-20261210-001`, `AGC-20261201-002`, `DSG-20261201-003`.
/// Examples: `GAT-20261210-001`, `AGC-20261201-002`, `DSG-20261201-003`.
class PostCode {
  PostCode._();

  static final RegExp pattern = RegExp(
    r'^(GAT|AGC|DSG)-(\d{8})-(\d{3,})$',
  );

  /// Monta o código a partir da marca, dia e sequência (≥1).
  /// Builds the code from brand, day and sequence (≥1).
  static String format({
    required PostBrand brand,
    required DateTime day,
    required int sequence,
  }) {
    if (sequence < 1) {
      throw ArgumentError.value(sequence, 'sequence', 'deve ser ≥ 1');
    }
    final y = day.year.toString().padLeft(4, '0');
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    final seq = sequence.toString().padLeft(3, '0');
    return '${brand.code}-$y$m$d-$seq';
  }

  /// Carimbo AAAAMMDD do calendário local.
  /// Local-calendar YYYYMMDD stamp.
  static String dayStamp(DateTime day) {
    final y = day.year.toString().padLeft(4, '0');
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }

  /// Prefixo só da marca (sequência global, não por dia): `AGC`.
  /// Brand-only prefix (global sequence, not per day): `AGC`.
  static String brandSeqKey(PostBrand brand) => brand.code;

  /// Prefixo legado por dia (não usar para sequência nova).
  /// Legacy per-day prefix (do not use for new sequencing).
  static String dayPrefix({
    required PostBrand brand,
    required DateTime day,
  }) =>
      '${brand.code}-${dayStamp(day)}';

  /// Status que ocupam número na sequência da marca.
  /// Statuses that occupy a number in the brand sequence.
  ///
  /// Contam: aprovado / publicado / uso externo.
  /// Não contam: reprovado (rascunho), excluído, e demais estados de fila.
  /// Count: approved / published / external use.
  /// Do not count: rejected (draft), deleted, and other queue states.
  static bool statusCountsTowardSequence(PostStatus status) =>
      status == PostStatus.aprovado ||
      status == PostStatus.publicado ||
      status == PostStatus.usoExterno;

  /// Próximo NNN = 1 + max das sequências que contam (por marca).
  /// Next NNN = 1 + max of counting sequences (per brand).
  static int nextSequence(Iterable<int> occupiedSequences) {
    var max = 0;
    for (final s in occupiedSequences) {
      if (s > max) max = s;
    }
    return max + 1;
  }

  static bool isValid(String raw) => pattern.hasMatch(raw.trim());

  /// Extrai marca/dia/seq ou null se inválido.
  /// Extracts brand/day/seq or null if invalid.
  static ({PostBrand brand, String yyyymmdd, int sequence})? tryParse(
    String raw,
  ) {
    final m = pattern.firstMatch(raw.trim());
    if (m == null) return null;
    final brand = PostBrand.fromCode(m.group(1)!);
    if (brand == null) return null;
    return (
      brand: brand,
      yyyymmdd: m.group(2)!,
      sequence: int.parse(m.group(3)!),
    );
  }
}
