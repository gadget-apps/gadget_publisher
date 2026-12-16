import '../../queue/domain/social_post.dart';

/// Tema musical dos posts: AGC e DS usam o do Angel's Care; GAT usa o oficial.
/// Posts theme audio: AGC and DS use Angel's Care's; GAT uses the official one.
class PostsThemeAudio {
  const PostsThemeAudio._();

  /// Nome do arquivo na pasta Materiais em comum (GAT / DS).
  /// File name in the shared materials folder (GAT / DS).
  static const fileName = 'Gadget Apps Posts Theme.wav';

  /// Nome no kit / ZIP do motion (GAT / DS).
  /// Name inside the motion kit / ZIP (GAT / DS).
  static const kitFileName = 'gadget_apps_posts_theme.wav';

  /// Caminho canônico no disco (Windows) — GAT / DS.
  /// Canonical on-disk path (Windows) — GAT / DS.
  static const windowsPath =
      r'D:\GadgetApps\Marketing\Materiais em comum\Gadget Apps Posts Theme.wav';

  /// Asset Flutter para o ZIP baixável no browser — GAT / DS.
  /// Flutter asset for the browser-downloadable ZIP — GAT / DS.
  static const assetPath =
      'assets/brand_kits/comum/gadget_apps_posts_theme.wav';

  /// Tema próprio do Angel's Care (export do Sound Lab).
  /// Angel's Care's own theme (Sound Lab export).
  static const angelsCareFileName = "Angel's Care Theme.wav";
  static const angelsCareKitFileName = 'angels_care_theme.wav';
  static const angelsCareWindowsPath =
      r"C:\Gadget Sound Lab\05-Projects\Angel's Care Theme\Exported\Angel's Care Theme.wav";
  static const angelsCareAssetPath =
      'assets/brand_kits/angels_care/angels_care_theme.wav';

  /// AGC e DiáriaSegura compartilham o tema do Angel's Care; só o GAT usa o dele.
  /// AGC and DiáriaSegura share Angel's Care's theme; only GAT uses its own.
  static bool _isAc(PostBrand brand) =>
      brand == PostBrand.angelsCare || brand == PostBrand.diariaSegura;

  /// Nome original do tema da marca.
  /// Original theme file name for the brand.
  static String fileNameFor(PostBrand brand) =>
      _isAc(brand) ? angelsCareFileName : fileName;

  /// Nome do tema dentro do kit/ZIP da marca.
  /// Theme name inside the brand's kit/ZIP.
  static String kitFileNameFor(PostBrand brand) =>
      _isAc(brand) ? angelsCareKitFileName : kitFileName;

  /// Caminho no disco do tema da marca.
  /// On-disk path of the brand's theme.
  static String windowsPathFor(PostBrand brand) =>
      _isAc(brand) ? angelsCareWindowsPath : windowsPath;

  /// Asset Flutter do tema da marca.
  /// Flutter asset of the brand's theme.
  static String assetPathFor(PostBrand brand) =>
      _isAc(brand) ? angelsCareAssetPath : assetPath;

  /// Bloco EN no prompt de motion (IA sem entrada de áudio).
  /// EN block in the motion prompt (AI without audio input).
  static String promptLockEn({PostBrand brand = PostBrand.gadgetApps}) {
    return '''
AUDIO (IA EXTERNA — SEM ENTRADA DE ÁUDIO):
Generate a SILENT MP4 (no music, no narration, no SFX in the AI output).
Do NOT ask the operator to attach a WAV/MP3 into the video model — many tools reject audio input.
Official theme bed stays in the motion kit for post-mux AFTER the silent MP4 is ready:
- Kit file: ${kitFileNameFor(brand)} (${fileNameFor(brand)})
- Path: ${windowsPathFor(brand)}
Do not invent another track inside the AI video.
'''.trim();
  }
}
