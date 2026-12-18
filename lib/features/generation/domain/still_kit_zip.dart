import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';

import '../../queue/domain/social_post.dart';
import 'caption_quality.dart';
import 'posts_theme_audio.dart';

/// Texto da legenda para o kit (FB/grupos) — vazio se ainda for placeholder.
/// Caption text for the kit (FB/groups) — empty if still a placeholder.
String kitCaptionBody(SocialPost post) {
  for (final raw in [post.caption, post.captionSuggested]) {
    final t = raw.trim();
    if (t.isNotEmpty && !isCaptionPlaceholder(t)) return t;
  }
  return '';
}

/// Sempre grava legenda.txt (útil p/ reutilizar em grupos do Facebook).
/// Always writes legenda.txt (useful to reuse in Facebook groups).
void addLegendaTxtToArchive(Archive archive, SocialPost post) {
  final body = kitCaptionBody(post);
  final text = body.isNotEmpty
      ? body
      : 'Legenda ainda não gerada neste post.\n'
          'Preencha / gere a legenda no Publisher e baixe o kit de novo.';
  final bytes = utf8.encode(text);
  archive.addFile(ArchiveFile('legenda.txt', bytes.length, bytes));
}

/// Arquivo a incluir no ZIP do kit de still.
/// File to include in the still kit ZIP.
class StillKitZipEntry {
  const StillKitZipEntry({
    required this.zipName,
    required this.assetPath,
  });

  final String zipName;
  final String assetPath;
}

/// Lista de assets do kit por marca (± mascote).
/// Kit asset list per brand (± mascot).
List<StillKitZipEntry> stillKitAssetEntries({
  required PostBrand brand,
  required bool withMascot,
}) {
  switch (brand) {
    case PostBrand.angelsCare:
      return [
        const StillKitZipEntry(
          zipName: 'logo.png',
          assetPath: 'assets/brand_kits/angels_care/logo.png',
        ),
        const StillKitZipEntry(
          zipName: 'icone.png',
          assetPath: 'assets/brand_kits/angels_care/icone.png',
        ),
        if (withMascot) ...[
          const StillKitZipEntry(
            zipName: 'lino_mascote.png',
            assetPath: 'assets/brand_kits/angels_care/anjelino.png',
          ),
          const StillKitZipEntry(
            zipName: 'cena_sala_residencial.jpg',
            assetPath:
                'assets/brand_kits/angels_care/lino_variacoes/angelino_cenario_A_sala_residencial.jpg',
          ),
        ],
      ];
    case PostBrand.gadgetApps:
      return [
        const StillKitZipEntry(
          zipName: 'logo.png',
          assetPath: 'assets/brand_kits/gadget_apps/logo_sem_fundo.png',
        ),
        if (withMascot) ...[
          const StillKitZipEntry(
            zipName: 'mascote_oficial.png',
            assetPath: 'assets/brand_kits/gadget_apps/mascote_oficial_alpha.png',
          ),
          const StillKitZipEntry(
            zipName: 'mascote_transparente.png',
            assetPath:
                'assets/brand_kits/gadget_apps/mascote_variacoes/mascote_gat_transparent.png',
          ),
          const StillKitZipEntry(
            zipName: 'ambiente_bokeh_laranja.jpg',
            assetPath:
                'assets/brand_kits/gadget_apps/mascote_gat_ambiente_bokeh_laranja.jpg',
          ),
        ],
      ];
    case PostBrand.diariaSegura:
      return [
        const StillKitZipEntry(
          zipName: 'logo.png',
          assetPath: 'assets/brand_kits/diaria_segura/logo_sem_fundo.png',
        ),
        const StillKitZipEntry(
          zipName: 'icone.png',
          assetPath: 'assets/brand_kits/diaria_segura/icone.png',
        ),
      ];
  }
}

/// Monta ZIP do kit (pedido + refs) pra baixar em Downloads.
/// Builds kit ZIP (prompt + refs) for download to Downloads.
Future<Uint8List> buildStillKitZipBytes({
  required SocialPost post,
  Future<ByteData> Function(String assetPath)? loadAsset,
}) async {
  final load = loadAsset ?? rootBundle.load;
  final archive = Archive();
  // Arquivos na raiz do ZIP — o .zip já se chama código do post;
  // pasta interna duplicava Downloads\CODIGO\CODIGO\...
  // Files at ZIP root — the .zip is already named with the post code;
  // an inner folder duplicated Downloads\CODE\CODE\...
  final pedido = utf8.encode(post.cursorStillHandoffPt);
  archive.addFile(
    ArchiveFile('pedido_still.txt', pedido.length, pedido),
  );
  addLegendaTxtToArchive(archive, post);

  final entries = stillKitAssetEntries(
    brand: post.brand,
    withMascot: post.creativeBrief.useAnjelino,
  );
  for (final e in entries) {
    try {
      final data = await load(e.assetPath);
      final bytes = data.buffer.asUint8List();
      archive.addFile(
        ArchiveFile(e.zipName, bytes.length, bytes),
      );
    } catch (_) {
      // Asset ausente no bundle — kit segue com o que existir.
      // Missing asset in bundle — kit continues with what exists.
    }
  }

  final encoded = ZipEncoder().encode(archive);
  if (encoded.isEmpty) {
    throw StateError('Não montou o ZIP do kit do still.');
  }
  return Uint8List.fromList(encoded);
}

/// ZIP do kit motion: pedido + refs da marca + tema musical oficial.
/// Motion kit ZIP: prompt + brand refs + official theme bed.
Future<Uint8List> buildMotionKitZipBytes({
  required SocialPost post,
  Future<ByteData> Function(String assetPath)? loadAsset,
}) async {
  final load = loadAsset ?? rootBundle.load;
  final archive = Archive();
  // Raiz do ZIP = arquivos soltos (evita pasta/código dentro de pasta/código).
  // ZIP root = loose files (avoids code-folder inside code-folder).
  final pedido = utf8.encode(post.cursorMotionHandoffPt);
  archive.addFile(
    ArchiveFile('pedido_motion.txt', pedido.length, pedido),
  );
  addLegendaTxtToArchive(archive, post);

  final entries = stillKitAssetEntries(
    brand: post.brand,
    withMascot: post.creativeBrief.useAnjelino,
  );
  for (final e in entries) {
    try {
      final data = await load(e.assetPath);
      final bytes = data.buffer.asUint8List();
      archive.addFile(
        ArchiveFile(e.zipName, bytes.length, bytes),
      );
    } catch (_) {
      // Asset ausente no bundle — kit segue com o que existir.
      // Missing asset in bundle — kit continues with what exists.
    }
  }

  try {
    final theme = await load(PostsThemeAudio.assetPathFor(post.brand));
    final bytes = theme.buffer.asUint8List();
    archive.addFile(
      ArchiveFile(
        PostsThemeAudio.kitFileNameFor(post.brand),
        bytes.length,
        bytes,
      ),
    );
  } catch (_) {
    // Tema ausente no bundle — prompt ainda aponta o path no disco.
    // Theme missing in bundle — prompt still points to the on-disk path.
  }

  final encoded = ZipEncoder().encode(archive);
  if (encoded.isEmpty) {
    throw StateError('Não montou o ZIP do kit do motion.');
  }
  return Uint8List.fromList(encoded);
}

/// ZIP still ou motion conforme o tipo da peça.
/// Still or motion ZIP according to piece kind.
Future<Uint8List> buildArtKitZipBytes({
  required SocialPost post,
  Future<ByteData> Function(String assetPath)? loadAsset,
}) {
  if (post.isMotionPiece) {
    return buildMotionKitZipBytes(post: post, loadAsset: loadAsset);
  }
  return buildStillKitZipBytes(post: post, loadAsset: loadAsset);
}

/// Nome do ZIP = código do post (ao extrair vira a mesma pasta do post na marca).
/// ZIP name = post code (extracts to the same brand post-folder name).
String stillKitZipFileName(SocialPost post) {
  final code = post.displayCode.trim().isEmpty ? post.id : post.displayCode.trim();
  return '$code.zip';
}
