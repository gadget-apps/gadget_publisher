/// Categorias de reprovação (aprendizado na próxima geração de texto).
/// Rejection categories (learning for the next text generation).
enum RejectReasonCategory {
  rosto('rosto', 'Rosto / casting errado'),
  cenario('cenario', 'Cenário inventado'),
  personagem('personagem', 'Personagem indevido'),
  texto('texto', 'Texto na arte'),
  legenda('legenda', 'Legenda / ângulo da dica'),
  marca('marca', 'Marca / cores'),
  outro('outro', 'Outro');

  const RejectReasonCategory(this.id, this.labelPt);
  final String id;
  final String labelPt;

  /// Texto estruturado enviado à CF de texto.
  /// Structured text sent to the text CF.
  String toFeedback(String detail) {
    final d = detail.trim();
    if (d.isEmpty) return 'Reprovado [$id]: $labelPt';
    return 'Reprovado [$id]: $labelPt — $d';
  }
}
