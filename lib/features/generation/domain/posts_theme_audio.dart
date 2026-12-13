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

  /// Bloco EN obrigatório no prompt de motion.
  /// Mandatory EN block in the motion prompt.
  static String promptLockEn() {
    return '''
AUDIO BED (NON-NEGOTIABLE — GAT / Angel's Care / DiáriaSegura):
Attach and use ONLY "$kitFileName" ($fileName) as the background music bed
for the full clip duration. Do not invent another track or brand jingle.
Mix under the scene/tip; no competing music, no silent delivery.
Operator source path: $windowsPath
'''.trim();
  }
}
