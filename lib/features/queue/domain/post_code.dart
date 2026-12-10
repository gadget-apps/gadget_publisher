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

  /// Prefixo de contador / pasta do dia: `GAT-20261210`.
  /// Day counter / folder prefix: `GAT-20261210`.
  static String dayPrefix({
    required PostBrand brand,
    required DateTime day,
  }) =>
      '${brand.code}-${dayStamp(day)}';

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
