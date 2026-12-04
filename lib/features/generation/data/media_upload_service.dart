import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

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
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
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
    final trimmed = url.trim();
    if (trimmed.startsWith('data:')) {
      final comma = trimmed.indexOf(',');
      if (comma < 0) {
        throw ArgumentError('data-URL inválida.');
      }
      return Uint8List.fromList(base64Decode(trimmed.substring(comma + 1)));
    }
    final ref = _storage.refFromURL(trimmed);
    final data = await ref.getData(40 * 1024 * 1024);
    if (data == null || data.isEmpty) {
      throw StateError('Storage devolveu still vazio.');
    }
    return data;
  }

  /// Apaga objeto nosso em social_posts/; ignora data-URL e CDN externo.
  /// Deletes our social_posts/ object; skips data-URL and external CDN.
  Future<void> deleteOwnedUrl(String? url) async {
    final trimmed = (url ?? '').trim();
    if (trimmed.isEmpty || trimmed.startsWith('data:')) return;
    late final Reference ref;
    try {
      ref = _storage.refFromURL(trimmed);
    } catch (_) {
      // URL fora do bucket (ex. CDN ImagineArt) — não apagar.
      // Outside our bucket (e.g. ImagineArt CDN) — do not delete.
      return;
    }
    if (!ref.fullPath.startsWith('social_posts/')) return;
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
