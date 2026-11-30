/// Motor que gera a arte final da publicação.
/// Engine that generates the publication's final art.
enum ArtEngine {
  imagineArt(
    'imagine_art',
    'ImagineArt',
    'ImagineArt gera a arte final via API (crédito da conta).',
    available: true,
  ),
  cursor(
    'cursor',
    'Cursor',
    'Neste chat do Cursor a arte é gerada e entregue no post (sem crédito ImagineArt).',
    available: true,
  );

  const ArtEngine(
    this.id,
    this.label,
    this.helpPt, {
    required this.available,
  });
  final String id;
  final String label;
  final String helpPt;
  /// Se o motor pode gerar agora nesta build.
  /// Whether the engine can generate now in this build.
  final bool available;

  static ArtEngine fromId(String raw) => ArtEngine.values.firstWhere(
        (e) => e.id == raw,
        orElse: () => ArtEngine.cursor,
      );
}
