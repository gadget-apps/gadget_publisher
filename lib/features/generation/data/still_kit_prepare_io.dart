import 'dart:io';

import '../domain/still_kit_zip.dart';
import '../../queue/domain/social_post.dart';

/// Desktop/IO: monta {pasta da marca}\{código} com o kit da marca + pedido + legenda.
/// Desktop/IO: builds {brand folder}\{code} with brand kit + prompt + caption.
Future<String> prepareStillKitFolder(SocialPost post) async {
  final folder = post.stillKitFolderWindows;
  final script = r'c:\GadgetApps\Publisher_web\scripts\prepare-post-package.ps1';
  final isMotion = post.isMotionPiece;
  final promptFile = File(
    '${Directory.systemTemp.path}\\publisher_'
    '${isMotion ? 'motion' : 'still'}_${post.id}.txt',
  );
  await promptFile.writeAsString(
    isMotion ? post.cursorMotionHandoffPt : post.cursorStillHandoffPt,
    flush: true,
  );
  final captionBody = kitCaptionBody(post);
  final captionFile = File(
    '${Directory.systemTemp.path}\\publisher_caption_${post.id}.txt',
  );
  await captionFile.writeAsString(
    captionBody.isNotEmpty
        ? captionBody
        : 'Legenda ainda não gerada neste post.\n'
            'Preencha / gere a legenda no Publisher e baixe o kit de novo.',
    flush: true,
  );
  final args = <String>[
    '-ExecutionPolicy',
    'Bypass',
    '-File',
    script,
    '-PostId',
    post.id,
    '-Brand',
    post.brand.id,
    if (post.creativeBrief.useAnjelino) '-WithMascot',
    if (isMotion) '-Motion',
    '-PromptFile',
    promptFile.path,
    '-CaptionFile',
    captionFile.path,
  ];
  final result = await Process.run(
    'powershell.exe',
    args,
    runInShell: true,
  );
  if (result.exitCode != 0) {
    throw StateError(
      'Falha ao preparar pasta do kit (exit ${result.exitCode}): '
      '${result.stderr}',
    );
  }
  return folder;
}
