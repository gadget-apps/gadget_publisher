import '../../queue/domain/social_post.dart';
import 'still_kit_prepare_stub.dart'
    if (dart.library.io) 'still_kit_prepare_io.dart' as impl;

/// Monta a pasta única do still ({pasta da marca}\{código}) quando o runtime permitir.
/// Builds the single still folder ({brand folder}\{code}) when the runtime allows.
Future<String> prepareStillKitFolder(SocialPost post) =>
    impl.prepareStillKitFolder(post);
