import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';

import '../../queue/domain/social_post.dart';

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

/// Pasta Downloads deste PC (destino do ZIP do kit).
/// This PC's Downloads folder (still-kit ZIP destination).
const stillKitDownloadsFolderWindows = r'C:\Users\Dell\Downloads';

/// Monta ZIP com pasta {postId}/ (baixa em Downloads; depois você move).
/// Builds ZIP with {postId}/ folder (downloads to Downloads; you move later).
Future<Uint8List> buildStillKitZipBytes({
  required SocialPost post,
  Future<ByteData> Function(String assetPath)? loadAsset,
}) async {
  final load = loadAsset ?? rootBundle.load;
  final archive = Archive();
  // Raiz do ZIP = postId → extrair em Downloads cria pasta pronta pra mover.
  // ZIP root = postId → extract in Downloads creates a folder ready to move.
  final root = post.id;
  String inKit(String name) => '$root/$name';

  final pedido = utf8.encode(post.cursorStillHandoffPt);
  archive.addFile(
    ArchiveFile(inKit('pedido_still.txt'), pedido.length, pedido),
  );
  final readme = utf8.encode(
    'Kit do still — post ${post.id}\n'
    '1) Extraia este ZIP em Downloads:\n'
    '   $stillKitDownloadsFolderWindows\n'
    '2) Depois mova a pasta ${post.id} para:\n'
    '   ${post.postsPackageFolderWindows}\n'
    '3) Use pedido_still.txt + refs no Cursor/IA.\n'
    '4) Gere o still e anexe no Publisher.\n',
  );
  archive.addFile(
    ArchiveFile(inKit('LEIA-ME.txt'), readme.length, readme),
  );

  final entries = stillKitAssetEntries(
    brand: post.brand,
    withMascot: post.creativeBrief.useAnjelino,
  );
  for (final e in entries) {
    try {
      final data = await load(e.assetPath);
      final bytes = data.buffer.asUint8List();
      archive.addFile(
        ArchiveFile(inKit(e.zipName), bytes.length, bytes),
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

/// Nome do arquivo ZIP baixado.
/// Downloaded ZIP file name.
String stillKitZipFileName(SocialPost post) =>
    'still_kit_${post.brand.id}_${post.id}.zip';
