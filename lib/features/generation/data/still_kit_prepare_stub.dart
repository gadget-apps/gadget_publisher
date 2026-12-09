import '../../queue/domain/social_post.dart';

/// Web: sem agentinho — só devolve o caminho esperado no Drive (Envio_IA\{id}).
/// Web: no local agent — only returns the expected Drive path (Envio_IA\{id}).
///
/// O browser não monta pasta no disco. O operador copia o caminho, baixa o
/// pedido .txt e junta logo/refs de Marcas\{brand}.
/// The browser does not build a disk folder. Operator copies the path, downloads
/// the .txt request and joins logo/refs from Marcas\{brand}.
Future<String> prepareStillKitFolder(SocialPost post) async {
  return post.stillKitFolderWindows;
}
