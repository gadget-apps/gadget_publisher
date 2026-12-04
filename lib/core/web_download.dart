import 'dart:convert';
import 'dart:typed_data';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

/// Dispara download no navegador (Publisher Web).
/// Triggers a browser download (Publisher Web).
void downloadBytesInBrowser({
  required Uint8List bytes,
  required String fileName,
  String mimeType = 'application/octet-stream',
}) {
  final blob = html.Blob([bytes], mimeType);
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.AnchorElement(href: url)
    ..download = fileName
    ..click();
  html.Url.revokeObjectUrl(url);
}

/// Download a partir de data-URL (sem Storage).
/// Download from a data-URL (no Storage).
void downloadDataUrlInBrowser({
  required String dataUrl,
  required String fileName,
}) {
  final trimmed = dataUrl.trim();
  if (!trimmed.startsWith('data:')) {
    throw ArgumentError('Esperado data-URL.');
  }
  final comma = trimmed.indexOf(',');
  if (comma < 0) throw ArgumentError('data-URL inválida.');
  final meta = trimmed.substring(5, comma);
  final mime = meta.split(';').first;
  final bytes = Uint8List.fromList(base64Decode(trimmed.substring(comma + 1)));
  downloadBytesInBrowser(
    bytes: bytes,
    fileName: fileName,
    mimeType: mime.isEmpty ? 'application/octet-stream' : mime,
  );
}
