/// Trava curta de legenda no prompt técnico (não cola o post inteiro).
/// Short caption lock for the technical prompt (does not paste the whole post).
abstract final class CaptionLock {
  /// Máximo de caracteres da trava visual (1º parágrafo / gancho).
  /// Max chars for the visual lock (1st paragraph / hook).
  static const maxIllustrationChars = 320;

  /// Extrai só o gancho ilustrável da legenda social (sem hashtags / CTA longo).
  /// Extracts only the illustratable hook from social caption (no hashtags / long CTA).
  static String illustrationFromCaption(String? caption) {
    var text = (caption ?? '').trim();
    if (text.isEmpty) return '';

    // Remove hashtags e URLs — não entram no lock visual.
    // Strip hashtags and URLs — they do not belong in the visual lock.
    text = text
        .replaceAll(RegExp(r'https?:\/\/\S+', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'#[\wÀ-ÿ]+'), ' ')
        .replaceAll(RegExp(r'[ \t]+\n'), '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();

    // Só o primeiro parágrafo (antes do bloco argumentativo longo).
    // First paragraph only (before the long argumentative block).
    final para = text.split(RegExp(r'\n\s*\n')).first.trim();
    if (para.isEmpty) return '';
    if (para.length <= maxIllustrationChars) return para;

    final cut = para.substring(0, maxIllustrationChars);
    final sentence = RegExp(r'^[\s\S]*?[.!?…](?=\s|$)').firstMatch(cut);
    final out = (sentence?.group(0) ?? cut).trim();
    return out.isEmpty ? cut.trim() : out;
  }

  static final _compositionHeader = RegExp(
    r'^(?:SCENE|ENE)\s*/\s*COMPOSITION[^\n]*:\s*',
    caseSensitive: false,
  );
  static final _compositionMark = RegExp(
    r'(?:SCENE|ENE)\s*/\s*COMPOSITION',
    caseSensitive: false,
  );

  /// Remove bloco CAPTION LOCK / aspas PT / cabeçalho SCENE|ENE do prompt técnico.
  /// Strips CAPTION LOCK block / PT quotes / SCENE|ENE header from the technical prompt.
  static String stripToSceneBody(String? imagePrompt) {
    var scene = (imagePrompt ?? '').trim();
    if (scene.isEmpty) return '';

    if (RegExp(r'^CAPTION\s+LOCK', caseSensitive: false).hasMatch(scene)) {
      final mark = _compositionMark.firstMatch(scene);
      if (mark != null) {
        scene = scene.substring(mark.start).trim();
      } else {
        scene = scene
            .replaceFirst(
              RegExp(r'^CAPTION\s+LOCK[^\n]*:\s*', caseSensitive: false),
              '',
            )
            .trim();
        final q = RegExp(r'^"([\s\S]*?)"\s*').firstMatch(scene);
        if (q != null) {
          scene = scene.substring(q.end).trim();
        }
      }
    }

    while (_compositionHeader.hasMatch(scene)) {
      scene = scene.replaceFirst(_compositionHeader, '').trim();
    }

    final quoted = RegExp(r'^"([\s\S]*?)"\s*').firstMatch(scene);
    if (quoted != null) {
      final inner = (quoted.group(1) ?? '').trim();
      final looksPt = RegExp(
        r'[áàâãéêíóôõúçÁÀÂÃÉÊÍÓÔÕÚÇ]|não |voce |você |para |com ',
        caseSensitive: false,
      ).hasMatch(inner);
      if (looksPt || inner.length > 80 || inner.contains('\n')) {
        scene = scene.substring(quoted.end).trim();
      }
    }

    scene = scene
        .replaceFirst(
          RegExp(r'^LANGUAGE\s+SPLIT[^\n]*\n?', caseSensitive: false),
          '',
        )
        .trim();

    while (_compositionHeader.hasMatch(scene)) {
      scene = scene.replaceFirst(_compositionHeader, '').trim();
    }

    return scene;
  }

  /// Remonta prompt: CAPTION LOCK curto + SCENE EN (ou só cena se sem legenda).
  /// Rebuilds prompt: short CAPTION LOCK + EN SCENE (or scene-only if no caption).
  static String apply({
    required String imagePrompt,
    String? caption,
  }) {
    var scene = stripToSceneBody(imagePrompt);
    // Prosa PT com URL/hashtag não é cena EN.
    // PT prose with URL/hashtag is not an EN scene.
    if (scene.isNotEmpty &&
        RegExp(r'https?:\/\/|#[A-Za-z]|gadgetapps-portal', caseSensitive: false)
            .hasMatch(scene) &&
        RegExp(r'[áàâãéêíóôõúç]', caseSensitive: false).hasMatch(scene)) {
      scene = '';
    }
    final lock = illustrationFromCaption(caption);
    if (lock.isEmpty) {
      return scene;
    }
    if (scene.isEmpty) {
      return 'CAPTION LOCK (NON-NEGOTIABLE — still must illustrate THIS caption):\n'
          '"$lock"';
    }
    return [
      'CAPTION LOCK (NON-NEGOTIABLE — still must illustrate THIS caption):',
      '"$lock"',
      '',
      'SCENE / COMPOSITION (English instructions only — never paste Portuguese prose outside the quotes above):',
      scene,
    ].join('\n');
  }
}
