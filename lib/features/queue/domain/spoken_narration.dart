/// Roteiro falado: só texto que a voz consegue ler sem distorcer.
/// Spoken script: only text the voice can read without distortion.
///
/// Bloqueia símbolos (`+`, `#`, setas, parênteses de meta etc.) — TTS fala
/// "plus"/"PLIS" e notas internas não devem ir ao áudio.
/// Blocks symbols (`+`, `#`, arrows, meta parentheses etc.) — TTS says
/// "plus"/"PLIS" and internal notes must not go to audio.
class SpokenNarration {
  SpokenNarration._();

  /// Símbolos que o TTS lê literalmente ou engasga.
  /// Symbols TTS reads literally or chokes on.
  static final RegExp forbiddenChars = RegExp(
    r'''[+*/#@_=<>\[\]{}|\\^~→←…•·×÷$%&§]''',
  );

  /// Parênteses (quase sempre meta interna: banco, padrão, ids).
  /// Parentheses (almost always internal meta: bank, pattern, ids).
  static final RegExp parenthetical = RegExp(r'\([^)]*\)');

  /// Colchetes / chaves residuais.
  /// Residual brackets / braces.
  static final RegExp brackets = RegExp(r'''[\[\]{}]''');

  /// True se o texto bruto ainda tem lixo que não pode ir à voz.
  /// True if raw text still has junk that must not go to voice.
  static bool hasForbidden(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return false;
    if (forbiddenChars.hasMatch(t)) return true;
    if (parenthetical.hasMatch(t)) return true;
    if (brackets.hasMatch(t)) return true;
    return false;
  }

  /// Limpa para fala: tira meta, troca `+` por "e", remove símbolos.
  /// Cleans for speech: strips meta, replaces `+` with "e", removes symbols.
  static String sanitize(String raw) {
    var t = raw.trim();
    if (t.isEmpty) return '';
    t = t.replaceAll(parenthetical, ' ');
    t = t.replaceAll(RegExp(r'\s*\+\s*'), ' e ');
    t = t.replaceAll(RegExp(r'\s*[→←]\s*'), ' ');
    t = t.replaceAll(RegExp(r'[–—]'), ', ');
    t = t.replaceAll(forbiddenChars, ' ');
    t = t.replaceAll(brackets, ' ');
    // Colapsa espaços e "e e" acidental.
    // Collapse spaces and accidental "e e".
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    t = t.replaceAll(RegExp(r'\be\s+e\b', caseSensitive: false), 'e');
    // Remove aspas tipográficas estranhas; mantém " ' simples.
    // Drop odd quote glyphs; keep plain " '.
    t = t.replaceAll(RegExp(r'[“”„«»]'), '"');
    t = t.replaceAll(RegExp(r"[‘’`]"), "'");
    return t.trim();
  }

  /// Pronto para gerar áudio (limpo e com tamanho mínimo).
  /// Ready for audio generation (clean and minimum length).
  static bool isSpeakable(String raw, {int minChars = 12}) {
    if (hasForbidden(raw)) return false;
    return sanitize(raw).length >= minChars;
  }

  /// Mensagem de bloqueio para UI / geração.
  /// Block message for UI / generation.
  static String blockReasonPt(String raw) {
    if (!hasForbidden(raw)) {
      if (sanitize(raw).length < 12) {
        return 'Roteiro de narração curto demais (mín. 12 caracteres limpos).';
      }
      return '';
    }
    return 'Roteiro de narração com caractere especial '
        '(+, #, setas, parênteses de meta, etc.). '
        'Escreva só frases faláveis em PT-BR — sem símbolos. '
        'Geração de áudio/vídeo bloqueada.';
  }
}
