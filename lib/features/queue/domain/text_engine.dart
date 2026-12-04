/// Motor de texto da proposta (legenda + prompt), com rotação automática.
/// Text proposal engine (caption + prompt), with automatic rotation.
///
/// Ordem ativa: Gemini no Vertex AI (ADC do projeto Firebase).
/// Active order: Gemini on Vertex AI (Firebase project ADC).
enum TextEngine {
  gemini('gemini', 'Gemini'),
  /// Mantido só para ler posts antigos; fora da rotação.
  /// Kept only to read legacy posts; out of rotation.
  grok('grok', 'Grok'),
  /// Mantido só para ler posts antigos; fora da rotação.
  /// Kept only to read legacy posts; out of rotation.
  cursor('cursor', 'Cursor'),
  /// Mantido só para ler posts antigos; fora da rotação.
  /// Kept only to read legacy posts; out of rotation.
  chatGpt('chatgpt', 'ChatGPT'),
  /// Mantido só para ler posts antigos; fora da rotação.
  /// Kept only to read legacy posts; out of rotation.
  claude('claude', 'Claude');

  const TextEngine(this.id, this.label);
  final String id;
  final String label;

  /// Fila ativa: só Gemini.
  /// Active queue: Gemini only.
  static const rotationOrder = <TextEngine>[
    TextEngine.gemini,
  ];

  static TextEngine fromId(String raw) => TextEngine.values.firstWhere(
        (e) => e.id == raw,
        orElse: () => TextEngine.gemini,
      );

  /// Próximo da fila ativa (cíclico).
  /// Next in the active queue (cyclic).
  TextEngine get next {
    final i = rotationOrder.indexOf(this);
    if (i < 0) return TextEngine.gemini;
    return rotationOrder[(i + 1) % rotationOrder.length];
  }
}
