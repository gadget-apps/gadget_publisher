import 'dart:convert';
import 'dart:typed_data';

/// Regras puras de upload/download Storage (sem Firebase).
/// Pure Storage upload/download rules (no Firebase).

/// Nome de arquivo seguro para path social_posts/.
/// Safe file name for social_posts/ path.
String sanitizeMediaFileName(String fileName) {
  return fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
}

/// Content-Type de vídeo a partir da extensão do nome.
/// Video content-type from file name extension.
String motionContentTypeForFileName(String fileName) {
  final lower = fileName.trim().toLowerCase();
  if (lower.endsWith('.webm')) return 'video/webm';
  if (lower.endsWith('.mov')) return 'video/quicktime';
  return 'video/mp4';
}

/// Extensão de motion aceita (.mp4 / .webm / .mov).
/// Accepted motion extension (.mp4 / .webm / .mov).
bool isAllowedMotionFileName(String fileName) {
  final lower = fileName.trim().toLowerCase();
  return lower.endsWith('.mp4') ||
      lower.endsWith('.webm') ||
      lower.endsWith('.mov');
}

/// Path Storage nosso (só apagar social_posts/).
/// Our Storage path (only delete social_posts/).
bool isOwnedSocialPostsPath(String fullPath) {
  return fullPath.startsWith('social_posts/');
}

/// Decodifica data-URL; null se não for data:.
/// Decodes data-URL; null if not data:.
Uint8List? tryDecodeDataUrlBytes(String url) {
  final trimmed = url.trim();
  if (!trimmed.startsWith('data:')) return null;
  final comma = trimmed.indexOf(',');
  if (comma < 0) {
    throw ArgumentError('data-URL inválida.');
  }
  return Uint8List.fromList(base64Decode(trimmed.substring(comma + 1)));
}

/// deleteOwnedUrl deve no-op (vazio / data-URL).
/// deleteOwnedUrl should no-op (empty / data-URL).
bool shouldSkipDeleteOwnedUrl(String? url) {
  final trimmed = (url ?? '').trim();
  return trimmed.isEmpty || trimmed.startsWith('data:');
}
