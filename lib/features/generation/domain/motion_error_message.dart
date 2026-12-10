/// Traduz falha de motion (Veo/Firebase) para PT claro no painel.
/// Turns motion failure (Veo/Firebase) into clear PT for the panel.
String motionErrorMessagePt(Object error) {
  final blob = '$error';
  final low = blob.toLowerCase();
  if (low.contains('person/face') ||
      low.contains('person face') ||
      low.contains('blocked by your current safety') ||
      low.contains('safety settings') ||
      low.contains('17301594') ||
      low.contains('veo_safety_person_face')) {
    return 'O Veo bloqueou person/rosto e o fallback ffmpeg também falhou. '
        'Tente de novo; se repetir, use um still com menos rostos grandes '
        '(ou priorize Lino/tipografia).';
  }
  if (low.contains('timeout')) {
    return 'O Veo demorou demais. Tente o motion de novo em alguns minutos.';
  }
  // Corta payload Firebase/JSON longo.
  // Trim long Firebase/JSON payload.
  var msg = blob
      .replaceAll(RegExp(r'\[firebase_functions/[^\]]+\]\s*'), '')
      .replaceAll(RegExp(r'\{[\s\S]{80,}\}'), '{…}')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (msg.length > 420) {
    msg = '${msg.substring(0, 420)}…';
  }
  if (msg.isEmpty) {
    return 'Motion automático falhou. Tente de novo.';
  }
  if (!msg.toLowerCase().startsWith('motion')) {
    return 'Motion automático falhou: $msg';
  }
  return msg;
}
