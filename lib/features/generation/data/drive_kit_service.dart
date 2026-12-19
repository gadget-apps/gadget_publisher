import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../../queue/domain/social_post.dart';
import '../domain/still_kit_zip.dart';

/// Resultado do envio do kit ao Drive.
/// Result of sending the kit to Drive.
class DriveKitResult {
  const DriveKitResult({required this.folderUrl, required this.uploaded});

  /// Link da pasta do post no Drive.
  /// Link to the post folder on Drive.
  final String folderUrl;
  final List<String> uploaded;
}

/// Grava o kit do post na pasta da marca no Google Drive (via Cloud Function).
/// Saves the post kit into the brand folder on Google Drive (via Cloud Function).
class DriveKitService {
  DriveKitService({FirebaseFunctions? functions})
      : _functions = functions ??
            FirebaseFunctions.instanceFor(region: 'us-central1');

  final FirebaseFunctions _functions;

  /// Monta o kit (mesmo conteúdo do ZIP) e envia cada arquivo ao Drive.
  /// Builds the kit (same content as the ZIP) and sends each file to Drive.
  Future<DriveKitResult> saveKit(SocialPost post) async {
    final zipBytes = await buildArtKitZipBytes(post: post);
    final files = filesFromZip(zipBytes);
    final code =
        post.displayCode.trim().isEmpty ? post.id : post.displayCode.trim();
    final callable = _functions.httpsCallable(
      'savePublisherKitToDrive',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 120)),
    );
    final result = await callable.call(<String, dynamic>{
      'brand': post.brand.id,
      'code': code,
      'files': files,
    });
    final data = result.data;
    if (data is! Map || data['ok'] != true) {
      throw StateError('Resposta inesperada do Drive.');
    }
    final uploaded = <String>[
      for (final n in (data['uploaded'] as List? ?? const [])) '$n',
    ];
    return DriveKitResult(
      folderUrl: '${data['folderUrl'] ?? ''}',
      uploaded: uploaded,
    );
  }

  /// Arquivos do ZIP em base64 (um item por arquivo).
  /// ZIP files as base64 (one entry per file).
  static List<Map<String, String>> filesFromZip(Uint8List zipBytes) {
    final archive = ZipDecoder().decodeBytes(zipBytes);
    return [
      for (final f in archive)
        if (f.isFile)
          {
            'name': f.name,
            'base64': base64Encode(f.content as List<int>),
          },
    ];
  }
}
