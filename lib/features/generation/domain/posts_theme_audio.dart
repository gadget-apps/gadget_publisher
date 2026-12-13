/// Tema musical único dos posts (GAT / AGC / DS).
/// Single posts theme audio (GAT / AGC / DS).
class PostsThemeAudio {
  const PostsThemeAudio._();

  /// Nome do arquivo na pasta Materiais em comum.
  /// File name in the shared materials folder.
  static const fileName = 'Gadget Apps Posts Theme.wav';

  /// Nome no kit / ZIP do motion.
  /// Name inside the motion kit / ZIP.
  static const kitFileName = 'gadget_apps_posts_theme.wav';

  /// Caminho canônico no disco (Windows).
  /// Canonical on-disk path (Windows).
  static const windowsPath =
      r'D:\GadgetApps\Marketing\Materiais em comum\Gadget Apps Posts Theme.wav';

  /// Asset Flutter para o ZIP baixável no browser.
  /// Flutter asset for the browser-downloadable ZIP.
  static const assetPath =
      'assets/brand_kits/comum/gadget_apps_posts_theme.wav';

  /// Bloco EN no prompt de motion (IA sem entrada de áudio).
  /// EN block in the motion prompt (AI without audio input).
  static String promptLockEn() {
    return '''
AUDIO (IA EXTERNA — SEM ENTRADA DE ÁUDIO):
Generate a SILENT MP4 (no music, no narration, no SFX in the AI output).
Do NOT ask the operator to attach a WAV/MP3 into the video model — many tools reject audio input.
Official theme bed stays in the motion kit for post-mux AFTER the silent MP4 is ready:
- Kit file: $kitFileName ($fileName)
- Path: $windowsPath
Do not invent another track inside the AI video.
'''.trim();
  }
}
