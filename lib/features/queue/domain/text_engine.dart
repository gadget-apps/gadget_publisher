/// Motor de texto da proposta (legenda + prompt), com rotação automática.
/// Text proposal engine (caption + prompt), with automatic rotation.
///
/// Ordem ativa: só Cursor (sem Gemini/ChatGPT/Claude).
/// Active order: Cursor only (no Gemini/ChatGPT/Claude).
enum TextEngine {
  cursor('cursor', 'Cursor'),
  /// Mantido só para ler posts antigos; fora da rotação.
  /// Kept only to read legacy posts; out of rotation.
  gemini('gemini', 'Gemini'),
  /// Mantido só para ler posts antigos; fora da rotação.
  /// Kept only to read legacy posts; out of rotation.
  chatGpt('chatgpt', 'ChatGPT'),
  /// Mantido só para ler posts antigos; fora da rotação.
  /// Kept only to read legacy posts; out of rotation.
  claude('claude', 'Claude');

  const TextEngine(this.id, this.label);
  final String id;
  final String label;

  /// Fila ativa: só Cursor.
  /// Active queue: Cursor only.
  static const rotationOrder = <TextEngine>[
    TextEngine.cursor,
  ];

  static TextEngine fromId(String raw) => TextEngine.values.firstWhere(
        (e) => e.id == raw,
        orElse: () => TextEngine.cursor,
      );

  /// Próximo da fila ativa (cíclico).
  /// Next in the active queue (cyclic).
  TextEngine get next {
    final i = rotationOrder.indexOf(this);
    if (i < 0) return TextEngine.cursor;
    return rotationOrder[(i + 1) % rotationOrder.length];
  }
}
