import 'dart:typed_data';

import '../../queue/domain/social_post.dart';

/// Catálogo de temas musicais disponíveis no mux (lista + upload).
/// Catalog of music themes available for mux (list + upload).
class PostsThemeOption {
  const PostsThemeOption({
    required this.id,
    required this.labelPt,
    required this.fileName,
  });

  /// Id estável enviado à CF (nome do arquivo no deploy).
  /// Stable id sent to the CF (deployed file name).
  final String id;

  /// Rótulo na UI.
  /// UI label.
  final String labelPt;

  /// Arquivo em functions/assets/music/.
  /// File under functions/assets/music/.
  final String fileName;
}

/// Temas embutidos no deploy da CF de mux.
/// Built-in themes in the mux CF deploy.
class PostsThemeCatalog {
  const PostsThemeCatalog._();

  /// Tema oficial único (default de todas as marcas).
  /// Official single theme (default for all brands).
  static const official = PostsThemeOption(
    id: 'gadget_apps_posts_theme.wav',
    labelPt: 'Tema oficial (Gadget Apps Posts Theme)',
    fileName: 'gadget_apps_posts_theme.wav',
  );

  /// Tema oficial do Angel's Care (export do Sound Lab).
  /// Angel's Care official theme (Sound Lab export).
  static const angelsCare = PostsThemeOption(
    id: 'tema_angels_care.wav',
    labelPt: 'Tema oficial Angel\'s Care',
    fileName: 'tema_angels_care.wav',
  );

  static const gadgetApps = PostsThemeOption(
    id: 'tema_gadget_apps.wav',
    labelPt: 'Tema Gadget Apps',
    fileName: 'tema_gadget_apps.wav',
  );

  /// Lista mostrada no diálogo (oficial primeiro).
  /// List shown in the dialog (official first).
  static const List<PostsThemeOption> builtins = [
    official,
    angelsCare,
    gadgetApps,
  ];

  /// Tema padrão da marca: AGC e DS usam o do Angel's Care; GAT usa o oficial.
  /// Brand default theme: AGC and DS use Angel's Care's; GAT uses the official one.
  static PostsThemeOption forBrand(PostBrand brand) =>
      brand == PostBrand.gadgetApps ? official : angelsCare;

  /// Resolve opção embutida pelo id/arquivo; default = oficial.
  /// Resolves built-in option by id/file; default = official.
  static PostsThemeOption byId(String? raw) {
    final id = (raw ?? '').trim();
    if (id.isEmpty) return official;
    for (final o in builtins) {
      if (o.id == id || o.fileName == id) return o;
    }
    return official;
  }

  /// Ids permitidos na CF (anti path-traversal).
  /// Allowed ids on the CF (anti path-traversal).
  static Set<String> get allowedFileNames =>
      builtins.map((o) => o.fileName).toSet();
}

/// Escolha do operador antes de anexar o MP4 mudo.
/// Operator choice before attaching the silent MP4.
class MotionThemeChoice {
  const MotionThemeChoice.builtin(this.option)
      : customBytes = null,
        customFileName = null;

  const MotionThemeChoice.custom({
    required Uint8List bytes,
    required String fileName,
  })  : option = null,
        customBytes = bytes,
        customFileName = fileName;

  final PostsThemeOption? option;
  final Uint8List? customBytes;
  final String? customFileName;

  bool get isCustom => customBytes != null && customBytes!.isNotEmpty;

  String get labelPt {
    if (isCustom) {
      final n = (customFileName ?? 'tema.wav').trim();
      return n.isEmpty ? 'WAV enviado' : n;
    }
    return (option ?? PostsThemeCatalog.official).labelPt;
  }

  String get themeKey =>
      (option ?? PostsThemeCatalog.official).fileName;
}
