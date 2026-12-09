import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../queue/domain/social_post.dart';
import '../domain/still_kit_agent_rules.dart';

/// Web: pede ao agentinho local (127.0.0.1:7921) montar Envio_IA\{postId}.
/// Web: asks the local agent (127.0.0.1:7921) to build Envio_IA\{postId}.
Future<String> prepareStillKitFolder(SocialPost post) async {
  final folder = post.stillKitFolderWindows;
  final uri = stillKitPrepareUri();
  late final http.Response res;
  try {
    res = await http
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(
            stillKitPrepareRequestBody(
              postId: post.id,
              brandId: post.brand.id,
              withMascot: post.creativeBrief.useAnjelino,
              prompt: post.cursorStillHandoffPt,
            ),
          ),
        )
        .timeout(const Duration(seconds: 60));
  } catch (e) {
    // Browser não alcança 127.0.0.1:7921 se o agentinho não estiver rodando.
    // Browser cannot reach 127.0.0.1:7921 if the local agent is not running.
    throw StateError(stillKitAgentOfflineMessage(e));
  }
  if (!isStillKitHttpOk(res.statusCode)) {
    throw StateError(
      stillKitAgentHttpFailMessage(
        statusCode: res.statusCode,
        body: res.body,
      ),
    );
  }
  return resolveStillKitFolder(
    responseBody: res.body,
    fallbackFolder: folder,
  );
}
