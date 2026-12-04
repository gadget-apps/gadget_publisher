import '../../queue/domain/social_post.dart';
import 'still_kit_prepare_stub.dart'
    if (dart.library.io) 'still_kit_prepare_io.dart' as impl;

/// Monta a pasta única do still (Envio_IA\{postId}) quando o runtime permitir.
/// Builds the single still folder (Envio_IA\{postId}) when the runtime allows.
Future<String> prepareStillKitFolder(SocialPost post) =>
    impl.prepareStillKitFolder(post);
