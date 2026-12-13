import 'dart:convert';

/// Contrato HTTP do agentinho local (porta 7921) — puro, sem rede.
/// Local agent HTTP contract (port 7921) — pure, no network.

const stillKitAgentDefaultPort = 7921;

/// URL do prepare do agentinho.
/// Local agent prepare URL.
Uri stillKitPrepareUri({int port = stillKitAgentDefaultPort}) =>
    Uri.parse('http://127.0.0.1:$port/prepare');

/// Body JSON enviado ao agentinho.
/// JSON body sent to the local agent.
Map<String, dynamic> stillKitPrepareRequestBody({
  required String postId,
  required String brandId,
  required bool withMascot,
  required String prompt,
  bool motion = false,
}) {
  return {
    'postId': postId,
    'brand': brandId,
    'withMascot': withMascot,
    'prompt': prompt,
    'motion': motion,
  };
}

/// Mensagem quando o agentinho não responde (offline / porta fechada).
/// Message when the local agent does not respond (offline / closed port).
String stillKitAgentOfflineMessage(Object detail) {
  return 'Serviço local do kit offline (127.0.0.1:$stillKitAgentDefaultPort). '
      'Rode Publisher_web\\scripts\\still-kit-local-agent.ps1 e tente de novo. '
      'Detalhe: $detail';
}

/// Mensagem de UI no detalhe do post (porta parada).
/// UI message on post detail (stopped port).
String stillKitAgentStoppedUiMessage({int port = stillKitAgentDefaultPort}) {
  return 'Serviço local do kit parado (porta $port). '
      'No PC, rode: Publisher_web\\scripts\\still-kit-local-agent.ps1 '
      'e clique de novo em Gerar pasta do kit.';
}

/// Mensagem quando HTTP do serviço local não é 2xx.
/// Message when local service HTTP is not 2xx.
String stillKitAgentHttpFailMessage({
  required int statusCode,
  required String body,
}) {
  return 'Serviço local do kit falhou ($statusCode). '
      'Inicie: scripts\\still-kit-local-agent.ps1 — corpo: $body';
}

/// Extrai pasta do JSON de resposta; null → usar fallback do post.
/// Extracts folder from response JSON; null → use post fallback.
String? stillKitFolderFromResponseBody(String body) {
  try {
    final map = jsonDecode(body);
    if (map is Map && map['folder'] is String && '${map['folder']}'.isNotEmpty) {
      return '${map['folder']}';
    }
  } catch (_) {}
  return null;
}

/// Resolve pasta final: JSON.folder ou fallback.
/// Resolves final folder: JSON.folder or fallback.
String resolveStillKitFolder({
  required String responseBody,
  required String fallbackFolder,
}) {
  return stillKitFolderFromResponseBody(responseBody) ?? fallbackFolder;
}

/// HTTP 2xx?
/// Is HTTP 2xx?
bool isStillKitHttpOk(int statusCode) =>
    statusCode >= 200 && statusCode < 300;
