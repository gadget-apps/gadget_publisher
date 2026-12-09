import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import '../domain/media_upload_rules.dart';

/// Upload de mídia para Storage do gadgetapps-portal (US-007).
/// Media upload to gadgetapps-portal Storage (US-007).
class MediaUploadService {
  MediaUploadService({
    FirebaseStorage? storage,
    FirebaseAuth? auth,
  })  : _storage = storage ?? FirebaseStorage.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseStorage _storage;
  final FirebaseAuth _auth;
  final _uuid = const Uuid();

  Future<String> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    String contentType = 'image/png',
  }) async {
    final uid = _auth.currentUser?.uid ?? 'private_owner';
    final safeName = sanitizeMediaFileName(fileName);
    final path =
        'social_posts/$uid/${DateTime.now().millisecondsSinceEpoch}_${_uuid.v4()}_$safeName';
    final ref = _storage.ref(path);
    await ref.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
    return ref.getDownloadURL();
  }

  /// Baixa bytes via SDK (evita CORS do Image.network no Flutter Web).
  /// Downloads bytes via SDK (avoids Image.network CORS on Flutter Web).
  Future<Uint8List> downloadBytes(String url) async {
    final decoded = tryDecodeDataUrlBytes(url);
    if (decoded != null) return decoded;
    final ref = _storage.refFromURL(url.trim());
    final data = await ref.getData(40 * 1024 * 1024);
    if (data == null || data.isEmpty) {
      throw StateError('Storage devolveu still vazio.');
    }
    return data;
  }

  /// Apaga objeto nosso em social_posts/; ignora data-URL e CDN externo.
  /// Deletes our social_posts/ object; skips data-URL and external CDN.
  Future<void> deleteOwnedUrl(String? url) async {
    if (shouldSkipDeleteOwnedUrl(url)) return;
    late final Reference ref;
    try {
      ref = _storage.refFromURL(url!.trim());
    } catch (_) {
      // URL fora do bucket (ex. CDN ImagineArt) — não apagar.
      // Outside our bucket (e.g. ImagineArt CDN) — do not delete.
      return;
    }
    if (!isOwnedSocialPostsPath(ref.fullPath)) return;
    try {
      await ref.delete();
    } on FirebaseException catch (e) {
      if (e.code == 'object-not-found') return;
      rethrow;
    }
  }

  /// Apaga URLs próprias distintas (still/media iguais = 1 delete).
  /// Deletes distinct owned URLs (same still/media = one delete).
  Future<void> deleteOwnedUrls(Iterable<String?> urls) async {
    final seen = <String>{};
    for (final raw in urls) {
      final trimmed = (raw ?? '').trim();
      if (trimmed.isEmpty || !seen.add(trimmed)) continue;
      await deleteOwnedUrl(trimmed);
    }
  }
}
