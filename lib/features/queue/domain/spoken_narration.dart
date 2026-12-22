import '../../generation/domain/caption_quality.dart';
import 'social_post.dart';

/// Roteiro falado: só texto que a voz consegue ler sem distorcer.
/// Spoken script: only text the voice can read without distortion.
///
/// Bloqueia símbolos (`+`, `#`, setas, parênteses de meta etc.) — TTS fala
/// "plus"/"PLIS" e notas internas não devem ir ao áudio.
/// Blocks symbols (`+`, `#`, arrows, meta parentheses etc.) — TTS says
/// "plus"/"PLIS" and internal notes must not go to audio.
///
/// Sempre assina o fecho: marca, site, bio ou "entre em contato".
/// Always signs off: brand, site, bio, or "entre em contato".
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
    t = expandAiAbbreviationPt(t);
    return t.trim();
  }

  /// Pronto para gerar áudio (limpo e com tamanho mínimo).
  /// Ready for audio generation (clean and minimum length).
  static bool isSpeakable(String raw, {int minChars = 12}) {
    if (hasForbidden(raw)) return false;
    return sanitize(raw).length >= minChars;
  }

  /// Fechos faláveis por marca (sem URL — TTS lê link mal).
  /// Speakable sign-offs per brand (no URL — TTS mangles links).
  static List<String> signOffOptions(PostBrand brand) {
    switch (brand) {
      case PostBrand.gadgetApps:
        return const [
          'Gadget Apps.',
          'Acesse nosso site.',
          'O link está na bio.',
          'Links na nossa bio.',
          'Entre em contato.',
        ];
      case PostBrand.angelsCare:
        return const [
          "Angel's Care.",
          'Acesse nosso site.',
          'O link está na bio.',
          'Links na nossa bio.',
          'Entre em contato.',
        ];
      case PostBrand.diariaSegura:
        return const [
          'DiáriaSegura.',
          'Acesse nosso site.',
          'O link está na bio.',
          'Links na nossa bio.',
          'Entre em contato.',
        ];
    }
  }

  /// Já tem fecho de marca ou CTA de site/bio/contato no final.
  /// Already has brand or site/bio/contact CTA near the end.
  static bool hasSignOff(String raw, PostBrand brand) {
    final t = sanitize(raw).toLowerCase();
    if (t.isEmpty) return false;
    final tail = t.length > 72 ? t.substring(t.length - 72) : t;
    if (tail.contains('acesse nosso site')) return true;
    if (tail.contains('link está na bio') ||
        tail.contains('link na bio') ||
        tail.contains('links na nossa bio') ||
        tail.contains('links na bio')) {
      return true;
    }
    if (tail.contains('entre em contato') ||
        tail.contains('entre em contacto')) {
      return true;
    }
    switch (brand) {
      case PostBrand.gadgetApps:
        return tail.contains('gadget apps') || tail.contains('gadgetapps');
      case PostBrand.angelsCare:
        return tail.contains("angel's care") ||
            tail.contains('angels care') ||
            tail.contains('angelscare');
      case PostBrand.diariaSegura:
        return tail.contains('diáriasegura') ||
            tail.contains('diariasegura') ||
            tail.contains('diária segura');
    }
  }

  /// Limpa e garante fecho (marca / site / bio / contato).
  /// Cleans and ensures sign-off (brand / site / bio / contact).
  static String ensureSigned(
    String raw,
    PostBrand brand, {
    int? variationSeed,
  }) {
    final clean = sanitize(raw);
    if (clean.isEmpty) return '';
    if (hasSignOff(clean, brand)) return clean;
    final options = signOffOptions(brand);
    final i = ((variationSeed ?? clean.hashCode) & 0x7fffffff) % options.length;
    final close = options[i];
    final base = RegExp(r'[.!?…]$').hasMatch(clean) ? clean : '$clean.';
    return '$base $close';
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
