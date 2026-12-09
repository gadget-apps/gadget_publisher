import '../../queue/domain/social_post.dart';

/// Web: só devolve o caminho esperado (kit vai pra Downloads via ZIP).
/// Web: only returns the expected path (kit goes to Downloads via ZIP).
Future<String> prepareStillKitFolder(SocialPost post) async {
  return post.stillKitFolderWindows;
}
