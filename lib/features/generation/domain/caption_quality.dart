/// Regras puras de legenda (sem Firebase) — usadas na UI e nos testes.
/// Pure caption rules (no Firebase) — used by UI and tests.

/// Placeholder / instrução — ainda não é legenda publicável.
/// Placeholder / instruction — not a publishable caption yet.
bool isCaptionPlaceholder(String raw) {
  final c = raw.trim().toLowerCase();
  if (c.isEmpty) return true;
  if (c.contains('legenda final será gerada')) return true;
  if (c.startsWith('revise o prompt')) return true;
  return false;
}

/// Legenda curta demais para seguir ao motion/publicar com confiança.
/// Caption too short to proceed to motion/publish with confidence.
bool isCaptionTooThin(String raw, {int minChars = 40}) {
  return raw.trim().length < minChars;
}

/// Pode liberar “aprovar legenda e gerar vídeo” mesmo com rascunho fino.
/// May unlock “approve caption and generate video” even with a thin draft.
bool canStartMotionWithCaption(String raw) {
  // Motion não fica bloqueado por placeholder eterno — gera/usa o que houver.
  // Motion is not blocked by eternal placeholder — generate/use what exists.
  return true;
}

/// Preferência: legenda pronta (não placeholder e com corpo mínimo).
/// Preference: ready caption (not placeholder and with minimum body).
bool isCaptionReadyForApprove(String raw) {
  return !isCaptionPlaceholder(raw) && !isCaptionTooThin(raw);
}
