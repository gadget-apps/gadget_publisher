import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../queue/domain/social_post.dart';

/// Web: pede ao agentinho local (127.0.0.1:7921) montar Envio_IA\{postId}.
/// Web: asks the local agent (127.0.0.1:7921) to build Envio_IA\{postId}.
Future<String> prepareStillKitFolder(SocialPost post) async {
  final folder = post.stillKitFolderWindows;
  final uri = Uri.parse('http://127.0.0.1:7921/prepare');
  late final http.Response res;
  try {
    res = await http
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'postId': post.id,
            'brand': post.brand.id,
            'withMascot': post.creativeBrief.useAnjelino,
            'prompt': post.cursorStillHandoffPt,
          }),
        )
        .timeout(const Duration(seconds: 60));
  } catch (e) {
    // Browser não alcança 127.0.0.1:7921 se o agentinho não estiver rodando.
    // Browser cannot reach 127.0.0.1:7921 if the local agent is not running.
    throw StateError(
      'Agentinho local offline (127.0.0.1:7921). '
      'Rode Publisher_web\\scripts\\still-kit-local-agent.ps1 e tente de novo. '
      'Detalhe: $e',
    );
  }
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw StateError(
      'Agentinho local falhou (${res.statusCode}). '
      'Inicie: scripts\\still-kit-local-agent.ps1 — corpo: ${res.body}',
    );
  }
  try {
    final map = jsonDecode(res.body);
    if (map is Map && map['folder'] is String && '${map['folder']}'.isNotEmpty) {
      return '${map['folder']}';
    }
  } catch (_) {}
  return folder;
}
